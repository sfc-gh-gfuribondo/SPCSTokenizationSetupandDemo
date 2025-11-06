package com.snowflake.tokenization.model;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * Request model for batch tokenization endpoint
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BatchTokenizeRequest {
    
    @NotEmpty(message = "Items list cannot be empty")
    @Valid
    @JsonProperty("items")
    private List<TokenizeRequest> items;
}

