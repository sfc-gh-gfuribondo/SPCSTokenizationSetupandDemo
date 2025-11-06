import pytest
import sys
import os

# Add parent directory to path for imports
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'app'))

from tokenization.tokenizer import Tokenizer


class TestTokenizer:
    """Test suite for Tokenizer class"""
    
    @pytest.fixture
    def tokenizer(self):
        """Create a tokenizer instance for testing"""
        return Tokenizer(encryption_key='test-encryption-key-12345')
    
    def test_tokenizer_initialization(self, tokenizer):
        """Test tokenizer initializes correctly"""
        assert tokenizer is not None
        assert tokenizer.key is not None
        assert len(tokenizer.token_vault) == 0
    
    def test_tokenize_simple_data(self, tokenizer):
        """Test basic tokenization"""
        data = "sensitive-data"
        token = tokenizer.tokenize(data)
        
        assert token is not None
        assert token.startswith('tok_custom_')
        assert len(tokenizer.token_vault) == 1
    
    def test_tokenize_with_data_type(self, tokenizer):
        """Test tokenization with specific data type"""
        data = "4111-1111-1111-1111"
        token = tokenizer.tokenize(data, 'credit_card')
        
        assert token.startswith('tok_credit_card_')
    
    def test_detokenize(self, tokenizer):
        """Test detokenization returns original data"""
        original_data = "secret-value-123"
        token = tokenizer.tokenize(original_data)
        
        decrypted_data = tokenizer.detokenize(token)
        
        assert decrypted_data == original_data
    
    def test_detokenize_multiple_tokens(self, tokenizer):
        """Test multiple tokenize/detokenize operations"""
        test_data = [
            ("credit-card-1111", "credit_card"),
            ("ssn-123-45-6789", "ssn"),
            ("user@example.com", "email"),
            ("custom-data", "custom")
        ]
        
        tokens = []
        for data, data_type in test_data:
            token = tokenizer.tokenize(data, data_type)
            tokens.append((token, data))
        
        # Verify all can be detokenized correctly
        for token, expected_data in tokens:
            decrypted = tokenizer.detokenize(token)
            assert decrypted == expected_data
    
    def test_tokenize_empty_data_raises_error(self, tokenizer):
        """Test that empty data raises ValueError"""
        with pytest.raises(ValueError, match="Data cannot be empty"):
            tokenizer.tokenize("")
    
    def test_detokenize_invalid_token(self, tokenizer):
        """Test detokenizing invalid token raises error"""
        with pytest.raises(ValueError, match="Invalid token format"):
            tokenizer.detokenize("invalid-token")
    
    def test_detokenize_nonexistent_token(self, tokenizer):
        """Test detokenizing non-existent token raises error"""
        fake_token = "tok_custom_nonexistent12345"
        with pytest.raises(ValueError, match="Token not found"):
            tokenizer.detokenize(fake_token)
    
    def test_validate_token(self, tokenizer):
        """Test token validation"""
        data = "test-data"
        token = tokenizer.tokenize(data)
        
        assert tokenizer.validate_token(token) is True
        assert tokenizer.validate_token("tok_custom_invalid") is False
        assert tokenizer.validate_token("invalid") is False
    
    def test_get_token_info(self, tokenizer):
        """Test getting token metadata"""
        data = "sensitive-info"
        token = tokenizer.tokenize(data, "credit_card")
        
        info = tokenizer.get_token_info(token)
        
        assert info['token'] == token
        assert info['data_type'] == "credit_card"
        assert info['exists'] is True
        assert 'created_at' in info
    
    def test_get_vault_stats(self, tokenizer):
        """Test getting vault statistics"""
        # Create tokens of different types
        tokenizer.tokenize("data1", "credit_card")
        tokenizer.tokenize("data2", "credit_card")
        tokenizer.tokenize("data3", "ssn")
        tokenizer.tokenize("data4", "custom")
        
        stats = tokenizer.get_vault_stats()
        
        assert stats['total_tokens'] == 4
        assert stats['by_type']['credit_card'] == 2
        assert stats['by_type']['ssn'] == 1
        assert stats['by_type']['custom'] == 1
    
    def test_different_encryption_keys_produce_different_tokens(self):
        """Test that different keys produce different results"""
        tokenizer1 = Tokenizer(encryption_key='key1')
        tokenizer2 = Tokenizer(encryption_key='key2')
        
        data = "same-data"
        token1 = tokenizer1.tokenize(data)
        token2 = tokenizer2.tokenize(data)
        
        # Tokens should be different (different random IDs)
        assert token1 != token2
        
        # Each tokenizer can only decrypt its own tokens
        assert tokenizer1.detokenize(token1) == data
        assert tokenizer2.detokenize(token2) == data
        
        # Cross-decryption should fail
        with pytest.raises(ValueError):
            tokenizer1.detokenize(token2)
    
    def test_tokenize_special_characters(self, tokenizer):
        """Test tokenization with special characters"""
        data = "!@#$%^&*()_+-={}[]|\\:\";<>?,./"
        token = tokenizer.tokenize(data)
        
        decrypted = tokenizer.detokenize(token)
        assert decrypted == data
    
    def test_tokenize_unicode(self, tokenizer):
        """Test tokenization with unicode characters"""
        data = "Hello 世界 🌍"
        token = tokenizer.tokenize(data)
        
        decrypted = tokenizer.detokenize(token)
        assert decrypted == data
    
    def test_tokenize_long_data(self, tokenizer):
        """Test tokenization with long data"""
        data = "A" * 10000
        token = tokenizer.tokenize(data)
        
        decrypted = tokenizer.detokenize(token)
        assert decrypted == data


if __name__ == '__main__':
    pytest.main([__file__, '-v'])

