"""Build bounded WebP runtime derivatives; preserve original PNG source artwork."""
import argparse
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    source = ROOT / 'mobile/assets/living'
    output = ROOT / 'mobile/assets/runtime'
    output.mkdir(parents=True, exist_ok=True)
    rows = []
    for path in sorted(source.glob('*.png')):
        target = output / (path.stem + '.webp')
        max_side = 1280 if path.stem.startswith('editorial-') else 768
        if not args.check:
            with Image.open(path) as image:
                image.thumbnail((max_side, max_side), Image.Resampling.LANCZOS)
                image.save(target, format='WEBP', quality=86, method=6)
        if not target.exists():
            raise SystemExit('Missing runtime derivative: ' + target.name)
        with Image.open(target) as image:
            if image.format != 'WEBP' or max(image.size) > max_side:
                raise SystemExit('Invalid runtime derivative: ' + target.name)
        rows.append({'source': path.name, 'source_bytes': path.stat().st_size,
                     'runtime': target.name, 'runtime_bytes': target.stat().st_size})
    if not rows:
        raise SystemExit('No source images found')
    print(json.dumps({'source_bytes': sum(r['source_bytes'] for r in rows),
                      'runtime_bytes': sum(r['runtime_bytes'] for r in rows), 'assets': rows}))


if __name__ == '__main__':
    main()
