"""Deterministic, inventory-only outfit ranking. No external inference."""
from itertools import product

TOPS = {'t-shirt', 'shirt', 'polo', 'tank', 'sweater', 'hoodie', 'cardigan'}
BOTTOMS = {'jeans', 'trousers', 'shorts', 'skirt', 'cargo pants'}
SHOES = {'sneakers', 'boots', 'loafers', 'formal shoes', 'sandals'}
NEUTRALS = {'black', 'white', 'grey', 'gray', 'navy', 'beige', 'cream', 'brown'}

def generate(items, occasion='casual', limit=5):
    inventory = {i['id']: i for i in items if not i.get('archived', False)}
    groups = [[i for i in inventory.values() if i['category'] in cats]
              for cats in (TOPS, BOTTOMS, SHOES)]
    if any(not g for g in groups):
        return []
    ranked = []
    for combo in product(*groups):
        colors = [i['color'].lower() for i in combo]
        harmony = sum(c in NEUTRALS for c in colors) / 3
        formality = sum(abs(i.get('formality', 2) - (4 if occasion in {'work', 'formal', 'interview'} else 2)) for i in combo)
        score = round(80 + harmony * 15 - formality * 4, 1)
        ranked.append({'name': 'Your everyday edit' if occasion == 'casual' else f'Your {occasion} edit',
                       'item_ids': [i['id'] for i in combo], 'score': score,
                       'explanation': 'A complete top, bottom and footwear combination. Neutral colors are easier to coordinate; adjust the fit to your preference.',
                       'occasion': occasion})
    return sorted(ranked, key=lambda x: (-x['score'], tuple(x['item_ids'])))[:limit]
