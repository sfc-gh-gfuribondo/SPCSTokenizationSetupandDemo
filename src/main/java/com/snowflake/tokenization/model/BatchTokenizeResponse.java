package com.snowflake.tokenization.model;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * Response model for batch tokenization endpoint
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class BatchTokenizeResponse {
    
    @JsonProperty("results")
    private List<TokenizeResponse> results;
    
    @JsonProperty("total")
    private Integer total;
    
    @JsonProperty("successful")
    private Integer successful;
    
    @JsonProperty("failed")
    private Integer failed;
    
    @JsonProperty("errors")
    private List<ErrorDetail> errors;
    
    @Data
    @Builder
    @NoArgsConstructor
    @AllArgsConstructor
    public static class ErrorDetail {
        @JsonProperty("index")
        private Integer index;
        
        @JsonProperty("error")
        private String error;
    }
}

