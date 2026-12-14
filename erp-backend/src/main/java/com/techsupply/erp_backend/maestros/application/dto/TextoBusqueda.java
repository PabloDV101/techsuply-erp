package com.techsupply.erp_backend.maestros.application.dto;

import java.util.Locale;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

/** Normaliza el filtro "buscar": texto parcial sin distinguir mayúsculas ni acentos. */
public final class TextoBusqueda {
    public static final int LONGITUD_MAXIMA = 100;
    /** Pares de sustitución compartidos con la consulta SQL; la ñ se conserva porque distingue palabras.
     *  Incluye mayúsculas porque lower() de PostgreSQL depende de la configuración regional de la base. */
    public static final String CON_ACENTO = "áéíóúüÁÉÍÓÚÜÑ";
    public static final String SIN_ACENTO = "aeiouuaeiouuñ";

    private TextoBusqueda() {}

    public static String normalizar(String valor) {
        if (valor == null) return null;
        String texto = valor.trim().toLowerCase(Locale.ROOT);
        if (texto.isEmpty() || texto.length() > LONGITUD_MAXIMA)
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Texto de búsqueda no válido");
        for (int i = 0; i < CON_ACENTO.length(); i++) texto = texto.replace(CON_ACENTO.charAt(i), SIN_ACENTO.charAt(i));
        return texto;
    }
}
