package com.techsupply.erp_backend.common.domain;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Objects;

/**
 * Fecha de negocio de TechSupply. Todas las fechas contables, de vigencia y de reportes se calculan en
 * la zona de la empresa a partir del {@link Clock} inyectado, nunca del reloj del sistema directamente,
 * para que el comportamiento sea determinista y comprobable en pruebas.
 */
public final class FechaNegocio {
    /** Zona horaria oficial de operación (las consultas SQL de reportes usan la misma). */
    public static final ZoneId ZONA = ZoneId.of("America/Mexico_City");

    private FechaNegocio() {}

    /** Función pura: fecha de negocio correspondiente a un instante. */
    public static LocalDate de(Instant instante) {
        return LocalDate.ofInstant(Objects.requireNonNull(instante, "instante"), ZONA);
    }

    /** Fecha de negocio actual según el reloj recibido. */
    public static LocalDate hoy(Clock clock) {
        return de(Objects.requireNonNull(clock, "clock").instant());
    }
}
