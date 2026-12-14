package com.techsupply.erp_backend.maestros.infrastructure.persistence;

import com.techsupply.erp_backend.maestros.application.dto.TextoBusqueda;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.Predicate;
import jakarta.persistence.criteria.Root;
import java.util.Arrays;

/** Coincidencia parcial de un texto ya normalizado en cualquiera de las columnas indicadas. */
public final class BusquedaParcial {
    private BusquedaParcial() {}

    public static Predicate en(Root<?> root, CriteriaBuilder builder, String texto, String... campos) {
        String patron = "%" + escapeLike(texto) + "%";
        return builder.or(Arrays.stream(campos)
            .map(campo -> builder.like(builder.function("translate", String.class,
                builder.lower(root.get(campo)), builder.literal(TextoBusqueda.CON_ACENTO),
                builder.literal(TextoBusqueda.SIN_ACENTO)), patron, '\\'))
            .toArray(Predicate[]::new));
    }

    static String escapeLike(String value) {
        return value.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
    }
}
