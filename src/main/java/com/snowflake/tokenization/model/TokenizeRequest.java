package com.snowflake.tokenization.model;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Request model for tokenization endpoint
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TokenizeRequest {
    
    @NotBlank(message = "Data field is required")
    @JsonProperty("data")
    private String data;
    
    @JsonProperty("data_type")
    @Builder.Default
    private String dataType = "custom";
    
    @JsonProperty("transformation")
    private String transformation;
}

