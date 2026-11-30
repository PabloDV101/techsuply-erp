package com.techsupply.erp_backend.security.infrastructure.security;

import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.Base64;
import org.springframework.stereotype.Component;

@Component
public class OpaqueTokenService {
    private final SecureRandom secureRandom = new SecureRandom();

    public String generarToken() {
        byte[] bytes = new byte[32];
        secureRandom.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    /** Se almacena el digest, no el token Bearer original. */
    public String calcularHash(String token) {
        return com.techsupply.erp_backend.common.domain.Hashes.sha256Hex(token);
    }

    public boolean hashesIguales(String rawToken, String storedHash) {
        return MessageDigest.isEqual(
            calcularHash(rawToken).getBytes(java.nio.charset.StandardCharsets.US_ASCII),
            storedHash.getBytes(java.nio.charset.StandardCharsets.US_ASCII)
        );
    }
}
