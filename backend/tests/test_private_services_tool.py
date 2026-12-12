import importlib.util
import json
from pathlib import Path
import httpx

spec = importlib.util.spec_from_file_location('private_services', Path(__file__).resolve().parents[2] / 'tools/verify_private_services.py')
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)


def config():
    return {'test_project': True, 'supabase_url': 'https://test.supabase.co',
            'public_key': 'sb_publishable_fixture_public',
            'accounts': [{'email': 'a@example.invalid', 'password': 'secret-a'},
                         {'email': 'b@example.invalid', 'password': 'secret-b'}]}


class FixtureService:
    def __init__(self, leak=False, fail_cleanup=False):
        self.items = []
        self.photos = set()
        self.leak, self.fail_cleanup = leak, fail_cleanup

    def __call__(self, request):
        path, method = request.url.path, request.method
        actor = request.headers.get('authorization', '').removeprefix('Bearer ')
        body = json.loads(request.content) if request.content and request.headers.get('content-type') == 'application/json' else {}
        def reply(status, value):
            return httpx.Response(status, json=value)
        if path == '/auth/v1/token':
            actor = body.get('refresh_token') or ('a' if body['email'].startswith('a@') else 'b')
            return reply(200, {'access_token': actor, 'refresh_token': actor, 'user': {'id': actor}})
        if path == '/auth/v1/user':
            return reply(200, {'id': actor})
        if path == '/rest/v1/rpc/export_my_data':
            return reply(200, {'clothing': [i for i in self.items if i['user_id'] == actor]})
        if path.startswith('/rest/v1/') and path != '/rest/v1/clothing_items':
            return reply(200, [])
        if path == '/rest/v1/clothing_items':
            if method == 'POST':
                if body['user_id'] != actor:
                    return reply(403, {})
                self.items.append(body)
                return reply(201, {})
            selected = [i for i in self.items if i['user_id'] == actor or self.leak and method == 'GET']
            if method == 'GET':
                return reply(200, selected)
            if method == 'PATCH':
                for i in selected:
                    i.update(body)
                return reply(200, selected)
            if not self.fail_cleanup:
                self.items = [i for i in self.items if i['user_id'] != actor]
            return reply(204, None)
        if path.startswith('/storage/v1/object/sign/'):
            exists = bool(self.photos) and actor == 'a'
            return reply(200 if exists else 404, {'signedURL': '/private?token=private-signature'} if exists else {})
        if path.startswith('/storage/v1/object/authenticated/'):
            return reply(200 if self.photos and actor == 'a' else 404, {})
        if path == '/storage/v1/object/wardrobe' and method == 'DELETE':
            self.photos.clear()
            return reply(200, {})
        if path.startswith('/storage/v1/object/wardrobe/') and method == 'POST':
            self.photos.add(path)
            return reply(200, {})
        return reply(404, {})


def test_smoke_driver_round_trip_cleans_only_its_test_records_and_redacts_report():
    service = FixtureService()
    result = tool.verify(config(), httpx.MockTransport(service))
    assert result['status'] == 'passed'
    assert len(result['checks']) == 5
    assert service.items == [] and service.photos == set()
    report = json.dumps(result)
    assert all(secret not in report for secret in ['secret-a', 'secret-b', 'private-signature', 'a@example.invalid'])


def test_smoke_driver_detects_cross_account_leak_and_still_cleans_up():
    service = FixtureService(leak=True)
    result = tool.verify(config(), httpx.MockTransport(service))
    assert result['status'] == 'failed'
    assert result['failure'] == 'cross_account_read_denied'
    assert service.items == []


def test_smoke_driver_does_not_claim_cleanup_if_delete_did_not_remove_record():
    result = tool.verify(config(), httpx.MockTransport(FixtureService(fail_cleanup=True)))
    assert result['status'] == 'failed'
    assert result['cleanup'] == 'failed_check_test_project'


def test_configuration_blocks_secrets_same_account_and_unacknowledged_projects():
    for override in [{'test_project': False}, {'public_key': 'sb_secret_never-public'},
                     {'supabase_url': 'http://localhost'}, {'accounts': config()['accounts'][:1] * 2}]:
        result = tool.verify({**config(), **override})
        assert result['status'] == 'blocked'
        assert 'sb_secret_never-public' not in json.dumps(result)
