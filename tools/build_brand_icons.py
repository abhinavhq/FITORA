"""Rasterize FITORA's original code-defined ribbon mark for iOS icon sizes."""
import json
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]


def icon(size):
    # Same quadratic path as mobile/web/fitora.svg; no external artwork.
    scale = size / 108
    points = [(35, 77), (47, 34)]
    for step in range(1, 31):
        t = step / 30
        points.append(((1-t)**2*47+2*(1-t)*t*50+t*t*61,
                       (1-t)**2*34+2*(1-t)*t*25+t*t*31))
    points += [(78, 40), (56, 46), (72, 58), (43, 64)]
    points = [(x*scale, y*scale) for x, y in points]
    image = Image.new('RGB', (size, size), '#F4EFE7')
    draw = ImageDraw.Draw(image)
    width = max(1, round(7*scale))
    draw.line(points, fill='#96442D', width=width, joint='curve')
    for x, y in [points[0], *points[-5:]]:
        r = width / 2
        draw.ellipse((x-r, y-r, x+r, y+r), fill='#96442D')
    return image


def main():
    folder = ROOT / 'mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset'
    data = json.loads((folder / 'Contents.json').read_text(encoding='utf-8'))
    for entry in data['images']:
        if 'filename' in entry:
            size = round(float(entry['size'].split('x')[0]) * float(entry['scale'].rstrip('x')))
            icon(size).save(folder / entry['filename'])
    launch = folder.parent / 'LaunchImage.imageset'
    for scale in (1, 2, 3):
        suffix = '' if scale == 1 else f'@{scale}x'
        icon(168 * scale).save(launch / f'LaunchImage{suffix}.png')


if __name__ == '__main__':
    main()
