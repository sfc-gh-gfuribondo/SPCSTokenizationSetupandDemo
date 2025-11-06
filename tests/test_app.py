import pytest
import sys
import os
import json

# Add parent directory to path for imports
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'app'))

from app import app


class TestFlaskApp:
    """Test suite for Flask application"""
    
    @pytest.fixture
    def client(self):
        """Create a test client"""
        app.config['TESTING'] = True
        with app.test_client() as client:
            yield client
    
    def test_health_check(self, client):
        """Test health check endpoint"""
        response = client.get('/health')
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['status'] == 'healthy'
        assert data['service'] == 'tokenization'
    
    def test_tokenize_endpoint(self, client):
        """Test tokenize endpoint"""
        payload = {
            'data': 'test-sensitive-data',
            'data_type': 'custom'
        }
        
        response = client.post(
            '/tokenize',
            data=json.dumps(payload),
            content_type='application/json'
        )
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert 'token' in data
        assert data['token'].startswith('tok_custom_')
        assert data['data_type'] == 'custom'
    
    def test_tokenize_credit_card(self, client):
        """Test tokenizing credit card"""
        payload = {
            'data': '4111-1111-1111-1111',
            'data_type': 'credit_card'
        }
        
        response = client.post(
            '/tokenize',
            data=json.dumps(payload),
            content_type='application/json'
        )
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['token'].startswith('tok_credit_card_')
    
    def test_tokenize_missing_data(self, client):
        """Test tokenize with missing data field"""
        payload = {'data_type': 'custom'}
        
        response = client.post(
            '/tokenize',
            data=json.dumps(payload),
            content_type='application/json'
        )
        
        assert response.status_code == 400
        data = json.loads(response.data)
        assert 'error' in data
    
    def test_detokenize_endpoint(self, client):
        """Test detokenize endpoint"""
        # First tokenize
        tokenize_payload = {
            'data': 'original-secret-data',
            'data_type': 'custom'
        }
        
        tokenize_response = client.post(
            '/tokenize',
            data=json.dumps(tokenize_payload),
            content_type='application/json'
        )
        
        token = json.loads(tokenize_response.data)['token']
        
        # Then detokenize
        detokenize_payload = {'token': token}
        
        response = client.post(
            '/detokenize',
            data=json.dumps(detokenize_payload),
            content_type='application/json'
        )
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['data'] == 'original-secret-data'
    
    def test_detokenize_invalid_token(self, client):
        """Test detokenize with invalid token"""
        payload = {'token': 'invalid-token'}
        
        response = client.post(
            '/detokenize',
            data=json.dumps(payload),
            content_type='application/json'
        )
        
        assert response.status_code == 400
        data = json.loads(response.data)
        assert 'error' in data
    
    def test_validate_endpoint(self, client):
        """Test validate endpoint"""
        # Tokenize first
        tokenize_payload = {
            'data': 'test-data',
            'data_type': 'custom'
        }
        
        tokenize_response = client.post(
            '/tokenize',
            data=json.dumps(tokenize_payload),
            content_type='application/json'
        )
        
        token = json.loads(tokenize_response.data)['token']
        
        # Validate the token
        validate_payload = {'token': token}
        
        response = client.post(
            '/validate',
            data=json.dumps(validate_payload),
            content_type='application/json'
        )
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['valid'] is True
    
    def test_validate_invalid_token(self, client):
        """Test validate with invalid token"""
        payload = {'token': 'tok_custom_invalid123'}
        
        response = client.post(
            '/validate',
            data=json.dumps(payload),
            content_type='application/json'
        )
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['valid'] is False
    
    def test_token_info_endpoint(self, client):
        """Test token-info endpoint"""
        # Tokenize first
        tokenize_payload = {
            'data': 'test-data',
            'data_type': 'ssn'
        }
        
        tokenize_response = client.post(
            '/tokenize',
            data=json.dumps(tokenize_payload),
            content_type='application/json'
        )
        
        token = json.loads(tokenize_response.data)['token']
        
        # Get token info
        info_payload = {'token': token}
        
        response = client.post(
            '/token-info',
            data=json.dumps(info_payload),
            content_type='application/json'
        )
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['data_type'] == 'ssn'
        assert data['exists'] is True
        assert 'created_at' in data
    
    def test_batch_tokenize(self, client):
        """Test batch tokenize endpoint"""
        payload = {
            'items': [
                {'data': 'data1', 'data_type': 'credit_card'},
                {'data': 'data2', 'data_type': 'ssn'},
                {'data': 'data3', 'data_type': 'custom'}
            ]
        }
        
        response = client.post(
            '/batch/tokenize',
            data=json.dumps(payload),
            content_type='application/json'
        )
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['total'] == 3
        assert data['successful'] == 3
        assert data['failed'] == 0
        assert len(data['results']) == 3
    
    def test_batch_detokenize(self, client):
        """Test batch detokenize endpoint"""
        # First create some tokens
        tokens = []
        for i in range(3):
            tokenize_payload = {
                'data': f'data-{i}',
                'data_type': 'custom'
            }
            response = client.post(
                '/tokenize',
                data=json.dumps(tokenize_payload),
                content_type='application/json'
            )
            token = json.loads(response.data)['token']
            tokens.append(token)
        
        # Batch detokenize
        payload = {'tokens': tokens}
        
        response = client.post(
            '/batch/detokenize',
            data=json.dumps(payload),
            content_type='application/json'
        )
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['total'] == 3
        assert data['successful'] == 3
        assert data['failed'] == 0
        
        # Verify data
        for i, result in enumerate(data['results']):
            assert result['data'] == f'data-{i}'
    
    def test_stats_endpoint(self, client):
        """Test stats endpoint"""
        # Create some tokens
        for i in range(2):
            client.post(
                '/tokenize',
                data=json.dumps({'data': f'data-{i}', 'data_type': 'credit_card'}),
                content_type='application/json'
            )
        
        client.post(
            '/tokenize',
            data=json.dumps({'data': 'ssn-data', 'data_type': 'ssn'}),
            content_type='application/json'
        )
        
        response = client.get('/stats')
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['total_tokens'] >= 3
        assert 'by_type' in data


if __name__ == '__main__':
    pytest.main([__file__, '-v'])

