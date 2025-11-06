package com.snowflake.tokenization.service;

import com.snowflake.tokenization.model.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Arrays;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class TokenizationServiceTest {
    
    @Mock
    private VaultService vaultService;
    
    @InjectMocks
    private TokenizationService tokenizationService;
    
    @BeforeEach
    void setUp() {
        // Setup common mocks
    }
    
    @Test
    void testTokenize_Success() {
        // Arrange
        TokenizeRequest request = TokenizeRequest.builder()
            .data("test-data")
            .dataType("custom")
            .build();
            
        when(vaultService.encode("test-data", "custom"))
            .thenReturn("encoded-token-123");
        
        // Act
        TokenizeResponse response = tokenizationService.tokenize(request);
        
        // Assert
        assertNotNull(response);
        assertTrue(response.getSuccess());
        assertEquals("encoded-token-123", response.getToken());
        assertEquals("custom", response.getDataType());
        assertNull(response.getError());
        
        verify(vaultService, times(1)).encode("test-data", "custom");
    }
    
    @Test
    void testTokenize_Error() {
        // Arrange
        TokenizeRequest request = TokenizeRequest.builder()
            .data("test-data")
            .dataType("custom")
            .build();
            
        when(vaultService.encode("test-data", "custom"))
            .thenThrow(new RuntimeException("Vault connection error"));
        
        // Act
        TokenizeResponse response = tokenizationService.tokenize(request);
        
        // Assert
        assertNotNull(response);
        assertFalse(response.getSuccess());
        assertNull(response.getToken());
        assertNotNull(response.getError());
        assertTrue(response.getError().contains("Vault connection error"));
    }
    
    @Test
    void testDetokenize_Success() {
        // Arrange
        DetokenizeRequest request = DetokenizeRequest.builder()
            .token("encoded-token-123")
            .dataType("custom")
            .build();
            
        when(vaultService.decode("encoded-token-123", "custom"))
            .thenReturn("original-data");
        
        // Act
        DetokenizeResponse response = tokenizationService.detokenize(request);
        
        // Assert
        assertNotNull(response);
        assertTrue(response.getSuccess());
        assertEquals("original-data", response.getData());
        assertNull(response.getError());
        
        verify(vaultService, times(1)).decode("encoded-token-123", "custom");
    }
    
    @Test
    void testDetokenize_WithNullDataType() {
        // Arrange
        DetokenizeRequest request = DetokenizeRequest.builder()
            .token("encoded-token-123")
            .build();
            
        when(vaultService.decode("encoded-token-123", "custom"))
            .thenReturn("original-data");
        
        // Act
        DetokenizeResponse response = tokenizationService.detokenize(request);
        
        // Assert
        assertNotNull(response);
        assertTrue(response.getSuccess());
        assertEquals("original-data", response.getData());
        
        verify(vaultService, times(1)).decode("encoded-token-123", "custom");
    }
    
    @Test
    void testBatchTokenize_AllSuccess() {
        // Arrange
        List<TokenizeRequest> items = Arrays.asList(
            TokenizeRequest.builder().data("data1").dataType("custom").build(),
            TokenizeRequest.builder().data("data2").dataType("credit_card").build()
        );
        
        BatchTokenizeRequest request = BatchTokenizeRequest.builder()
            .items(items)
            .build();
            
        when(vaultService.encode("data1", "custom")).thenReturn("token1");
        when(vaultService.encode("data2", "credit_card")).thenReturn("token2");
        
        // Act
        BatchTokenizeResponse response = tokenizationService.batchTokenize(request);
        
        // Assert
        assertNotNull(response);
        assertEquals(2, response.getTotal());
        assertEquals(2, response.getSuccessful());
        assertEquals(0, response.getFailed());
        assertNull(response.getErrors());
        assertEquals(2, response.getResults().size());
        
        assertTrue(response.getResults().get(0).getSuccess());
        assertEquals("token1", response.getResults().get(0).getToken());
        
        assertTrue(response.getResults().get(1).getSuccess());
        assertEquals("token2", response.getResults().get(1).getToken());
    }
    
    @Test
    void testBatchTokenize_PartialFailure() {
        // Arrange
        List<TokenizeRequest> items = Arrays.asList(
            TokenizeRequest.builder().data("data1").dataType("custom").build(),
            TokenizeRequest.builder().data("data2").dataType("custom").build()
        );
        
        BatchTokenizeRequest request = BatchTokenizeRequest.builder()
            .items(items)
            .build();
            
        when(vaultService.encode("data1", "custom")).thenReturn("token1");
        when(vaultService.encode("data2", "custom"))
            .thenThrow(new RuntimeException("Encoding failed"));
        
        // Act
        BatchTokenizeResponse response = tokenizationService.batchTokenize(request);
        
        // Assert
        assertNotNull(response);
        assertEquals(2, response.getTotal());
        assertEquals(1, response.getSuccessful());
        assertEquals(1, response.getFailed());
        assertNotNull(response.getErrors());
        assertEquals(1, response.getErrors().size());
        
        assertEquals(0, response.getErrors().get(0).getIndex());
    }
    
    @Test
    void testBatchDetokenize_Success() {
        // Arrange
        BatchDetokenizeRequest request = BatchDetokenizeRequest.builder()
            .tokens(Arrays.asList("token1", "token2"))
            .dataType("custom")
            .build();
            
        when(vaultService.decode("token1", "custom")).thenReturn("data1");
        when(vaultService.decode("token2", "custom")).thenReturn("data2");
        
        // Act
        BatchTokenizeResponse response = tokenizationService.batchDetokenize(request);
        
        // Assert
        assertNotNull(response);
        assertEquals(2, response.getTotal());
        assertEquals(2, response.getSuccessful());
        assertEquals(0, response.getFailed());
    }
}

