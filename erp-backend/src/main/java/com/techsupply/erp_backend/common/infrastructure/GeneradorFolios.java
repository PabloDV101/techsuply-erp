package com.techsupply.erp_backend.common.infrastructure;

import com.techsupply.erp_backend.common.domain.TipoFolio;
import java.util.Objects;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import org.springframework.web.server.ResponseStatusException;

/**
 * Fábrica de folios documentales (patrón Factory). Centraliza la obtención del consecutivo desde la
 * secuencia PostgreSQL y su formato, que antes se repetía en cada servicio de compras, inventario,
 * ventas y contabilidad.
 *
 * <p>Debe llamarse dentro de la transacción de negocio que inserta el documento. Las secuencias de
 * PostgreSQL no se revierten, por lo que un rollback deja huecos en la numeración, igual que antes.
 */
@Component
public class GeneradorFolios {
    private final JdbcTemplate db;

    public GeneradorFolios(JdbcTemplate db) { this.db = db; }

    /** Reserva el siguiente consecutivo del tipo y devuelve el folio formateado. */
    public String siguiente(TipoFolio tipo) {
        Objects.requireNonNull(tipo, "tipo");
        // El nombre de la secuencia proviene del enum (constante del servidor), no de la solicitud.
        long consecutivo = Objects.requireNonNull(
            db.queryForObject("select nextval('" + tipo.secuencia() + "')", Long.class));
        try {
            return tipo.formatear(consecutivo);
        } catch (IllegalStateException ex) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Secuencia de folios agotada");
        }
    }
}
