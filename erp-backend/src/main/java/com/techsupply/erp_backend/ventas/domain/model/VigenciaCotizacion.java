package com.techsupply.erp_backend.ventas.domain.model;
import com.techsupply.erp_backend.common.domain.FechaNegocio;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Objects;

/** Conversión determinista de instante a fecha de negocio de TechSupply. */
public final class VigenciaCotizacion {
    private VigenciaCotizacion() {}
    public static LocalDate fechaNegocio(Instant instante) { return FechaNegocio.de(instante); }
    public static boolean vigente(LocalDate limite, LocalDate fecha) {
        return !Objects.requireNonNull(fecha).isAfter(Objects.requireNonNull(limite));
    }
}
