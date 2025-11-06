package com.snowflake.tokenization.model;

import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.Map;

/**
 * Response model for vault statistics endpoint
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class VaultStatsResponse {
    
    @JsonProperty("vault_connected")
    private Boolean vaultConnected;
    
    @JsonProperty("vault_sealed")
    private Boolean vaultSealed;
    
    @JsonProperty("transform_engine_enabled")
    private Boolean transformEngineEnabled;
    
    @JsonProperty("available_transformations")
    private Map<String, String> availableTransformations;
}

