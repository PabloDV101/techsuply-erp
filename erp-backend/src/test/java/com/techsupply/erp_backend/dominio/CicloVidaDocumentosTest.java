package com.techsupply.erp_backend.dominio;

import com.techsupply.erp_backend.compras.domain.model.*;
import com.techsupply.erp_backend.contabilidad.domain.model.*;
import com.techsupply.erp_backend.inventario.domain.model.*;
import com.techsupply.erp_backend.maestros.domain.model.Almacen;
import com.techsupply.erp_backend.maestros.domain.model.Departamento;
import com.techsupply.erp_backend.maestros.domain.model.Producto;
import com.techsupply.erp_backend.maestros.domain.model.Proveedor;
import com.techsupply.erp_backend.security.domain.model.Usuario;
import com.techsupply.erp_backend.ventas.domain.model.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** Ciclos de vida completos de los documentos: estados, invariantes y datos que conservan. */
class CicloVidaDocumentosTest {
    private static final Instant T = Instant.parse("2026-11-28T18:00:00Z");
    private static final LocalDate HOY = LocalDate.of(2026, 11, 28);

    private static <E> E conId(E entity, long id) { ReflectionTestUtils.setField(entity, "id", id); return entity; }
    private static BigDecimal n(String v) { return new BigDecimal(v); }

    @Nested
    class Ventas {
        private Cotizacion cotizacion() {
            var lineas = List.of(new ValoresVenta.Linea(n("3"), n("10.00"), n("10"), n("16")));
            var c = new Cotizacion("COT-000000000001", 7L, 2L, T, HOY.plusDays(10), "clave-cot", CalculoCotizacion.calcular(lineas));
            return conId(c, 1L);
        }

        @Test void cotizacionPedidoDespachoYFacturaConservanCondiciones() {
            Cotizacion cot = cotizacion();
            assertThat(cot.getEstado()).isEqualTo(EstadoCotizacion.BORRADOR);
            cot.emitir(HOY);
            cot.aceptar(HOY);
            assertThat(cot.getEstado()).isEqualTo(EstadoCotizacion.ACEPTADA);
            assertThat(cot.getTotal()).isEqualByComparingTo("31.32");

            var lineaCot = conId(new DetalleCotizacion(1L, 50L, new ValoresVenta.Linea(n("3"), n("10.00"), n("10"), n("16"))), 11L);
            PedidoVenta pedido = conId(new PedidoVenta("PED-000000000001", cot, 4L, 2L, T, "clave-ped"), 20L);
            assertThat(pedido.getClienteId()).isEqualTo(7L);
            assertThat(pedido.getVendedorUsuarioId()).isEqualTo(2L);
            assertThat(pedido.getModalidad()).isEqualTo(ModalidadVenta.CONTADO);
            assertThat(pedido.getCanal()).isEqualTo(CanalVenta.INTERNO);
            assertThat(pedido.getTotal()).isEqualByComparingTo(cot.getTotal());

            var lineaPedido = conId(new DetallePedido(20L, lineaCot), 30L);
            assertThat(lineaPedido.pendiente()).isEqualByComparingTo("3");
            assertThat(lineaPedido.lineaComercial()).isEqualTo(lineaCot.lineaComercial());

            pedido.confirmar();
            pedido.registrarDespacho(false);
            assertThat(pedido.getEstado()).isEqualTo(EstadoPedidoVenta.PARCIALMENTE_DESPACHADO);
            pedido.registrarDespacho(true);
            assertThat(pedido.getEstado()).isEqualTo(EstadoPedidoVenta.DESPACHADO);
            assertThatThrownBy(pedido::confirmar).isInstanceOf(IllegalStateException.class);
            assertThatThrownBy(() -> pedido.cancelar("Motivo", 2L, T)).isInstanceOf(IllegalStateException.class);

            Despacho despacho = new Despacho("DES-000000000001", 20L, 4L, 2L, T, "clave-des");
            assertThat(new DetalleDespacho(1L, 30L, n("3")).getCantidad()).isEqualByComparingTo("3");
            assertThatThrownBy(() -> new DetalleDespacho(1L, 30L, BigDecimal.ZERO)).isInstanceOf(IllegalArgumentException.class);
            despacho.confirmar();
            assertThatThrownBy(despacho::cancelar).isInstanceOf(IllegalStateException.class);

            FacturaVenta factura = new FacturaVenta("FAC-000000000001", pedido, 2L, HOY, "clave-fac");
            assertThat(factura.getEstado()).isEqualTo(EstadoFacturaVenta.BORRADOR);
            factura.emitir();
            assertThat(factura.getEstado()).isEqualTo(EstadoFacturaVenta.EMITIDA);
            assertThat(factura.getClienteId()).isEqualTo(7L);
            assertThatThrownBy(factura::emitir).isInstanceOf(IllegalStateException.class);
            var detalleFactura = new DetalleFacturaVenta(1L, lineaPedido, CalculoCotizacion.calcular(List.of(lineaPedido.lineaComercial())));
            assertThat(detalleFactura.getTotal()).isEqualByComparingTo("31.32");
            assertThat(detalleFactura.getProductoId()).isEqualTo(50L);
        }

