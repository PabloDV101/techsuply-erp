package com.techsupply.erp_backend.common.domain;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.Objects;

/**
 * Funciones puras de huella criptográfica. Se usan para guardar la huella de una solicitud
 * idempotente (no su contenido) y para almacenar solo el digest de los tokens de sesión.
 */
public final class Hashes {
    private Hashes() {}

    /** SHA-256 del texto en UTF-8, codificado en hexadecimal en minúsculas (64 caracteres). */
    public static String sha256Hex(String value) {
        Objects.requireNonNull(value, "value");
        try {
            return HexFormat.of().formatHex(
                MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException ex) {
            throw new IllegalStateException("SHA-256 no está disponible en esta JVM", ex);
        }
    }
}
