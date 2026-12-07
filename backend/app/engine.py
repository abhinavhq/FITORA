"""Deterministic, inventory-only outfit ranking. No external inference."""
from itertools import product, chain
from heapq import nsmallest
from .catalog import role

NEUTRALS = {'black', 'white', 'grey', 'gray', 'navy', 'beige', 'cream', 'brown'}

def generate(items, occasion='casual', limit=5):
    inventory = {i['id']: i for i in items if not i.get('archived', False)}
    groups = [[i for i in inventory.values() if role(i['category']) == value]
              for value in ('top', 'bottom', 'footwear')]
    one_pieces = [i for i in inventory.values() if role(i['category']) == 'one_piece']
    candidates = chain(product(*groups), product(one_pieces, groups[2]))
    def results():
        for combo in candidates:
            colors = [i['color'].lower() for i in combo]
            harmony = sum(c in NEUTRALS for c in colors) / len(combo)
            formality = sum(abs(i.get('formality', 2) - (4 if occasion in {'work', 'formal', 'interview'} else 2)) for i in combo)
            score = round(80 + harmony * 15 - formality * 4, 1)
            yield {'name': 'Your everyday edit' if occasion == 'casual' else f'Your {occasion} edit',
                           'item_ids': [i['id'] for i in combo], 'score': score,
                           'explanation': ('A complete one-piece and footwear combination.' if len(combo) == 2 else 'A complete top, bottom and footwear combination.') + ' Neutral colors are easier to coordinate; adjust the fit to your preference.',
                           'occasion': occasion}
    return nsmallest(max(1,min(limit,10)), results(), key=lambda x: (-x['score'], tuple(x['item_ids'])))