        @Test void cancelacionesRespetanEstadoYMotivo() {
            Cotizacion cot = cotizacion();
            cot.cancelar();
            assertThat(cot.getEstado()).isEqualTo(EstadoCotizacion.CANCELADA);
            assertThatThrownBy(() -> cot.emitir(HOY)).isInstanceOf(IllegalStateException.class);
            assertThatThrownBy(() -> cotizacion().emitir(HOY.plusDays(30))).isInstanceOf(IllegalStateException.class);

            PedidoVenta pedido = new PedidoVenta("PED-1", cotizacion(), 4L, 2L, T, "k");
            assertThatThrownBy(() -> pedido.cancelar(" con espacios ", 2L, T)).isInstanceOf(IllegalArgumentException.class);
            assertThatThrownBy(() -> pedido.cancelar("", 2L, T)).isInstanceOf(IllegalArgumentException.class);
            pedido.cancelar("Cliente desistió", 9L, T);
            assertThat(pedido.getEstado()).isEqualTo(EstadoPedidoVenta.CANCELADO);
            assertThat(pedido.getMotivoCancelacion()).isEqualTo("Cliente desistió");
            assertThat(pedido.getCanceladoPorUsuarioId()).isEqualTo(9L);

            Despacho borrador = new Despacho("DES-2", 20L, 4L, 2L, T, "k2");
            borrador.cancelar();
            assertThat(borrador.getEstado()).isEqualTo(EstadoDespacho.CANCELADO);
            assertThatThrownBy(borrador::confirmar).isInstanceOf(IllegalStateException.class);
        }
    }

    @Nested
    class Inventario {
        @Test void conteoCapturaRecapturaYCierre() {
            ConteoInventario conteo = new ConteoInventario(" CI-1 ", 4L, 2L, HOY, ClaseConteo.CICLICO);
            assertThat(conteo.getFolio()).isEqualTo("CI-1");
            assertThatThrownBy(conteo::cerrar).isInstanceOf(IllegalStateException.class);
            conteo.capturar(50L, n("10"), n("8"), true, 3);
            conteo.capturar(50L, n("10"), n("9"), true, 3);
            assertThat(conteo.getDetalles()).singleElement().satisfies(d -> {
                assertThat(d.getCantidadContada()).isEqualByComparingTo("9");
                assertThat(d.getDiferencia()).isEqualByComparingTo("-1");
            });
            assertThatThrownBy(() -> conteo.capturar(51L, n("5"), n("5"), false, null)).isInstanceOf(IllegalArgumentException.class);
            conteo.cerrar();
            assertThat(conteo.getEstado()).isEqualTo(EstadoConteo.CERRADO);
            assertThatThrownBy(conteo::cancelar).isInstanceOf(IllegalStateException.class);
            assertThatThrownBy(() -> new ConteoInventario("CI-2", 0L, 2L, HOY, ClaseConteo.GENERAL)).isInstanceOf(IllegalArgumentException.class);
        }

