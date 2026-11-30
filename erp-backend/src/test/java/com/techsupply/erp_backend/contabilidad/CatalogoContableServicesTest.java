package com.techsupply.erp_backend.contabilidad;

import com.techsupply.erp_backend.audit.application.AuditAction;
import com.techsupply.erp_backend.audit.application.AuditField;
import com.techsupply.erp_backend.audit.application.AuditTrail;
import com.techsupply.erp_backend.contabilidad.application.CuentaContableService;
import com.techsupply.erp_backend.contabilidad.application.dto.CuentaContableWriteRequest;
import com.techsupply.erp_backend.contabilidad.domain.model.CuentaContable;
import com.techsupply.erp_backend.contabilidad.domain.model.NaturalezaCuenta;
import com.techsupply.erp_backend.contabilidad.domain.model.TipoCuenta;
import com.techsupply.erp_backend.contabilidad.infrastructure.persistence.CuentaContableRepository;
import com.techsupply.erp_backend.contabilidad.infrastructure.persistence.PartidaAsientoRepository;
import jakarta.persistence.EntityManager;
import java.util.Optional;
import java.util.Set;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

/** Reglas del catálogo de cuentas: jerarquía, historia contable y auditoría de cambios. */
class CatalogoContableServicesTest {
    private final CuentaContableRepository cuentas = mock(CuentaContableRepository.class);
    private final PartidaAsientoRepository partidas = mock(PartidaAsientoRepository.class);
    private final JdbcTemplate db = mock(JdbcTemplate.class);
    private final AuditTrail audit = mock(AuditTrail.class);
    private final CuentaContableService service =
        new CuentaContableService(cuentas, partidas, db, mock(EntityManager.class), audit);

    private static CuentaContable cuenta(long id, String codigo, short nivel, Long padre, boolean movimientos) {
        var c = new CuentaContable(codigo, "Cuenta " + codigo, TipoCuenta.ACTIVO, NaturalezaCuenta.DEUDORA, nivel, padre, movimientos);
        ReflectionTestUtils.setField(c, "id", id);
        return c;
    }

    private static CuentaContableWriteRequest req(String codigo, Long padre, boolean movimientos) {
        return new CuentaContableWriteRequest(codigo, "Caja", TipoCuenta.ACTIVO, NaturalezaCuenta.DEUDORA, padre, movimientos);
    }

    private static void status(Runnable r, HttpStatus s, String reason) {
        assertThatThrownBy(r::run).isInstanceOfSatisfying(ResponseStatusException.class, ex -> {
            assertThat(ex.getStatusCode()).isEqualTo(s);
            assertThat(ex.getReason()).contains(reason);
        });
    }

    @Test void creaCuentaHijaConNivelDelPadreBloqueandoElCatalogo() {
        when(cuentas.findById(1L)).thenReturn(Optional.of(cuenta(1, "1", (short) 1, null, false)));
        when(cuentas.save(any())).thenAnswer(inv -> { CuentaContable c = inv.getArgument(0); ReflectionTestUtils.setField(c, "id", 2L); return c; });

        var creada = service.crear(req(" 1101 ", 1L, true));

        assertThat(creada.codigo()).isEqualTo("1101");
        assertThat(creada.nivel()).isEqualTo((short) 2);
        verify(db).execute(startsWith("select pg_advisory_xact_lock"));
        verify(audit).change(AuditAction.ACCOUNTING_ACCOUNT_CREATED, 2L);
    }

    @Test void rechazaCodigoDuplicadoPadreInvalidoOCiclo() {
        when(cuentas.existsByCodigoIgnoreCase("1101")).thenReturn(true);
        status(() -> service.crear(req("1101", null, true)), HttpStatus.CONFLICT, "duplicado");
        status(() -> service.crear(req("   ", null, true)), HttpStatus.BAD_REQUEST, "Código inválido");

        when(cuentas.findById(9L)).thenReturn(Optional.empty());
        status(() -> service.crear(req("1102", 9L, true)), HttpStatus.NOT_FOUND, "padre");

        when(cuentas.findById(3L)).thenReturn(Optional.of(cuenta(3, "11", (short) 1, null, true)));
        status(() -> service.crear(req("1103", 3L, true)), HttpStatus.CONFLICT, "agrupadora");

        // 5 -> 6 -> 5: la jerarquía existente ya contiene un ciclo
        when(cuentas.findById(5L)).thenReturn(Optional.of(cuenta(5, "5", (short) 2, 6L, false)));
        when(cuentas.findById(6L)).thenReturn(Optional.of(cuenta(6, "6", (short) 1, 5L, false)));
        status(() -> service.crear(req("1104", 5L, true)), HttpStatus.CONFLICT, "Ciclo");
        verify(cuentas, never()).save(any());
    }

    @Test void cuentaConPartidasSoloAdmiteCambiosNoEstructurales() {
        var existente = cuenta(7, "1101", (short) 1, null, true);
        when(cuentas.bloquearPorId(7L)).thenReturn(Optional.of(existente));
        when(partidas.existsByCuentaContableId(7L)).thenReturn(true);

        status(() -> service.actualizar(7L, req("1199", null, true)), HttpStatus.CONFLICT, "cambios estructurales");
        status(() -> service.cambiarEstado(7L, false), HttpStatus.CONFLICT, "no puede darse de baja");

        var actualizada = service.actualizar(7L, req("1101", null, true));
        assertThat(actualizada.nombre()).isEqualTo("Caja");
        verify(audit).change(AuditAction.ACCOUNTING_ACCOUNT_UPDATED, 7L, Set.of(AuditField.NOMBRE), null, null);
    }

    @Test void cuentaPadreNoAceptaMovimientosNiCambiaDeJerarquia() {
        when(cuentas.bloquearPorId(8L)).thenReturn(Optional.of(cuenta(8, "11", (short) 1, null, false)));
        when(cuentas.existsByCuentaPadreId(8L)).thenReturn(true);
        status(() -> service.actualizar(8L, req("11", null, true)), HttpStatus.CONFLICT, "padre no acepta");
        status(() -> service.actualizar(8L, req("11", 1L, false)), HttpStatus.CONFLICT, "descendientes");
        when(cuentas.bloquearPorId(99L)).thenReturn(Optional.empty());
        status(() -> service.cambiarEstado(99L, true), HttpStatus.NOT_FOUND, "no encontrada");
    }

    @Test void cambiarEstadoAuditaSoloTransicionesReales() {
        when(cuentas.bloquearPorId(4L)).thenReturn(Optional.of(cuenta(4, "4", (short) 1, null, true)));
        assertThat(service.cambiarEstado(4L, true).activa()).isTrue();
        verifyNoInteractions(audit);
        assertThat(service.cambiarEstado(4L, false).activa()).isFalse();
        verify(audit).change(eq(AuditAction.ACCOUNTING_ACCOUNT_STATUS_CHANGED), eq(4L), eq(Set.of(AuditField.ACTIVA)), any(), any());
    }
}
