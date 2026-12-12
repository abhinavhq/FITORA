"""Opt-in two-account Supabase smoke check using only newly-created test records.

Keep integration.local.json outside Git. No credentials, IDs, server responses or
signed URLs are printed. Use a disposable test project and existing test accounts.
"""
import argparse
import io
import json
import sys
from pathlib import Path
from uuid import uuid4

import httpx
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'backend'))
from app.runtime import https_endpoint, public_key


class CheckFailed(Exception):
    pass


def validate(config):
    if not isinstance(config, dict) or config.get('test_project') is not True:
        return ['Explicit test_project acknowledgement is required']
    errors = []
    if not https_endpoint(config.get('supabase_url')) or not public_key(config.get('public_key')):
        errors.append('A real HTTPS Supabase endpoint and public key are required')
    accounts = config.get('accounts')
    if not isinstance(accounts, list) or len(accounts) != 2 or any(
            not isinstance(a, dict) or not all(isinstance(a.get(k), str) and a[k].strip()
                                             for k in ('email', 'password')) for a in accounts):
        errors.append('Two existing test accounts with email and password are required')
    elif accounts[0]['email'].casefold() == accounts[1]['email'].casefold():
        errors.append('Test accounts must be distinct')
    return errors


def verify(config, transport=None):
    errors = validate(config)
    if errors:
        return {'status': 'blocked', 'checks': [], 'errors': errors}
    checks, sessions = [], []
    ids = [str(uuid4()), str(uuid4())]
    uploaded = False
    attempted = False
    cleanup_failed = False
    failure = None
    image_path = None
    with httpx.Client(base_url=config['supabase_url'].rstrip('/'), timeout=20,
                      transport=transport, follow_redirects=False) as client:
        def call(method, path, actor=None, **kwargs):
            headers = {'apikey': config['public_key']}
            if actor is not None:
                headers['Authorization'] = 'Bearer ' + sessions[actor]['access_token']
            headers.update(kwargs.pop('headers', {}))
            return client.request(method, path, headers=headers, **kwargs)

        def require(condition, label):
            if not condition:
                raise CheckFailed(label)

        try:
            for account in config['accounts']:
                response = call('POST', '/auth/v1/token?grant_type=password',
                                json={key: account[key] for key in ('email', 'password')})
                require(response.status_code == 200, 'test_account_login')
                session = response.json()
                require(bool(session.get('access_token') and session.get('refresh_token') and session.get('user', {}).get('id')), 'session_fields')
                sessions.append(session)
            require(sessions[0]['user']['id'] != sessions[1]['user']['id'], 'distinct_account_identity')
            for actor in (0, 1):
                refresh = call('POST', '/auth/v1/token?grant_type=refresh_token',
                               json={'refresh_token': sessions[actor]['refresh_token']})
                require(refresh.status_code == 200, 'session_refresh')
                renewed = refresh.json()
                require(renewed.get('user', {}).get('id') == sessions[actor]['user']['id'], 'refresh_identity')
                sessions[actor] = renewed
                response = call('GET', '/auth/v1/user', actor)
                require(response.status_code == 200 and response.json().get('id') == renewed['user']['id'], 'authenticated_identity')
            checks.append('two_account_login_refresh_identity')
            for table in ('profiles', 'clothing_items', 'outfits', 'outfit_drafts', 'style_finder_profiles',
                          'creative_workspaces', 'lifestyle_workspaces', 'intelligence_workspaces', 'atelier_workspaces'):
                # Read only; no existing workspace document is modified.
                response = call('GET', '/rest/v1/' + table, 0, params={'select': '*', 'limit': '1'})
                require(response.status_code == 200, 'schema_read_' + table)
            checks.append('migration_table_readability')
            owner = sessions[0]['user']['id']
            attempted = True
            item = {'id': ids[0], 'user_id': owner, 'name': 'FITORA isolation probe',
                    'category': 'shirt', 'color': 'navy', 'favorite': False}
            response = call('POST', '/rest/v1/clothing_items', 0, json=item)
            require(response.status_code == 201, 'owner_insert')
            query = {'id': 'eq.' + ids[0], 'select': '*'}
            own = call('GET', '/rest/v1/clothing_items', 0, params=query)
            require(own.status_code == 200 and len(own.json()) == 1, 'owner_read')
            other = call('GET', '/rest/v1/clothing_items', 1, params=query)
            require(other.status_code == 200 and other.json() == [], 'cross_account_read_denied')
            update = call('PATCH', '/rest/v1/clothing_items', 1, params=query,
                          headers={'Prefer': 'return=representation'}, json={'favorite': True})
            require(update.status_code in (200, 204, 401, 403), 'cross_account_update_response')
            own = call('GET', '/rest/v1/clothing_items', 0, params=query)
            require(own.status_code == 200 and own.json()[0]['favorite'] is False, 'cross_account_update_denied')
            response = call('POST', '/rest/v1/clothing_items', 1, json={**item, 'id': ids[1]})
            require(response.status_code in (401, 403), 'cross_account_insert_denied')
            checks.append('wardrobe_owner_read_write_isolation')
            image_path = owner + '/fitora-probe-' + str(uuid4()) + '.jpg'
            image = io.BytesIO()
            Image.new('RGB', (8, 8), '#96442D').save(image, format='JPEG')
            # Track before upload so cleanup also runs after ambiguous responses.
            uploaded = True
            response = call('POST', '/storage/v1/object/wardrobe/' + image_path, 0,
                            headers={'Content-Type': 'image/jpeg'}, content=image.getvalue())
            require(response.status_code in (200, 201), 'private_storage_upload')
            signed = call('POST', '/storage/v1/object/sign/wardrobe/' + image_path, 0, json={'expiresIn': 60})
            require(signed.status_code == 200 and bool(signed.json().get('signedURL')), 'owner_signed_url')
            denied = call('POST', '/storage/v1/object/sign/wardrobe/' + image_path, 1, json={'expiresIn': 60})
            require(denied.status_code in (400, 401, 403, 404), 'cross_account_signed_url_denied')
            denied = call('GET', '/storage/v1/object/authenticated/wardrobe/' + image_path, 1)
            require(denied.status_code in (400, 401, 403, 404), 'cross_account_photo_read_denied')
            checks.append('private_media_upload_signing_isolation')
            for actor in (0, 1):
                response = call('POST', '/rest/v1/rpc/export_my_data', actor, json={})
                require(response.status_code == 200, 'privacy_export')
                present = ids[0] in json.dumps(response.json())
                require(present == (actor == 0), 'privacy_export_isolation')
            checks.append('privacy_export_isolation')
        except CheckFailed as error:
            failure = str(error)  # Static check labels only, never upstream text.
        except (httpx.HTTPError, ValueError, KeyError, IndexError, TypeError):
            failure = 'service_or_response_error'
        finally:
            if sessions:
                try:
                    if uploaded:
                        response = call('DELETE', '/storage/v1/object/wardrobe', 0, json={'prefixes': [image_path]})
                        cleanup_failed |= response.status_code not in (200, 204)
                        response = call('GET', '/storage/v1/object/authenticated/wardrobe/' + image_path, 0)
                        cleanup_failed |= response.status_code not in (400, 404)
                    if attempted:
                        response = call('DELETE', '/rest/v1/clothing_items', 0,
                                        params={'id': 'in.(' + ','.join(ids) + ')'})
                        cleanup_failed |= response.status_code not in (200, 204)
                        response = call('GET', '/rest/v1/clothing_items', 0,
                                        params={'id': 'in.(' + ','.join(ids) + ')', 'select': 'id'})
                        cleanup_failed |= response.status_code != 200 or response.json() != []
                except (httpx.HTTPError, ValueError, KeyError):
                    cleanup_failed = True
    return {'status': 'failed' if failure or cleanup_failed else 'passed', 'checks': checks,
            'failure': failure, 'cleanup': 'failed_check_test_project' if cleanup_failed else 'completed',
            'scope': 'test-record checks only; no account deletion, AI call, SMTP, device or public-social verification'}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--config', type=Path, default=Path('integration.local.json'))
    parser.add_argument('--run', action='store_true', help='Perform remote test-record checks after configuration validation')
    args = parser.parse_args()
    try:
        config = json.loads(args.config.read_text(encoding='utf-8'))
    except (OSError, ValueError):
        print(json.dumps({'status': 'blocked', 'errors': ['Test configuration file is missing or invalid JSON']}))
        return 1
    errors = validate(config)
    result = {'status': 'blocked' if errors else 'configuration_valid', 'errors': errors}
    if args.run and not errors:
        result = verify(config)
    print(json.dumps(result))
    return 0 if result['status'] in ('configuration_valid', 'passed') else 1


if __name__ == '__main__':
    raise SystemExit(main())
