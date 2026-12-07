"""Canonical, extensible catalog shared with Flutter through code generation."""
import json
import re
from pathlib import Path

CATALOG = json.loads((Path(__file__).parent / 'data/fashion_catalog.json').read_text(encoding='utf-8'))

def normalize(value):
    return re.sub(r'\s+', ' ', value.strip().lower().replace('-', ' '))

_categories = {name: group for group in CATALOG['groups'] for name in group['items']}
_aliases = {normalize(alias): name for name in _categories for alias in (name, name + 's')}
_aliases.update({normalize(alias): name for alias, name in CATALOG['aliases'].items()})

def canonical(value):
    return _aliases.get(normalize(value), value.strip().lower())

def role(value):
    key = canonical(value)
    return CATALOG['role_overrides'].get(key, _categories.get(key, {}).get('role', 'other'))

def style_result(state):
    if not state.get('enabled', True):
        return {'scores': [], 'rated_looks': 0, 'method': 'Personalization is disabled.'}
    points = {}
    votes = state.get('votes', {})
    for look in CATALOG['looks']:
        vote = votes.get(look['id'])
        if vote not in ('like', 'pass'):
            continue
        main = look['aesthetic']
        points[main] = points.get(main, 0) + (2 if vote == 'like' else -1)
        for tag in look['tags']:
            points[tag] = points.get(tag, 0) + (1 if vote == 'like' else -1)
    positive = sorted(((name, score) for name, score in points.items() if score > 0), key=lambda pair: (-pair[1], pair[0]))
    total = sum(score for _, score in positive)
    return {'scores': [{'name': name, 'points': score, 'share': score / total} for name, score in positive],
            'rated_looks': sum(value in ('like', 'pass') for value in votes.values()),
            'method': 'Like: +2 primary aesthetic, +1 secondary tag. Pass: -1 for each tag. Skip: 0. Positive points are normalized; these are exploratory preference shares, not personality or attractiveness scores.'}
