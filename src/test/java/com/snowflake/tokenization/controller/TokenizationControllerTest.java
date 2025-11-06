package com.snowflake.tokenization.controller;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.snowflake.tokenization.model.*;
import com.snowflake.tokenization.service.TokenizationService;
import com.snowflake.tokenization.service.VaultService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

import java.util.Arrays;
import java.util.HashMap;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(TokenizationController.class)
class TokenizationControllerTest {
    
    @Autowired
    private MockMvc mockMvc;
    
    @Autowired
    private ObjectMapper objectMapper;
    
    @MockBean
    private TokenizationService tokenizationService;
    
    @MockBean
    private VaultService vaultService;
    
    @Test
    void testHealthEndpoint() throws Exception {
        when(vaultService.isHealthy()).thenReturn(true);
        
        mockMvc.perform(get("/api/v1/health"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.status").value("healthy"))
            .andExpect(jsonPath("$.service").value("tokenization"))
            .andExpect(jsonPath("$.vault_status").value("connected"));
    }
    
    @Test
    void testHealthEndpoint_VaultDown() throws Exception {
        when(vaultService.isHealthy()).thenReturn(false);
        
        mockMvc.perform(get("/api/v1/health"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.status").value("degraded"))
            .andExpect(jsonPath("$.vault_status").value("disconnected"));
    }
    
    @Test
    void testTokenizeEndpoint_Success() throws Exception {
        TokenizeRequest request = TokenizeRequest.builder()
            .data("test-data")
            .dataType("custom")
            .build();
            
        TokenizeResponse response = TokenizeResponse.builder()
            .token("encoded-token")
            .dataType("custom")
            .success(true)
            .build();
            
        when(tokenizationService.tokenize(any(TokenizeRequest.class)))
            .thenReturn(response);
        
        mockMvc.perform(post("/api/v1/tokenize")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(request)))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.token").value("encoded-token"))
            .andExpect(jsonPath("$.success").value(true));
    }
    
    @Test
    void testTokenizeEndpoint_ValidationError() throws Exception {
        TokenizeRequest request = TokenizeRequest.builder()
            .dataType("custom")
            // Missing required 'data' field
            .build();
        
        mockMvc.perform(post("/api/v1/tokenize")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(request)))
            .andExpect(status().isBadRequest());
    }
    
    @Test
    void testDetokenizeEndpoint_Success() throws Exception {
        DetokenizeRequest request = DetokenizeRequest.builder()
            .token("encoded-token")
            .dataType("custom")
            .build();
            
        DetokenizeResponse response = DetokenizeResponse.builder()
            .data("original-data")
            .success(true)
            .build();
            
        when(tokenizationService.detokenize(any(DetokenizeRequest.class)))
            .thenReturn(response);
        
        mockMvc.perform(post("/api/v1/detokenize")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(request)))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.data").value("original-data"))
            .andExpect(jsonPath("$.success").value(true));
    }
    
    @Test
    void testBatchTokenizeEndpoint() throws Exception {
        BatchTokenizeRequest request = BatchTokenizeRequest.builder()
            .items(Arrays.asList(
                TokenizeRequest.builder().data("data1").dataType("custom").build(),
                TokenizeRequest.builder().data("data2").dataType("custom").build()
            ))
            .build();
            
        BatchTokenizeResponse response = BatchTokenizeResponse.builder()
            .total(2)
            .successful(2)
            .failed(0)
            .results(Arrays.asList(
                TokenizeResponse.builder().token("token1").success(true).build(),
                TokenizeResponse.builder().token("token2").success(true).build()
            ))
            .build();
            
        when(tokenizationService.batchTokenize(any(BatchTokenizeRequest.class)))
            .thenReturn(response);
        
        mockMvc.perform(post("/api/v1/batch/tokenize")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(request)))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.total").value(2))
            .andExpect(jsonPath("$.successful").value(2))
            .andExpect(jsonPath("$.failed").value(0));
    }
    
    @Test
    void testStatsEndpoint() throws Exception {
        VaultStatsResponse stats = VaultStatsResponse.builder()
            .vaultConnected(true)
            .vaultSealed(false)
            .transformEngineEnabled(true)
            .availableTransformations(new HashMap<>())
            .build();
            
        when(tokenizationService.getVaultStats()).thenReturn(stats);
        
        mockMvc.perform(get("/api/v1/stats"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.vault_connected").value(true))
            .andExpect(jsonPath("$.vault_sealed").value(false))
            .andExpect(jsonPath("$.transform_engine_enabled").value(true));
    }
}

