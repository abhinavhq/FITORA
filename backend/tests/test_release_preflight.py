import importlib.util
from pathlib import Path

spec = importlib.util.spec_from_file_location('release_preflight', Path(__file__).resolve().parents[2] / 'tools/release_preflight.py')
preflight = importlib.util.module_from_spec(spec)
spec.loader.exec_module(preflight)


def test_release_config_accepts_only_public_https_configuration():
    config = {'API_URL': 'https://api.fitora.example', 'SUPABASE_URL': 'https://fitora.supabase.co',
              'SUPABASE_ANON_KEY': 'sb_publishable_example123456'}
    assert preflight.validate_public(config) == []
    config['AI_API_KEY'] = 'private-provider-secret'
    errors = preflight.validate_public(config)
    assert errors and 'private-provider-secret' not in str(errors)


def test_release_config_rejects_cleartext_credentials_and_malformed_keys():
    for url in ['http://localhost:8001', 'https://secret@example.com', 'https://example.com?token=secret']:
        assert preflight.validate_public({'API_URL': url})
    assert preflight.validate_public([])
    assert not preflight.public_key('a.W10.c')  # JSON array is not a JWT claims object.
    assert not preflight.https_endpoint(None)
