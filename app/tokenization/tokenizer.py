import hashlib
import base64
import secrets
from Crypto.Cipher import AES
from Crypto.Protocol.KDF import PBKDF2
from Crypto.Random import get_random_bytes
import json
import logging
from datetime import datetime

logger = logging.getLogger(__name__)

class Tokenizer:
    """
    Tokenization service for sensitive data
    Uses AES-256 encryption for secure tokenization
    """
    
    def __init__(self, encryption_key: str, salt: bytes = None):
        """
        Initialize tokenizer with encryption key
        
        Args:
            encryption_key: Master encryption key
            salt: Optional salt for key derivation
        """
        self.salt = salt or b'snowflake_spcs_salt_v1'
        
        # Derive a proper encryption key from the provided key
        self.key = PBKDF2(
            encryption_key.encode('utf-8'),
            self.salt,
            dkLen=32,  # 256-bit key
            count=100000
        )
        
        # In-memory token vault (in production, use a database)
        # Format: {token_id: {encrypted_bundle, metadata}}
        self.token_vault = {}
        
        logger.info("Tokenizer initialized successfully")
        
    def tokenize(self, data: str, data_type: str = 'custom') -> str:
        """
        Tokenize sensitive data
        
        Args:
            data: Sensitive data to tokenize
            data_type: Type of data (for format preservation if needed)
            
        Returns:
            Token string
        """
        if not data:
            raise ValueError("Data cannot be empty")
            
        # Generate unique token ID
        token_id = secrets.token_urlsafe(16)
        
        # Encrypt the original data
        cipher = AES.new(self.key, AES.MODE_GCM)
        nonce = cipher.nonce
        
        # Create payload with metadata
        payload = {
            'data': data,
            'data_type': data_type,
            'created_at': datetime.utcnow().isoformat()
        }
        
        ciphertext, tag = cipher.encrypt_and_digest(
            json.dumps(payload).encode('utf-8')
        )
        
        # Store encrypted data with nonce and tag
        encrypted_bundle = {
            'nonce': base64.b64encode(nonce).decode('utf-8'),
            'ciphertext': base64.b64encode(ciphertext).decode('utf-8'),
            'tag': base64.b64encode(tag).decode('utf-8'),
            'data_type': data_type,
            'created_at': datetime.utcnow().isoformat()
        }
        
        # Store in vault
        self.token_vault[token_id] = encrypted_bundle
        
        # Return token with prefix for identification
        token = f"tok_{data_type}_{token_id}"
        
        logger.debug(f"Created token: {token}")
        
        return token
    
    def detokenize(self, token: str) -> str:
        """
        Detokenize to retrieve original data
        
        Args:
            token: Token to detokenize
            
        Returns:
            Original data
            
        Raises:
            ValueError: If token is invalid or not found
        """
        # Parse token
        if not token or not token.startswith('tok_'):
            raise ValueError('Invalid token format')
        
        parts = token.split('_')
        if len(parts) < 3:
            raise ValueError('Invalid token structure')
        
        token_id = '_'.join(parts[2:])
        
        # Retrieve from vault
        if token_id not in self.token_vault:
            raise ValueError('Token not found')
        
        encrypted_bundle = self.token_vault[token_id]
        
        # Decrypt
        nonce = base64.b64decode(encrypted_bundle['nonce'])
        ciphertext = base64.b64decode(encrypted_bundle['ciphertext'])
        tag = base64.b64decode(encrypted_bundle['tag'])
        
        cipher = AES.new(self.key, AES.MODE_GCM, nonce=nonce)
        
        try:
            plaintext = cipher.decrypt_and_verify(ciphertext, tag)
            payload = json.loads(plaintext.decode('utf-8'))
            
            logger.debug(f"Detokenized token: {token}")
            
            return payload['data']
        except Exception as e:
            logger.error(f"Decryption error: {str(e)}")
            raise ValueError('Failed to decrypt token')
    
    def validate_token(self, token: str) -> bool:
        """
        Validate if a token exists and is valid
        
        Args:
            token: Token to validate
            
        Returns:
            True if valid, False otherwise
        """
        try:
            parts = token.split('_')
            if len(parts) < 3:
                return False
            
            token_id = '_'.join(parts[2:])
            return token_id in self.token_vault
        except:
            return False
    
    def get_token_info(self, token: str) -> dict:
        """
        Get metadata about a token without decrypting
        
        Args:
            token: Token to inspect
            
        Returns:
            Dictionary with token metadata
        """
        if not token or not token.startswith('tok_'):
            raise ValueError('Invalid token format')
        
        parts = token.split('_')
        if len(parts) < 3:
            raise ValueError('Invalid token structure')
        
        token_id = '_'.join(parts[2:])
        
        if token_id not in self.token_vault:
            raise ValueError('Token not found')
        
        encrypted_bundle = self.token_vault[token_id]
        
        return {
            'token': token,
            'data_type': encrypted_bundle['data_type'],
            'created_at': encrypted_bundle['created_at'],
            'exists': True
        }
    
    def get_vault_stats(self) -> dict:
        """
        Get statistics about the token vault
        
        Returns:
            Dictionary with vault statistics
        """
        stats = {
            'total_tokens': len(self.token_vault),
            'by_type': {}
        }
        
        for token_id, bundle in self.token_vault.items():
            data_type = bundle['data_type']
            stats['by_type'][data_type] = stats['by_type'].get(data_type, 0) + 1
        
        return stats