        @Test void ajusteSegregaAutorizacionYExigeCostoDeSalida() {
            AjusteInventario ajuste = new AjusteInventario("AI-1", 4L, "Diferencia de conteo", 2L, "clave", T);
            assertThatThrownBy(() -> ajuste.aprobar(3L, T)).as("sin líneas").isInstanceOf(IllegalStateException.class);
            ajuste.agregarDetalle(50L, TipoAjuste.POSITIVO, n("2"), n("10.0000"), null, "sobrante");
            ajuste.agregarDetalle(51L, TipoAjuste.NEGATIVO, n("1"), null, null, null);
            assertThatThrownBy(() -> ajuste.agregarDetalle(50L, TipoAjuste.POSITIVO, n("1"), n("1"), null, null))
                .isInstanceOf(IllegalArgumentException.class);
            assertThatThrownBy(() -> ajuste.aprobar(2L, T)).hasMessageContaining("distinto del solicitante");

            ajuste.aprobar(3L, T);
            assertThat(ajuste.getAutorizadoPorUsuarioId()).isEqualTo(3L);
            assertThatThrownBy(() -> ajuste.marcarAplicado(T)).hasMessageContaining("Costo de salida pendiente");
            var negativo = ajuste.getDetalles().get(1);
            conId(negativo, 91L);
            conId(ajuste.getDetalles().get(0), 90L);
            assertThatThrownBy(() -> ajuste.fijarCostoSalida(90L, n("1"))).isInstanceOf(IllegalStateException.class);
            ajuste.fijarCostoSalida(91L, n("12.5000"));
            ajuste.marcarAplicado(T);
            assertThat(ajuste.getEstado()).isEqualTo(EstadoAjuste.APLICADO);
            assertThat(ajuste.getAplicadoEn()).isEqualTo(T);
        }

        @Test void ajusteRechazadoConservaElMotivo() {
            AjusteInventario ajuste = new AjusteInventario("AI-2", 4L, "Merma", 2L, "clave-2", T);
            ajuste.agregarDetalle(50L, TipoAjuste.NEGATIVO, n("1"), null, null, null);
            ajuste.rechazar(3L, T, " Sin evidencia ");
            assertThat(ajuste.getEstado()).isEqualTo(EstadoAjuste.RECHAZADO);
            assertThat(ajuste.getMotivoRechazo()).isEqualTo("Sin evidencia");
            assertThatThrownBy(() -> ajuste.aprobar(3L, T)).isInstanceOf(IllegalStateException.class);
        }
    }

    @Nested
    class Contabilidad {
        @Test void asientoManualSeEditaContabilizaYRevierte() {
            AsientoContable asiento = new AsientoContable("AS-1", 1L, HOY, "Ajuste manual", "clave", 2L);
            assertThat(asiento.getEstado()).isEqualTo(EstadoAsientoContable.BORRADOR);
            assertThat(asiento.getOrigenModulo()).isEqualTo("MANUAL");
            asiento.editar(HOY.minusDays(1), "Ajuste corregido");
            asiento.registrarEdicion("Fecha incorrecta", 2L, T);
            assertThat(asiento.getDescripcion()).isEqualTo("Ajuste corregido");
            assertThat(asiento.getFechaContable()).isEqualTo(HOY.minusDays(1));
            asiento.contabilizar(3L, T);
            assertThat(asiento.getContabilizadoPorUsuarioId()).isEqualTo(3L);
            asiento.revertir("Error de cuenta");
            assertThat(asiento.getEstado()).isEqualTo(EstadoAsientoContable.REVERSADO);
            assertThat(asiento.getMotivoReversion()).isEqualTo("Error de cuenta");

            AsientoContable contra = AsientoContable.contraasiento("AS-2", 1L, HOY, "Contraasiento de AS-1", "clave-2", 3L, 10L, "Error de cuenta", T);
            assertThat(contra.getEstado()).isEqualTo(EstadoAsientoContable.CONTABILIZADO);
            assertThat(contra.getContraasientoDeId()).isEqualTo(10L);

            AsientoContable cancelado = new AsientoContable("AS-3", 1L, HOY, "X", "clave-3", 2L, "VENTAS", "FACTURA_VENTA", 5L);
            cancelado.cancelar(2L, T, "Duplicado");
            assertThat(cancelado.getEstado()).isEqualTo(EstadoAsientoContable.CANCELADO);
            assertThat(cancelado.getOrigenId()).isEqualTo(5L);
            assertThatThrownBy(() -> new AsientoContable(" ", 1L, HOY, "X", "c", 2L)).isInstanceOf(IllegalArgumentException.class);
        }

