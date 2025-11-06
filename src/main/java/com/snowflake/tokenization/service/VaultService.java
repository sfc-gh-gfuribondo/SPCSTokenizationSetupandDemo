package com.snowflake.tokenization.service;

import com.snowflake.tokenization.config.VaultProperties;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.vault.core.VaultTemplate;
import org.springframework.vault.support.VaultHealth;
import org.springframework.vault.support.VaultResponse;

import java.util.*;

/**
 * Service for interacting with HashiCorp Vault Transform Secrets Engine
 * 
 * This service handles all tokenization operations using Vault's
 * Transform engine for secure tokenization with format-preserving
 * encryption capabilities.
 */
@Slf4j
@Service
public class VaultService {
    
    @Autowired
    private VaultTemplate vaultTemplate;
    
    @Autowired
    private VaultProperties vaultProperties;
    
    /**
     * Tokenize (encode) sensitive data using Vault Transform
     */
    public String encode(String plaintext, String dataType) {
        try {
            String transformation = vaultProperties.getTransformationForType(dataType);
            String path = String.format("%s/encode/%s", 
                vaultProperties.getTransformPath(), 
                transformation);
            
            Map<String, Object> request = new HashMap<>();
            request.put("value", plaintext);
            
            VaultResponse response = vaultTemplate.write(path, request);
            
            if (response != null && response.getData() != null) {
                String encoded = (String) response.getData().get("encoded_value");
                log.debug("Successfully encoded data with transformation: {}", transformation);
                return encoded;
            }
            
            throw new RuntimeException("Failed to encode data: No response from Vault");
            
        } catch (Exception e) {
            log.error("Error encoding data: {}", e.getMessage(), e);
            throw new RuntimeException("Failed to tokenize data: " + e.getMessage(), e);
        }
    }
    
    /**
     * Detokenize (decode) data using Vault Transform
     */
    public String decode(String encoded, String dataType) {
        try {
            String transformation = vaultProperties.getTransformationForType(dataType);
            String path = String.format("%s/decode/%s", 
                vaultProperties.getTransformPath(), 
                transformation);
            
            Map<String, Object> request = new HashMap<>();
            request.put("value", encoded);
            
            VaultResponse response = vaultTemplate.read(path);
            
            // For decode operations, we need to write then read
            response = vaultTemplate.write(path, request);
            
            if (response != null && response.getData() != null) {
                String decoded = (String) response.getData().get("decoded_value");
                log.debug("Successfully decoded data with transformation: {}", transformation);
                return decoded;
            }
            
            throw new RuntimeException("Failed to decode data: No response from Vault");
            
        } catch (Exception e) {
            log.error("Error decoding data: {}", e.getMessage(), e);
            throw new RuntimeException("Failed to detokenize data: " + e.getMessage(), e);
        }
    }
    
    /**
     * Batch encode multiple values
     */
    public List<String> batchEncode(List<String> plaintexts, String dataType) {
        List<String> results = new ArrayList<>();
        
        for (String plaintext : plaintexts) {
            try {
                results.add(encode(plaintext, dataType));
            } catch (Exception e) {
                log.error("Error in batch encode for item: {}", e.getMessage());
                results.add(null);
            }
        }
        
        return results;
    }
    
    /**
     * Batch decode multiple values
     */
    public List<String> batchDecode(List<String> encodedValues, String dataType) {
        List<String> results = new ArrayList<>();
        
        for (String encoded : encodedValues) {
            try {
                results.add(decode(encoded, dataType));
            } catch (Exception e) {
                log.error("Error in batch decode for item: {}", e.getMessage());
                results.add(null);
            }
        }
        
        return results;
    }
    
    /**
     * Check if Vault is healthy and accessible
     */
    public boolean isHealthy() {
        try {
            VaultHealth health = vaultTemplate.opsForSys().health();
            return health.isInitialized() && !health.isSealed();
        } catch (Exception e) {
            log.error("Error checking Vault health: {}", e.getMessage());
            return false;
        }
    }
    
    /**
     * Get Vault health details
     */
    public VaultHealth getHealth() {
        try {
            return vaultTemplate.opsForSys().health();
        } catch (Exception e) {
            log.error("Error getting Vault health: {}", e.getMessage());
            return null;
        }
    }
    
    /**
     * Get available transformations
     */
    public Map<String, String> getAvailableTransformations() {
        return new HashMap<>(vaultProperties.getTransformations());
    }
}

