package com.snowflake.tokenization.model;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.NotEmpty;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * Request model for batch detokenization endpoint
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BatchDetokenizeRequest {
    
    @NotEmpty(message = "Tokens list cannot be empty")
    @JsonProperty("tokens")
    private List<String> tokens;
    
    @JsonProperty("data_type")
    private String dataType;
}

