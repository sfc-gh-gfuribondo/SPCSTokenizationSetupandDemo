package com.snowflake.tokenization.service;

import com.snowflake.tokenization.model.*;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;

/**
 * Business logic service for tokenization operations
 * 
 * This service provides the main tokenization/detokenization
 * functionality by coordinating with the VaultService.
 */
@Slf4j
@Service
public class TokenizationService {
    
    @Autowired
    private VaultService vaultService;
    
    /**
     * Tokenize sensitive data
     */
    public TokenizeResponse tokenize(TokenizeRequest request) {
        try {
            log.info("Tokenizing data of type: {}", request.getDataType());
            
            String token = vaultService.encode(request.getData(), request.getDataType());
            
            return TokenizeResponse.builder()
                .token(token)
                .dataType(request.getDataType())
                .success(true)
                .build();
                
        } catch (Exception e) {
            log.error("Error tokenizing data: {}", e.getMessage(), e);
            return TokenizeResponse.builder()
                .success(false)
                .error(e.getMessage())
                .build();
        }
    }
    
    /**
     * Detokenize data
     */
    public DetokenizeResponse detokenize(DetokenizeRequest request) {
        try {
            log.info("Detokenizing data of type: {}", request.getDataType());
            
            String data = vaultService.decode(
                request.getToken(), 
                request.getDataType() != null ? request.getDataType() : "custom"
            );
            
            return DetokenizeResponse.builder()
                .data(data)
                .success(true)
                .build();
                
        } catch (Exception e) {
            log.error("Error detokenizing data: {}", e.getMessage(), e);
            return DetokenizeResponse.builder()
                .success(false)
                .error(e.getMessage())
                .build();
        }
    }
    
    /**
     * Batch tokenize multiple values
     */
    public BatchTokenizeResponse batchTokenize(BatchTokenizeRequest request) {
        log.info("Batch tokenizing {} items", request.getItems().size());
        
        List<TokenizeResponse> results = new ArrayList<>();
        List<BatchTokenizeResponse.ErrorDetail> errors = new ArrayList<>();
        int successCount = 0;
        
        for (int i = 0; i < request.getItems().size(); i++) {
            TokenizeRequest item = request.getItems().get(i);
            
            try {
                String token = vaultService.encode(item.getData(), item.getDataType());
                
                results.add(TokenizeResponse.builder()
                    .token(token)
                    .dataType(item.getDataType())
                    .success(true)
                    .build());
                    
                successCount++;
                
            } catch (Exception e) {
                log.error("Error tokenizing item {}: {}", i, e.getMessage());
                
                results.add(TokenizeResponse.builder()
                    .success(false)
                    .error(e.getMessage())
                    .build());
                    
                errors.add(BatchTokenizeResponse.ErrorDetail.builder()
                    .index(i)
                    .error(e.getMessage())
                    .build());
            }
        }
        
        return BatchTokenizeResponse.builder()
            .results(results)
            .total(request.getItems().size())
            .successful(successCount)
            .failed(errors.size())
            .errors(errors.isEmpty() ? null : errors)
            .build();
    }
    
    /**
     * Batch detokenize multiple tokens
     */
    public BatchTokenizeResponse batchDetokenize(BatchDetokenizeRequest request) {
        log.info("Batch detokenizing {} tokens", request.getTokens().size());
        
        List<TokenizeResponse> results = new ArrayList<>();
        List<BatchTokenizeResponse.ErrorDetail> errors = new ArrayList<>();
        int successCount = 0;
        String dataType = request.getDataType() != null ? request.getDataType() : "custom";
        
        for (int i = 0; i < request.getTokens().size(); i++) {
            String token = request.getTokens().get(i);
            
            try {
                String data = vaultService.decode(token, dataType);
                
                // Return as TokenizeResponse for consistency
                results.add(TokenizeResponse.builder()
                    .token(data)  // Using token field for the decrypted data
                    .dataType(dataType)
                    .success(true)
                    .build());
                    
                successCount++;
                
            } catch (Exception e) {
                log.error("Error detokenizing token {}: {}", i, e.getMessage());
                
                results.add(TokenizeResponse.builder()
                    .success(false)
                    .error(e.getMessage())
                    .build());
                    
                errors.add(BatchTokenizeResponse.ErrorDetail.builder()
                    .index(i)
                    .error(e.getMessage())
                    .build());
            }
        }
        
        return BatchTokenizeResponse.builder()
            .results(results)
            .total(request.getTokens().size())
            .successful(successCount)
            .failed(errors.size())
            .errors(errors.isEmpty() ? null : errors)
            .build();
    }
    
    /**
     * Get vault statistics
     */
    public VaultStatsResponse getVaultStats() {
        try {
            var health = vaultService.getHealth();
            var transformations = vaultService.getAvailableTransformations();
            
            return VaultStatsResponse.builder()
                .vaultConnected(health != null && health.isInitialized())
                .vaultSealed(health != null && health.isSealed())
                .transformEngineEnabled(true)
                .availableTransformations(transformations)
                .build();
                
        } catch (Exception e) {
            log.error("Error getting vault stats: {}", e.getMessage());
            return VaultStatsResponse.builder()
                .vaultConnected(false)
                .vaultSealed(true)
                .transformEngineEnabled(false)
                .build();
        }
    }
}

