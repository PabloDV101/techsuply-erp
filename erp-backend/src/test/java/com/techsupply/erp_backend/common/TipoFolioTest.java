package com.techsupply.erp_backend.common;

import com.techsupply.erp_backend.common.domain.TipoFolio;
import com.techsupply.erp_backend.common.infrastructure.GeneradorFolios;
import java.util.Arrays;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.server.ResponseStatusException;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class TipoFolioTest {
    @Test void conservaLosFormatosHistoricosDeCadaDocumento() {
        assertThat(TipoFolio.ORDEN_COMPRA.formatear(1)).isEqualTo("OC-000000000001");
        assertThat(TipoFolio.RECEPCION_COMPRA.formatear(25)).isEqualTo("RC-000000000025");
        assertThat(TipoFolio.FACTURA_PROVEEDOR.formatear(7)).isEqualTo("FP-000000000007");
        assertThat(TipoFolio.CONTEO_INVENTARIO.formatear(3)).isEqualTo("CI-000000000003");
        assertThat(TipoFolio.AJUSTE_INVENTARIO.formatear(3)).isEqualTo("AI-000000000003");
        assertThat(TipoFolio.COTIZACION.formatear(42)).isEqualTo("COT-000000000042");
        assertThat(TipoFolio.PEDIDO_VENTA.formatear(42)).isEqualTo("PED-000000000042");
        assertThat(TipoFolio.DESPACHO.formatear(42)).isEqualTo("DES-000000000042");
        assertThat(TipoFolio.FACTURA_VENTA.formatear(42)).isEqualTo("FAC-000000000042");
        assertThat(TipoFolio.ASIENTO_CONTABLE.formatear(9)).isEqualTo("AS-0000000009");
        assertThat(TipoFolio.COBRO_CLIENTE.formatear(9)).isEqualTo("CB-0000000009");
        assertThat(TipoFolio.PAGO_PROVEEDOR.formatear(9)).isEqualTo("PP-0000000009");
    }

    @Test void losFoliosCabenEnLaColumnaVarchar30YNoComparteSecuencias() {
        Arrays.stream(TipoFolio.values()).forEach(tipo ->
            assertThat(tipo.formatear(tipo == TipoFolio.ASIENTO_CONTABLE || tipo == TipoFolio.COBRO_CLIENTE
                || tipo == TipoFolio.PAGO_PROVEEDOR ? 9_999_999_999L : 999_999_999_999L)).hasSizeLessThanOrEqualTo(30));
        assertThat(Arrays.stream(TipoFolio.values()).map(TipoFolio::secuencia).distinct()).hasSize(TipoFolio.values().length);
    }

    @Test void rechazaConsecutivosFueraDeRango() {
        assertThatThrownBy(() -> TipoFolio.ORDEN_COMPRA.formatear(0)).isInstanceOf(IllegalStateException.class);
        assertThatThrownBy(() -> TipoFolio.ORDEN_COMPRA.formatear(1_000_000_000_000L)).isInstanceOf(IllegalStateException.class);
        assertThatThrownBy(() -> TipoFolio.ASIENTO_CONTABLE.formatear(10_000_000_000L)).isInstanceOf(IllegalStateException.class);
    }

    @Test void elGeneradorUsaLaSecuenciaDelTipoYTraduceElAgotamientoA409() {
        JdbcTemplate db = mock(JdbcTemplate.class);
        when(db.queryForObject(eq("select nextval('pedido_venta_folio_seq')"), eq(Long.class))).thenReturn(15L);
        when(db.queryForObject(eq("select nextval('asiento_contable_folio_seq')"), eq(Long.class))).thenReturn(10_000_000_000L);
        var generador = new GeneradorFolios(db);

        assertThat(generador.siguiente(TipoFolio.PEDIDO_VENTA)).isEqualTo("PED-000000000015");
        assertThatThrownBy(() -> generador.siguiente(TipoFolio.ASIENTO_CONTABLE))
            .isInstanceOfSatisfying(ResponseStatusException.class,
                ex -> assertThat(ex.getStatusCode()).isEqualTo(HttpStatus.CONFLICT));
    }
}
