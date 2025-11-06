package com.snowflake.tokenization.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.context.annotation.Configuration;

import java.util.HashMap;
import java.util.Map;

/**
 * Configuration properties for Vault integration
 */
@Data
@Configuration
@ConfigurationProperties(prefix = "vault")
public class VaultProperties {
    
    private String uri = "http://localhost:8200";
    private String token = "root";
    private String transformPath = "transform";
    private String rolePrefix = "tokenization-";
    
    /**
     * Mapping of data types to Vault transformation names
     */
    private Map<String, String> transformations = new HashMap<>() {{
        put("credit_card", "credit-card-transform");
        put("ssn", "ssn-transform");
        put("email", "email-transform");
        put("custom", "default-transform");
    }};
    
    /**
     * Get transformation name for a given data type
     */
    public String getTransformationForType(String dataType) {
        return transformations.getOrDefault(
            dataType.toLowerCase(), 
            transformations.get("custom")
        );
    }
}

