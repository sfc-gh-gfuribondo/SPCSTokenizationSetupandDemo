package com.snowflake.tokenization.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.vault.authentication.TokenAuthentication;
import org.springframework.vault.client.VaultEndpoint;
import org.springframework.vault.core.VaultTemplate;
import org.springframework.vault.support.VaultToken;

import java.net.URI;

/**
 * Configuration for HashiCorp Vault integration
 * 
 * This configuration sets up the Vault client for tokenization operations
 * using the Transform Secrets Engine.
 */
@Configuration
public class VaultConfig {
    
    @Value("${vault.uri:http://localhost:8200}")
    private String vaultUri;
    
    @Value("${vault.token:root}")
    private String vaultToken;
    
    @Bean
    public VaultTemplate vaultTemplate() {
        VaultEndpoint endpoint = VaultEndpoint.from(URI.create(vaultUri));
        VaultToken token = VaultToken.of(vaultToken);
        
        return new VaultTemplate(endpoint, new TokenAuthentication(token));
    }
}

