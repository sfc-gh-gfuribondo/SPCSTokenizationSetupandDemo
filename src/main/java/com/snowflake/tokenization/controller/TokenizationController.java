package com.snowflake.tokenization.controller;

import com.snowflake.tokenization.model.*;
import com.snowflake.tokenization.service.TokenizationService;
import com.snowflake.tokenization.service.VaultService;
import jakarta.validation.Valid;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/**
 * REST API Controller for tokenization operations
 * 
 * Provides endpoints for:
 * - Health checks
 * - Single and batch tokenization
 * - Single and batch detokenization
 * - Vault statistics
 */
@Slf4j
@RestController
@RequestMapping("/api/v1")
public class TokenizationController {
    
    @Autowired
    private TokenizationService tokenizationService;
    
    @Autowired
    private VaultService vaultService;
    
    @Value("${spring.application.version:1.0.0}")
    private String version;
    
    /**
     * Health check endpoint
     * GET /api/v1/health
     */
    @GetMapping("/health")
    public ResponseEntity<HealthResponse> health() {
        log.debug("Health check requested");
        
        boolean vaultHealthy = vaultService.isHealthy();
        
        HealthResponse response = HealthResponse.builder()
            .status(vaultHealthy ? "healthy" : "degraded")
            .service("tokenization")
            .version(version)
            .vaultStatus(vaultHealthy ? "connected" : "disconnected")
            .build();
            
        return ResponseEntity.ok(response);
    }
    
    /**
     * Get vault statistics
     * GET /api/v1/stats
     */
    @GetMapping("/stats")
    public ResponseEntity<VaultStatsResponse> stats() {
        log.debug("Stats requested");
        
        VaultStatsResponse stats = tokenizationService.getVaultStats();
        return ResponseEntity.ok(stats);
    }
    
    /**
     * Tokenize sensitive data
     * POST /api/v1/tokenize
     */
    @PostMapping("/tokenize")
    public ResponseEntity<TokenizeResponse> tokenize(
            @Valid @RequestBody TokenizeRequest request) {
        
        log.info("Tokenization request for data type: {}", request.getDataType());
        
        TokenizeResponse response = tokenizationService.tokenize(request);
        
        HttpStatus status = response.getSuccess() ? HttpStatus.OK : HttpStatus.BAD_REQUEST;
        return ResponseEntity.status(status).body(response);
    }
    
    /**
     * Detokenize data
     * POST /api/v1/detokenize
     */
    @PostMapping("/detokenize")
    public ResponseEntity<DetokenizeResponse> detokenize(
            @Valid @RequestBody DetokenizeRequest request) {
        
        log.info("Detokenization request");
        
        DetokenizeResponse response = tokenizationService.detokenize(request);
        
        HttpStatus status = response.getSuccess() ? HttpStatus.OK : HttpStatus.BAD_REQUEST;
        return ResponseEntity.status(status).body(response);
    }
    
    /**
     * Batch tokenize multiple values
     * POST /api/v1/batch/tokenize
     */
    @PostMapping("/batch/tokenize")
    public ResponseEntity<BatchTokenizeResponse> batchTokenize(
            @Valid @RequestBody BatchTokenizeRequest request) {
        
        log.info("Batch tokenization request for {} items", request.getItems().size());
        
        BatchTokenizeResponse response = tokenizationService.batchTokenize(request);
        return ResponseEntity.ok(response);
    }
    
    /**
     * Batch detokenize multiple tokens
     * POST /api/v1/batch/detokenize
     */
    @PostMapping("/batch/detokenize")
    public ResponseEntity<BatchTokenizeResponse> batchDetokenize(
            @Valid @RequestBody BatchDetokenizeRequest request) {
        
        log.info("Batch detokenization request for {} tokens", request.getTokens().size());
        
        BatchTokenizeResponse response = tokenizationService.batchDetokenize(request);
        return ResponseEntity.ok(response);
    }
    
    /**
     * Global exception handler
     */
    @ExceptionHandler(Exception.class)
    public ResponseEntity<ErrorResponse> handleException(Exception e) {
        log.error("Unhandled exception: {}", e.getMessage(), e);
        
        ErrorResponse error = ErrorResponse.builder()
            .error(e.getMessage())
            .message("An error occurred processing your request")
            .build();
            
        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR).body(error);
    }
    
    /**
     * Error response model
     */
    @lombok.Data
    @lombok.Builder
    @lombok.NoArgsConstructor
    @lombok.AllArgsConstructor
    static class ErrorResponse {
        private String error;
        private String message;
    }
}

