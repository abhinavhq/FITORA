import unittest
from unittest.mock import AsyncMock, patch
from fastapi.testclient import TestClient
from app.main import app, identity

ITEM = '11111111-1111-4111-8111-111111111111'

class StudioTests(unittest.TestCase):
    def setUp(self):
        self.client = TestClient(app)
        app.dependency_overrides[identity] = lambda: {'id':'owner', 'token':'test-only'}
    def tearDown(self):
        app.dependency_overrides.clear()
    def draft(self, **piece):
        return {'document': {'name':'My edit','background':4293980133,'pieces':[{'item_id':ITEM,'x':.5,'y':.4,'scale':1,'angle':0,**piece}]}}
    def test_invalid_geometry(self):
        for patch_value in [{'x':2},{'scale':20},{'angle':9},{'item_id':'fabricated'}]:
            self.assertEqual(self.client.put('/api/v1/studio/draft',json=self.draft(**patch_value)).status_code,422)
    def test_rejects_foreign_ids(self):
        # The route closes over the db function; mock its network boundary.
        with patch('httpx.AsyncClient.request', new=AsyncMock(return_value=__import__('httpx').Response(200,json=[]))):
            with patch('app.main.config',return_value=('https://test.supabase.co','test')):
                self.assertEqual(self.client.put('/api/v1/studio/draft',json=self.draft()).status_code,403)
    def test_duplicate_items_rejected(self):
        body=self.draft(); body['document']['pieces']*=2
        self.assertEqual(self.client.put('/api/v1/studio/draft',json=body).status_code,422)
    def test_private_image_owner_check(self):
        self.assertEqual(self.client.post('/api/v1/images/signed-url',json={'image_path':'other/image.jpg','consent':False}).status_code,403)
