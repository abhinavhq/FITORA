import unittest
from app.engine import generate

class EngineTests(unittest.TestCase):
    def setUp(self):
        self.items = [dict(id='top',category='shirt',color='white'),dict(id='bottom',category='jeans',color='navy'),dict(id='shoe',category='sneakers',color='white')]
    def test_empty_and_incomplete(self):
        self.assertEqual(generate([]), [])
        self.assertEqual(generate(self.items[:2]), [])
    def test_only_owned_ids(self):
        result = generate(self.items)
        self.assertEqual(set(result[0]['item_ids']), {'top','bottom','shoe'})
    def test_archived_items_excluded(self):
        self.items[0]['archived'] = True
        self.assertEqual(generate(self.items), [])
    def test_duplicate_ids_cannot_duplicate_inventory(self):
        self.assertEqual(len(generate(self.items + self.items)), 1)
    def test_formality_ranking(self):
        self.items += [dict(id='formal',category='shirt',color='white',formality=4)]
        self.assertEqual(generate(self.items,'work')[0]['item_ids'][0], 'formal')

if __name__ == '__main__': unittest.main()
