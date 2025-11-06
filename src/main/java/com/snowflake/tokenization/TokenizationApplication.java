package com.snowflake.tokenization;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.EnableConfigurationProperties;

/**
 * Main Spring Boot Application for SPCS Tokenization Service
 * 
 * This application provides enterprise tokenization capabilities
 * using HashiCorp Vault as the tokenization engine, deployed on
 * Snowflake Snowpark Container Services (SPCS).
 * 
 * @author Snowflake Professional Services
 * @version 1.0.0
 */
@SpringBootApplication
@EnableConfigurationProperties
public class TokenizationApplication {

    public static void main(String[] args) {
        SpringApplication.run(TokenizationApplication.class, args);
    }
}

