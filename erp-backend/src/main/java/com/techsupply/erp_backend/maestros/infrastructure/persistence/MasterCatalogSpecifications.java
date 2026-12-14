package com.techsupply.erp_backend.maestros.infrastructure.persistence;

import com.techsupply.erp_backend.maestros.application.dto.MasterCatalogSearchCriteria;
import jakarta.persistence.criteria.Predicate;
import java.util.ArrayList;
import java.util.List;
import org.springframework.data.jpa.domain.Specification;

/** Shared by the catalogs with codigo/activo columns; each one indicates its name attribute. */
public final class MasterCatalogSpecifications {
    private MasterCatalogSpecifications() {}

    public static <T> Specification<T> matching(MasterCatalogSearchCriteria criteria, String campoNombre) {
        return (root, query, builder) -> {
            List<Predicate> predicates = new ArrayList<>();
            if (criteria.codigo() != null) predicates.add(builder.equal(root.get("codigo"), criteria.codigo()));
            if (criteria.buscar() != null) predicates.add(BusquedaParcial.en(root, builder, criteria.buscar(), "codigo", campoNombre));
            if (criteria.activo() != null) predicates.add(builder.equal(root.get("activo"), criteria.activo()));
            return builder.and(predicates.toArray(Predicate[]::new));
        };
    }
}
