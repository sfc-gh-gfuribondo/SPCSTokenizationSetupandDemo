package com.snowflake.tokenization.model;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Request model for detokenization endpoint
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class DetokenizeRequest {
    
    @NotBlank(message = "Token field is required")
    @JsonProperty("token")
    private String token;
    
    @JsonProperty("data_type")
    private String dataType;
    
    @JsonProperty("transformation")
    private String transformation;
}

