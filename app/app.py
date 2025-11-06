from flask import Flask, request, jsonify
import logging
import os
from tokenization.tokenizer import Tokenizer

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

app = Flask(__name__)

# Initialize tokenizer
tokenizer = Tokenizer(
    encryption_key=os.environ.get('ENCRYPTION_KEY', 'default-key-change-in-production')
)

@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint for SPCS"""
    return jsonify({
        'status': 'healthy',
        'service': 'tokenization',
        'version': '1.0.0'
    }), 200

@app.route('/stats', methods=['GET'])
def get_stats():
    """Get vault statistics"""
    try:
        stats = tokenizer.get_vault_stats()
        return jsonify(stats), 200
    except Exception as e:
        logger.error(f"Error getting stats: {str(e)}")
        return jsonify({'error': str(e)}), 500

@app.route('/tokenize', methods=['POST'])
def tokenize():
    """
    Tokenize sensitive data
    
    Request body:
    {
        "data": "sensitive_value",
        "data_type": "credit_card|ssn|email|custom"
    }
    """
    try:
        data = request.get_json()
        
        if not data or 'data' not in data:
            return jsonify({'error': 'Missing required field: data'}), 400
        
        sensitive_data = data['data']
        data_type = data.get('data_type', 'custom')
        
        token = tokenizer.tokenize(sensitive_data, data_type)
        
        logger.info(f"Tokenized data of type: {data_type}")
        
        return jsonify({
            'token': token,
            'data_type': data_type
        }), 200
        
    except ValueError as e:
        return jsonify({'error': str(e)}), 400
    except Exception as e:
        logger.error(f"Error in tokenization: {str(e)}")
        return jsonify({'error': str(e)}), 500

@app.route('/detokenize', methods=['POST'])
def detokenize():
    """
    Detokenize data back to original value
    
    Request body:
    {
        "token": "tokenized_value"
    }
    """
    try:
        data = request.get_json()
        
        if not data or 'token' not in data:
            return jsonify({'error': 'Missing required field: token'}), 400
        
        token = data['token']
        
        original_data = tokenizer.detokenize(token)
        
        logger.info(f"Detokenized token")
        
        return jsonify({
            'data': original_data
        }), 200
        
    except ValueError as e:
        return jsonify({'error': str(e)}), 400
    except Exception as e:
        logger.error(f"Error in detokenization: {str(e)}")
        return jsonify({'error': str(e)}), 500

@app.route('/validate', methods=['POST'])
def validate():
    """
    Validate if a token exists
    
    Request body:
    {
        "token": "tokenized_value"
    }
    """
    try:
        data = request.get_json()
        
        if not data or 'token' not in data:
            return jsonify({'error': 'Missing required field: token'}), 400
        
        token = data['token']
        is_valid = tokenizer.validate_token(token)
        
        return jsonify({
            'token': token,
            'valid': is_valid
        }), 200
        
    except Exception as e:
        logger.error(f"Error in validation: {str(e)}")
        return jsonify({'error': str(e)}), 500

@app.route('/token-info', methods=['POST'])
def token_info():
    """
    Get token metadata without decrypting
    
    Request body:
    {
        "token": "tokenized_value"
    }
    """
    try:
        data = request.get_json()
        
        if not data or 'token' not in data:
            return jsonify({'error': 'Missing required field: token'}), 400
        
        token = data['token']
        info = tokenizer.get_token_info(token)
        
        return jsonify(info), 200
        
    except ValueError as e:
        return jsonify({'error': str(e)}), 404
    except Exception as e:
        logger.error(f"Error getting token info: {str(e)}")
        return jsonify({'error': str(e)}), 500

@app.route('/batch/tokenize', methods=['POST'])
def batch_tokenize():
    """
    Batch tokenize multiple values
    
    Request body:
    {
        "items": [
            {"data": "value1", "data_type": "credit_card"},
            {"data": "value2", "data_type": "ssn"}
        ]
    }
    """
    try:
        data = request.get_json()
        
        if not data or 'items' not in data:
            return jsonify({'error': 'Missing required field: items'}), 400
        
        results = []
        errors = []
        
        for idx, item in enumerate(data['items']):
            try:
                token = tokenizer.tokenize(
                    item['data'],
                    item.get('data_type', 'custom')
                )
                results.append({
                    'index': idx,
                    'token': token,
                    'data_type': item.get('data_type', 'custom'),
                    'success': True
                })
            except Exception as e:
                errors.append({
                    'index': idx,
                    'error': str(e),
                    'success': False
                })
        
        response = {
            'results': results,
            'total': len(data['items']),
            'successful': len(results),
            'failed': len(errors)
        }
        
        if errors:
            response['errors'] = errors
        
        return jsonify(response), 200
        
    except Exception as e:
        logger.error(f"Error in batch tokenization: {str(e)}")
        return jsonify({'error': str(e)}), 500

@app.route('/batch/detokenize', methods=['POST'])
def batch_detokenize():
    """
    Batch detokenize multiple tokens
    
    Request body:
    {
        "tokens": ["tok_1", "tok_2", "tok_3"]
    }
    """
    try:
        data = request.get_json()
        
        if not data or 'tokens' not in data:
            return jsonify({'error': 'Missing required field: tokens'}), 400
        
        results = []
        errors = []
        
        for idx, token in enumerate(data['tokens']):
            try:
                original_data = tokenizer.detokenize(token)
                results.append({
                    'index': idx,
                    'token': token,
                    'data': original_data,
                    'success': True
                })
            except Exception as e:
                errors.append({
                    'index': idx,
                    'token': token,
                    'error': str(e),
                    'success': False
                })
        
        response = {
            'results': results,
            'total': len(data['tokens']),
            'successful': len(results),
            'failed': len(errors)
        }
        
        if errors:
            response['errors'] = errors
        
        return jsonify(response), 200
        
    except Exception as e:
        logger.error(f"Error in batch detokenization: {str(e)}")
        return jsonify({'error': str(e)}), 500

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 8080))
    logger.info(f"Starting tokenization service on port {port}")
    app.run(host='0.0.0.0', port=port, debug=False)

