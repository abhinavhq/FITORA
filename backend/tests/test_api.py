import io
import unittest
from unittest.mock import AsyncMock, patch
from fastapi.testclient import TestClient
from PIL import Image
from app.main import app, identity
from app.ai import Recognition, FitFeedback

class ApiTests(unittest.TestCase):
    def setUp(self):
        self.client = TestClient(app)
    def tearDown(self):
        app.dependency_overrides.clear()
    def login(self):
        app.dependency_overrides[identity] = lambda: {'id': 'owner', 'token': 'test-only'}
    def test_health_and_request_id(self):
        response = self.client.get('/health')
        self.assertEqual(response.status_code, 200)
        self.assertIn('x-request-id', response.headers)
    def test_auth_required(self):
        for path in ['/api/v1/wardrobe', '/api/v1/outfits', '/api/v1/profile']:
            self.assertEqual(self.client.get(path).status_code, 401)
    def test_validation(self):
        self.login()
        self.assertEqual(self.client.post('/api/v1/wardrobe', json={'name': '', 'category': 'shirt', 'color': 'white'}).status_code, 422)
    def test_ai_requires_consent(self):
        self.login()
        response = self.client.post('/api/v1/analyze', json={'consent': False, 'image_path': 'owner/a.jpg'})
        self.assertEqual(response.status_code, 422)
    def test_ai_rejects_cross_account_image(self):
        self.login()
        self.assertEqual(self.client.post('/api/v1/fit-check', json={'consent': True, 'image_path': 'someone-else/a.jpg'}).status_code, 403)
    def test_invalid_upload(self):
        self.login()
        self.assertEqual(self.client.post('/api/v1/images', files={'file': ('x.jpg', b'not an image', 'image/jpeg')}).status_code, 422)
    def test_size_limit(self):
        self.login()
        self.assertEqual(self.client.post('/api/v1/images', files={'file': ('x.jpg', b'x' * (8*1024*1024+1))}).status_code, 413)
    def test_generate_uses_database_inventory(self):
        self.login()
        inventory = [dict(id='a',category='shirt',color='white'),dict(id='b',category='jeans',color='blue'),dict(id='c',category='boots',color='black')]
        with patch('app.main.db', new=AsyncMock(side_effect=[inventory, []])):
            result = self.client.post('/api/v1/outfits/generate', json={})
        self.assertEqual(result.status_code, 200)
        self.assertEqual(set(result.json()['outfits'][0]['item_ids']), {'a','b','c'})
    def test_empty_wardrobe_explains_limitation(self):
        self.login()
        with patch('app.main.db', new=AsyncMock(return_value=[])):
            result = self.client.post('/api/v1/outfits/generate', json={}).json()
        self.assertEqual(result['outfits'], [])
        self.assertIn('Add a top', result['message'])
    def test_schema_rejects_unbounded_confidence(self):
        with self.assertRaises(ValueError):
            Recognition(category='shirt',color='white',confidence=2,notes='')
    def test_openapi(self):
        response = self.client.get('/openapi.json')
        self.assertEqual(response.status_code, 200)
        self.assertIn('/api/v1/images', response.json()['paths'])
