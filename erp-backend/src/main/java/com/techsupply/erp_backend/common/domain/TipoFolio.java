package com.techsupply.erp_backend.common.domain;

import java.util.Locale;

/**
 * Catálogo de documentos con folio legible. Cada tipo conoce su prefijo, la secuencia PostgreSQL
 * que lo alimenta y el número de dígitos con que se rellena el consecutivo.
 *
 * <p>Los formatos replican exactamente los folios existentes en la base (por ejemplo
 * {@code OC-000000000001} o {@code AS-0000000001}); cambiarlos rompería la continuidad de folios.
 */
public enum TipoFolio {
    ORDEN_COMPRA("OC", "orden_compra_folio_seq", 12),
    RECEPCION_COMPRA("RC", "recepcion_compra_folio_seq", 12),
    FACTURA_PROVEEDOR("FP", "factura_proveedor_folio_seq", 12),
    CONTEO_INVENTARIO("CI", "conteo_inventario_folio_seq", 12),
    AJUSTE_INVENTARIO("AI", "ajuste_inventario_folio_seq", 12),
    COTIZACION("COT", "cotizacion_folio_seq", 12),
    PEDIDO_VENTA("PED", "pedido_venta_folio_seq", 12),
    DESPACHO("DES", "despacho_folio_seq", 12),
    FACTURA_VENTA("FAC", "factura_venta_folio_seq", 12),
    ASIENTO_CONTABLE("AS", "asiento_contable_folio_seq", 10),
    COBRO_CLIENTE("CB", "cobro_cliente_folio_seq", 10),
    PAGO_PROVEEDOR("PP", "pago_proveedor_folio_seq", 10);

    private final String prefijo;
    private final String secuencia;
    private final int digitos;
    private final long maximo;

    TipoFolio(String prefijo, String secuencia, int digitos) {
        this.prefijo = prefijo;
        this.secuencia = secuencia;
        this.digitos = digitos;
        this.maximo = (long) Math.pow(10, digitos) - 1;
    }

    /** Nombre de la secuencia PostgreSQL; constante del servidor, nunca entrada externa. */
    public String secuencia() { return secuencia; }

    /**
     * Función pura: convierte un consecutivo en folio. Rechaza valores fuera del rango representable
     * para no generar folios de longitud variable ni colisiones al truncar.
     */
    public String formatear(long consecutivo) {
        if (consecutivo < 1 || consecutivo > maximo) {
            throw new IllegalStateException("Secuencia de folios agotada para " + name());
        }
        return prefijo + "-" + String.format(Locale.ROOT, "%0" + digitos + "d", consecutivo);
    }
}
