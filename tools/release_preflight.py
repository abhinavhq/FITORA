"""Read-only release configuration checks. Never print configuration values."""
import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'backend'))
from app.runtime import https_endpoint, public_key


def validate_public(data):
    allowed = {'API_URL', 'SUPABASE_URL', 'SUPABASE_ANON_KEY'}
    errors = []
    if not isinstance(data, dict):
        return ['Public configuration must be a JSON object']
    if set(data) - allowed:
        errors.append('Public configuration contains unsupported fields; never bundle provider or service-role secrets')
    for key in ('API_URL', 'SUPABASE_URL'):
        if not isinstance(data.get(key), str) or not https_endpoint(data[key]):
            errors.append(key + ' must be a real HTTPS endpoint')
    if not public_key(data.get('SUPABASE_ANON_KEY')):
        errors.append('SUPABASE_ANON_KEY must be publishable/anon, never secret/service_role')
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--config', type=Path, default=ROOT / 'mobile/config.public.json')
    parser.add_argument('--target', choices=['android', 'ios', 'web'], required=True)
    args = parser.parse_args()
    errors = []
    try:
        errors += validate_public(json.loads(args.config.read_text(encoding='utf-8')))
    except (OSError, ValueError):
        errors.append('Public configuration is missing or invalid JSON')
    if args.target == 'android':
        path = ROOT / 'mobile/android/key.properties'
        try:
            props = dict(line.split('=', 1) for line in path.read_text(encoding='utf-8').splitlines()
                         if '=' in line and not line.lstrip().startswith('#'))
            if any(not props.get(k, '').strip() for k in ['storeFile', 'storePassword', 'keyAlias', 'keyPassword']):
                errors.append('Android upload signing properties are incomplete')
        except OSError:
            errors.append('Android upload signing is not configured')
    if args.target == 'ios' and sys.platform != 'darwin':
        errors.append('iOS signing/archive verification requires macOS with Xcode')
    print(json.dumps({'target': args.target, 'passed': not errors, 'errors': errors,
                      'scope': 'configuration checks only; no store approval or live service verification'}))
    return 1 if errors else 0


if __name__ == '__main__':
    raise SystemExit(main())