        @Test void partidasValidanLineaCuentaEImporte() {
            PartidaAsiento debe = new PartidaAsiento(1L, (short) 1, 100L, n("150.00"), BigDecimal.ZERO, "Cargo");
            assertThat(debe.importe().debe()).isEqualByComparingTo("150");
            assertThat(BalanceAsiento.calcular(List.of(debe.importe(), new ImporteContable.Partida(BigDecimal.ZERO, n("150.00")))).equilibrado()).isTrue();
            assertThatThrownBy(() -> new PartidaAsiento(1L, (short) 0, 100L, n("1"), BigDecimal.ZERO, null)).isInstanceOf(IllegalArgumentException.class);
            assertThatThrownBy(() -> new PartidaAsiento(1L, (short) 1, 100L, n("1"), n("1"), null)).isInstanceOf(IllegalArgumentException.class);
            assertThatThrownBy(() -> new PartidaAsiento(1L, (short) 1, 100L, n("1"), BigDecimal.ZERO, "x".repeat(201))).isInstanceOf(IllegalArgumentException.class);
        }

        @Test void cuentasYPeriodos() {
            CuentaContable cuenta = conId(new CuentaContable("1101", "Caja", TipoCuenta.ACTIVO, NaturalezaCuenta.DEUDORA, (short) 2, 1L, true), 5L);
            cuenta.actualizar("1101", "Caja general", TipoCuenta.ACTIVO, NaturalezaCuenta.DEUDORA, (short) 2, 1L, true);
            assertThat(cuenta.getNombre()).isEqualTo("Caja general");
            assertThatThrownBy(() -> cuenta.actualizar("1101", "X", TipoCuenta.ACTIVO, NaturalezaCuenta.DEUDORA, (short) 2, 5L, true))
                .hasMessageContaining("padre");
            assertThatThrownBy(() -> new CuentaContable("1", "X", TipoCuenta.ACTIVO, NaturalezaCuenta.DEUDORA, (short) 0, null, true))
                .isInstanceOf(IllegalArgumentException.class);
            cuenta.cambiarEstado(false);
            assertThat(cuenta.isActiva()).isFalse();

            PeriodoContable periodo = new PeriodoContable(HOY.withDayOfMonth(1), HOY.withDayOfMonth(30));
            assertThat(periodo.contiene(HOY)).isTrue();
            assertThat(periodo.contiene(HOY.plusMonths(1))).isFalse();
            periodo.cerrar(2L, T);
            assertThat(periodo.getEstado()).isEqualTo(EstadoPeriodoContable.CERRADO);
            assertThatThrownBy(() -> periodo.cerrar(2L, T)).isInstanceOf(IllegalStateException.class);
            assertThatThrownBy(() -> new PeriodoContable(HOY, HOY.minusDays(1))).isInstanceOf(IllegalArgumentException.class);
        }
    }

    @Nested
    class Compras {
        @Test void recepcionAceptaSoloLineasDeSuOrdenYSeConfirmaUnaVez() {
            Usuario creador = conId(new Usuario(), 1L);
            OrdenCompra orden = conId(new OrdenCompra("OC-1", conId(new Proveedor(), 2L), conId(new Departamento(), 3L), creador, T, null), 10L);
            DetalleOrdenCompra linea = conId(new DetalleOrdenCompra(conId(new Producto(), 50L), n("20"), n("10.00"), BigDecimal.ZERO, n("16")), 11L);
            orden.agregarDetalle(linea);

            RecepcionCompra recepcion = new RecepcionCompra("RC-1", orden, conId(new Almacen(), 4L), creador, "clave", T, "remisión 9");
            assertThatThrownBy(() -> recepcion.confirmar(T)).as("sin líneas").isInstanceOf(IllegalStateException.class);
            assertThatThrownBy(() -> new DetalleRecepcion(linea, n("5"), n("4"), n("2"), n("10"), null)).isInstanceOf(IllegalArgumentException.class);
            DetalleRecepcion detalle = new DetalleRecepcion(linea, n("20"), n("18"), n("2"), n("10.00"), "dañadas");
            recepcion.agregarDetalle(detalle);
            assertThatThrownBy(() -> recepcion.agregarDetalle(new DetalleRecepcion(linea, n("1"), n("1"), BigDecimal.ZERO, n("10"), null)))
                .as("línea duplicada").isInstanceOf(IllegalArgumentException.class);
            recepcion.confirmar(T);
            assertThat(recepcion.getEstado()).isEqualTo(EstadoRecepcionCompra.CONFIRMADA);
            assertThat(recepcion.getConfirmadaEn()).isEqualTo(T);
            assertThat(detalle.getCantidadAceptada()).isEqualByComparingTo("18");
            assertThatThrownBy(() -> recepcion.confirmar(T)).isInstanceOf(IllegalStateException.class);
        }
    }
}
