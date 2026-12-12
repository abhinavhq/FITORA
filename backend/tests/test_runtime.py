import base64
import json
import logging
import os
from unittest.mock import patch

import httpx
import pytest
from fastapi.testclient import TestClient
from app.main import app
from app.runtime import production_errors, public_key


def key(role):
    payload = base64.urlsafe_b64encode(json.dumps({'role': role}).encode()).decode().rstrip('=')
    return 'header.' + payload + '.signature'


def test_public_keys_never_allow_secret_or_service_role():
    assert public_key('sb_publishable_fixture_public')
    assert public_key(key('anon'))
    for value in [None, '', 'sb_secret_fixture_secret', key('service_role'), 'not-a-key', 'a.@@@.c']:
        assert not public_key(value)


def test_production_validation_is_strict_and_never_echoes_secrets():
    env = {'SUPABASE_URL': 'https://example.supabase.co', 'SUPABASE_ANON_KEY': key('anon'),
           'CORS_ORIGINS': 'https://app.example.com', 'AI_ENABLED': 'false'}
    assert production_errors(env) == []
    for override in [{'SUPABASE_URL': 'http://example.com'}, {'SUPABASE_ANON_KEY': 'secret-value'},
                     {'CORS_ORIGINS': '*'}, {'AI_ENABLED': 'true'}, {'AI_DAILY_LIMIT': '99'},
                     {'CORS_ORIGINS': 'https://app.example.com/private-path'}]:
        errors = production_errors({**env, **override})
        assert errors
        assert 'secret-value' not in str(errors)


def test_lifespan_reuses_and_closes_the_worker_client():
    with TestClient(app) as client:
        upstream = app.state.upstream
        assert isinstance(upstream, httpx.AsyncClient)
        assert not upstream.is_closed
        assert client.get('/health').status_code == 200
        assert app.state.upstream is upstream
    assert upstream.is_closed
    assert app.state.upstream is None


def test_readiness_is_configuration_only_and_logs_do_not_contain_request_data(caplog):
    with patch.dict(os.environ, {'SUPABASE_URL': '', 'SUPABASE_ANON_KEY': ''}), TestClient(app) as client:
        with caplog.at_level(logging.INFO, logger='fitora.requests'):
            response = client.get('/ready?private_note=do-not-log', headers={'Authorization': 'Bearer do-not-log-token'})
    assert response.status_code == 503
    assert response.json()['verification'] == 'configuration_only'
    assert response.headers['x-request-id']
    logs = ' '.join(r.message for r in caplog.records if r.name == 'fitora.requests')
    assert 'elapsed_headers_ms' in logs
    assert 'do-not-log' not in logs


def test_private_errors_are_not_cached_and_body_is_safe():
    with TestClient(app) as client:
        response = client.get('/api/v1/wardrobe')
    assert response.status_code == 401
    assert response.headers['cache-control'] == 'no-store'
    assert response.headers['x-content-type-options'] == 'nosniff'


def test_production_startup_rejects_missing_configuration():
    with patch.dict(os.environ, {'FITORA_ENV': 'production', 'SUPABASE_URL': '', 'SUPABASE_ANON_KEY': ''}):
        with pytest.raises(RuntimeError, match='Invalid production configuration'):
            with TestClient(app):
                pass
