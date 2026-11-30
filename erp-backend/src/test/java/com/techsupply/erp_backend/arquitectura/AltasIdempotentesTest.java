package com.techsupply.erp_backend.arquitectura;

import com.techsupply.erp_backend.compras.api.RecepcionCompraController;
import com.techsupply.erp_backend.compras.application.RecepcionCompraService;
import com.techsupply.erp_backend.compras.application.dto.RecepcionCompraResponse;
import com.techsupply.erp_backend.inventario.api.AjusteInventarioController;
import com.techsupply.erp_backend.inventario.application.AjusteInventarioService;
import com.techsupply.erp_backend.inventario.application.dto.AjusteResponse;
import com.techsupply.erp_backend.ventas.api.*;
import com.techsupply.erp_backend.ventas.application.*;
import com.techsupply.erp_backend.ventas.application.dto.*;
import java.net.URI;
import java.util.function.Function;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

/**
 * Contrato HTTP de las altas con clave de idempotencia: 201 + Location cuando el documento es nuevo
 * y 200 con el mismo documento cuando la clave ya se había usado (reintento seguro).
 */
class AltasIdempotentesTest {
    private static <T> T respuestaConId(Class<T> tipo, Function<T, Long> id) {
        T r = mock(tipo);
        when(id.apply(r)).thenReturn(42L);
        return r;
    }

    private static void verificar(ResponseEntity<?> nuevo, ResponseEntity<?> repetido, Object cuerpo, String location) {
        assertThat(nuevo.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(nuevo.getHeaders().getLocation()).isEqualTo(URI.create(location));
        assertThat(nuevo.getBody()).isSameAs(cuerpo);
        assertThat(repetido.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(repetido.getHeaders().getLocation()).isNull();
        assertThat(repetido.getBody()).isSameAs(cuerpo);
    }

    @Test void pedidos() {
        var service = mock(PedidoService.class);
        var body = respuestaConId(PedidoResponse.class, PedidoResponse::id);
        var controller = new PedidoController(service);
        when(service.crear(any())).thenReturn(new PedidoService.Resultado(body, true), new PedidoService.Resultado(body, false));
        verificar(controller.crear(null), controller.crear(null), body, "/api/v1/sales/orders/42");
    }

    @Test void cotizaciones() {
        var service = mock(CotizacionService.class);
        var body = respuestaConId(CotizacionResponse.class, CotizacionResponse::id);
        var controller = new CotizacionController(service);
        when(service.crear(any())).thenReturn(new CotizacionService.Resultado(body, true), new CotizacionService.Resultado(body, false));
        verificar(controller.crear(null), controller.crear(null), body, "/api/v1/sales/quotes/42");
    }

    @Test void despachos() {
        var service = mock(DespachoService.class);
        var body = respuestaConId(DespachoResponse.class, DespachoResponse::id);
        var controller = new DespachoController(service);
        when(service.crear(any())).thenReturn(new DespachoService.Resultado(body, true), new DespachoService.Resultado(body, false));
        verificar(controller.crear(null), controller.crear(null), body, "/api/v1/sales/dispatches/42");
    }

    @Test void facturas() {
        var service = mock(FacturaService.class);
        var body = respuestaConId(FacturaResponse.class, FacturaResponse::id);
        var controller = new FacturaController(service);
        when(service.emitir(any())).thenReturn(new FacturaService.Resultado(body, true), new FacturaService.Resultado(body, false));
        verificar(controller.emitir(null), controller.emitir(null), body, "/api/v1/sales/invoices/42");
    }

    @Test void recepciones() {
        var service = mock(RecepcionCompraService.class);
        var body = respuestaConId(RecepcionCompraResponse.class, RecepcionCompraResponse::id);
        var controller = new RecepcionCompraController(service);
        when(service.crear(any())).thenReturn(new RecepcionCompraService.Resultado(body, true), new RecepcionCompraService.Resultado(body, false));
        verificar(controller.crear(null), controller.crear(null), body, "/api/v1/purchase-receipts/42");
    }

    @Test void ajustes() {
        var service = mock(AjusteInventarioService.class);
        var body = respuestaConId(AjusteResponse.class, AjusteResponse::id);
        var controller = new AjusteInventarioController(service);
        when(service.crear(any())).thenReturn(new AjusteInventarioService.Resultado(body, true), new AjusteInventarioService.Resultado(body, false));
        verificar(controller.crear(null), controller.crear(null), body, "/api/v1/inventory/adjustments/42");
    }
}
