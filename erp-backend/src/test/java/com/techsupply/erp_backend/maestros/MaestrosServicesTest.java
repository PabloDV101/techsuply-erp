package com.techsupply.erp_backend.maestros;

import com.techsupply.erp_backend.audit.application.AuditAction;
import com.techsupply.erp_backend.audit.application.AuditField;
import com.techsupply.erp_backend.audit.application.AuditState;
import com.techsupply.erp_backend.audit.application.AuditTrail;
import com.techsupply.erp_backend.maestros.application.*;
import com.techsupply.erp_backend.maestros.application.dto.*;
import com.techsupply.erp_backend.maestros.domain.model.*;
import com.techsupply.erp_backend.maestros.infrastructure.persistence.*;
import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

/** Reglas de los catálogos maestros con repositorios simulados (sin base de datos). */
class MaestrosServicesTest {
    private final AuditTrail audit = mock(AuditTrail.class);

    private static <T> T conId(T entity, long id) {
        ReflectionTestUtils.setField(entity, "id", id);
        return entity;
    }

    private static void status(Runnable action, HttpStatus expected) {
        assertThatThrownBy(action::run).isInstanceOfSatisfying(ResponseStatusException.class,
            ex -> assertThat(ex.getStatusCode()).isEqualTo(expected));
    }

    @AfterEach
    void limpiarSeguridad() { SecurityContextHolder.clearContext(); }

    @Nested
    class Productos {
        private final ProductoRepository products = mock(ProductoRepository.class);
        private final CategoriaProductoRepository categories = mock(CategoriaProductoRepository.class);
        private final ProveedorRepository suppliers = mock(ProveedorRepository.class);
        private final ProductoService service = new ProductoService(products, categories, suppliers, audit);
        private final CategoriaProducto categoria = conId(new CategoriaProducto(), 3L);
        private final Proveedor proveedor = conId(new Proveedor(), 4L);

        private ProductoWriteRequest request(String sku, String nombre, BigDecimal precio) {
            return new ProductoWriteRequest(sku, nombre, "  ", " PZA ", 3L, 4L, precio,
                new BigDecimal("80.00"), new BigDecimal("16.00"), new BigDecimal("5"), new BigDecimal("20"));
        }

        Productos() {
            when(categories.findById(3L)).thenReturn(Optional.of(categoria));
            when(suppliers.findById(4L)).thenReturn(Optional.of(proveedor));
            when(products.saveAndFlush(any())).thenAnswer(inv -> {
                Producto p = inv.getArgument(0);
                if (p.getId() == null) conId(p, 10L);
                return p;
            });
        }

        @Test void creaNormalizandoTextosYAudita() {
            var created = service.crear(request(" sku-01 ", " Cable HDMI ", new BigDecimal("100.00")));

            assertThat(created.id()).isEqualTo(10L);
            assertThat(created.sku()).isEqualTo("SKU-01");
            assertThat(created.nombre()).isEqualTo("Cable HDMI");
            assertThat(created.descripcion()).isNull();
            assertThat(created.unidadMedida()).isEqualTo("PZA");
            assertThat(created.categoriaId()).isEqualTo(3L);
            assertThat(created.proveedorPrincipalId()).isEqualTo(4L);
            assertThat(created.activo()).isTrue();
            verify(audit).change(AuditAction.PRODUCT_CREATED, 10L);
        }

        @Test void rechazaSkuDuplicadoYCategoriaOProveedorInexistentes() {
            when(products.existsBySku("DUP")).thenReturn(true);
            status(() -> service.crear(request("dup", "X", BigDecimal.TEN)), HttpStatus.CONFLICT);

            when(categories.findById(3L)).thenReturn(Optional.empty());
            status(() -> service.crear(request("NUEVO", "X", BigDecimal.TEN)), HttpStatus.NOT_FOUND);

            when(categories.findById(3L)).thenReturn(Optional.of(categoria));
            when(suppliers.findById(4L)).thenReturn(Optional.empty());
            status(() -> service.crear(request("NUEVO", "X", BigDecimal.TEN)), HttpStatus.NOT_FOUND);
            verify(products, never()).saveAndFlush(any());
        }

        @Test void actualizarAuditaSoloLosCamposModificados() {
            Producto existente = conId(new Producto(), 10L);
            existente.setCategoria(categoria);
            existente.setPrecioLista(BigDecimal.ONE); existente.setCostoReferencia(BigDecimal.ONE);
            existente.setTasaImpuesto(BigDecimal.ZERO); existente.setPuntoReorden(BigDecimal.ZERO); existente.setCantidadReorden(BigDecimal.ZERO);
            when(products.findById(10L)).thenReturn(Optional.of(existente));
            service.actualizar(10L, request("SKU-01", "Cable", new BigDecimal("100.00")));
            reset(audit);

            service.actualizar(10L, request("SKU-01", "Cable HDMI 2m", new BigDecimal("120.00")));
            verify(audit).change(eq(AuditAction.PRODUCT_UPDATED), eq(10L),
                eq(Set.of(AuditField.NOMBRE, AuditField.PRECIO_LISTA)), isNull(), isNull());

            reset(audit);
            service.actualizar(10L, request("SKU-01", "Cable HDMI 2m", new BigDecimal("120.00")));
            verifyNoInteractions(audit);
        }

        @Test void actualizarRechazaSkuDeOtroProductoYProductoInexistente() {
            when(products.findById(10L)).thenReturn(Optional.of(conId(new Producto(), 10L)));
            when(products.existsBySkuAndIdNot("OTRO", 10L)).thenReturn(true);
            status(() -> service.actualizar(10L, request("otro", "X", BigDecimal.TEN)), HttpStatus.CONFLICT);
            when(products.findById(99L)).thenReturn(Optional.empty());
            status(() -> service.obtener(99L), HttpStatus.NOT_FOUND);
        }

        @Test void cambiarEstadoAuditaSoloSiCambia() {
            Producto existente = conId(new Producto(), 10L);
            existente.setCategoria(categoria);
            existente.setActivo(true);
            when(products.findById(10L)).thenReturn(Optional.of(existente));

            service.cambiarEstado(10L, true);
            verifyNoInteractions(audit);
            assertThat(service.cambiarEstado(10L, false).activo()).isFalse();
            verify(audit).change(AuditAction.PRODUCT_STATUS_CHANGED, 10L, Set.of(AuditField.ACTIVO),
                AuditState.ACTIVO, AuditState.INACTIVO);
        }

        @Test void listarValidaFiltrosAntesDeConsultar() {
            status(() -> service.listar(0, 20, "id", "asc", "  ", null, null, null), HttpStatus.BAD_REQUEST);
            status(() -> service.listar(0, 20, "id", "asc", null, null, 0L, null), HttpStatus.BAD_REQUEST);
            status(() -> service.listar(0, 20, "id", "asc", null, null, null, "si"), HttpStatus.BAD_REQUEST);
            status(() -> service.listar(0, 20, "precio", "asc", null, null, null, null), HttpStatus.BAD_REQUEST);
            status(() -> service.listar(0, 20, "id", "asc", null, " ", null, null), HttpStatus.BAD_REQUEST);

            Producto p = conId(new Producto(), 1L);
            p.setSku("A"); p.setCategoria(categoria);
            p.setPrecioLista(BigDecimal.ONE); p.setCostoReferencia(BigDecimal.ONE); p.setTasaImpuesto(BigDecimal.ZERO);
            p.setPuntoReorden(BigDecimal.ZERO); p.setCantidadReorden(BigDecimal.ZERO);
            when(products.findAll(any(Specification.class), any(Pageable.class))).thenReturn(new PageImpl<>(List.of(p)));
            var page = service.listar(0, 20, "sku", "desc", "a", "a", 3L, "true");
            assertThat(page.content()).extracting(ProductoResponse::sku).containsExactly("A");
        }
    }

    @Nested
    class Proveedores {
        private final ProveedorRepository repository = mock(ProveedorRepository.class);
        private final ProveedorService service = new ProveedorService(repository, audit);

        Proveedores() {
            when(repository.saveAndFlush(any())).thenAnswer(inv -> {
                Proveedor p = inv.getArgument(0);
                if (p.getId() == null) conId(p, 7L);
                return p;
            });
        }

        private ProveedorWriteRequest request(String codigo, String fiscal, short plazo) {
            return new ProveedorWriteRequest(codigo, " Proveedor Norte ", fiscal, "Ana", "ana@example.test", "555", "Calle 1", plazo);
        }

        @Test void creaActualizaYCambiaEstado() {
            var created = service.crear(request(" pr-1 ", " RFC1 ", (short) 30));
            assertThat(created.codigo()).isEqualTo("PR-1");
            verify(audit).change(AuditAction.SUPPLIER_CREATED, 7L);

            Proveedor existente = conId(new Proveedor(), 7L);
            existente.setActivo(true);
            when(repository.findById(7L)).thenReturn(Optional.of(existente));
            assertThat(service.actualizar(7L, request("PR-1", "RFC1", (short) 45)).plazoCreditoDias()).isEqualTo((short) 45);
            assertThat(service.cambiarEstado(7L, false).activo()).isFalse();
            assertThat(service.obtener(7L).id()).isEqualTo(7L);
        }

        @Test void rechazaCodigoOIdentificadorFiscalDuplicados() {
            when(repository.existsByCodigo("PR-1")).thenReturn(true);
            status(() -> service.crear(request("PR-1", null, (short) 0)), HttpStatus.CONFLICT);
            when(repository.existsByIdentificadorFiscal("RFC9")).thenReturn(true);
            status(() -> service.crear(request("PR-2", "RFC9", (short) 0)), HttpStatus.CONFLICT);
            when(repository.findById(5L)).thenReturn(Optional.of(conId(new Proveedor(), 5L)));
            when(repository.existsByIdentificadorFiscalAndIdNot("RFC9", 5L)).thenReturn(true);
            status(() -> service.actualizar(5L, request("PR-5", "RFC9", (short) 0)), HttpStatus.CONFLICT);
            when(repository.findById(6L)).thenReturn(Optional.empty());
            status(() -> service.obtener(6L), HttpStatus.NOT_FOUND);
        }
    }

    @Nested
    class AlmacenesYDepartamentos {
        private final AlmacenRepository almacenes = mock(AlmacenRepository.class);
        private final DepartamentoRepository departamentos = mock(DepartamentoRepository.class);
        private final AlmacenService almacenService = new AlmacenService(almacenes, audit);
        private final DepartamentoService departamentoService = new DepartamentoService(departamentos, audit);

        AlmacenesYDepartamentos() {
            when(almacenes.saveAndFlush(any())).thenAnswer(inv -> conId(inv.getArgument(0), 2L));
            when(departamentos.saveAndFlush(any())).thenAnswer(inv -> conId(inv.getArgument(0), 3L));
        }

        @Test void almacenCompleto() {
            assertThat(almacenService.crear(new AlmacenWriteRequest(" alm-1 ", "Central", "CDMX", "Nave 1")).codigo()).isEqualTo("ALM-1");
            Almacen existente = conId(new Almacen(), 2L);
            existente.setActivo(true);
            when(almacenes.findById(2L)).thenReturn(Optional.of(existente));
            assertThat(almacenService.actualizar(2L, new AlmacenWriteRequest("ALM-1", "Central Norte", null, null)).nombre()).isEqualTo("Central Norte");
            assertThat(almacenService.cambiarEstado(2L, false).activo()).isFalse();
            when(almacenes.existsByCodigo("ALM-9")).thenReturn(true);
            status(() -> almacenService.crear(new AlmacenWriteRequest("alm-9", "X", null, null)), HttpStatus.CONFLICT);
            when(almacenes.existsByCodigoAndIdNot("ALM-9", 2L)).thenReturn(true);
            status(() -> almacenService.actualizar(2L, new AlmacenWriteRequest("alm-9", "X", null, null)), HttpStatus.CONFLICT);
        }

        @Test void departamentoCompleto() {
            assertThat(departamentoService.crear(new DepartamentoWriteRequest(" com ", "Compras")).codigo()).isEqualTo("COM");
            Departamento existente = conId(new Departamento(), 3L);
            existente.setActivo(true);
            when(departamentos.findById(3L)).thenReturn(Optional.of(existente));
            assertThat(departamentoService.actualizar(3L, new DepartamentoWriteRequest("COM", "Compras nacionales")).nombre())
                .isEqualTo("Compras nacionales");
            assertThat(departamentoService.cambiarEstado(3L, false).activo()).isFalse();
            assertThat(departamentoService.obtener(3L).id()).isEqualTo(3L);
            when(departamentos.existsByCodigo("COM")).thenReturn(true);
            status(() -> departamentoService.crear(new DepartamentoWriteRequest("com", "X")), HttpStatus.CONFLICT);
            when(departamentos.findById(8L)).thenReturn(Optional.empty());
            status(() -> departamentoService.obtener(8L), HttpStatus.NOT_FOUND);
        }
    }

    @Nested
    class Clientes {
        private final ClienteRepository repository = mock(ClienteRepository.class);
        private final ClienteService service = new ClienteService(repository, audit);

        Clientes() {
            when(repository.save(any())).thenAnswer(inv -> conId(inv.getArgument(0), 12L));
        }

        private ClienteWriteRequest request(String codigo, BigDecimal limite) {
            return new ClienteWriteRequest(codigo, "Cliente Uno", "RFC-C", "c@example.test", "555", "Calle", limite, (short) 15);
        }

        private void conPermisos(String... permisos) {
            SecurityContextHolder.getContext().setAuthentication(new UsernamePasswordAuthenticationToken("u", null,
                java.util.Arrays.stream(permisos).map(SimpleGrantedAuthority::new).toList()));
        }

        @Test void creaSinCreditoSinPermisoEspecial() {
            conPermisos("MAESTROS_CLIENTES_ADMIN");
            var created = service.crear(request(" cli-1 ", BigDecimal.ZERO));
            assertThat(created.codigo()).isEqualTo("CLI-1");
            assertThat(created.plazoCreditoDias()).isEqualTo((short) 15);
            verify(audit).change(AuditAction.CUSTOMER_CREATED, 12L);
        }

        @Test void asignarLimiteDeCreditoExigePermisoDeCredito() {
            conPermisos("MAESTROS_CLIENTES_ADMIN");
            assertThatThrownBy(() -> service.crear(request("CLI-2", new BigDecimal("5000.00"))))
                .isInstanceOf(AccessDeniedException.class);
            conPermisos("MAESTROS_CLIENTES_ADMIN", "MAESTROS_CLIENTES_CREDITO_ADMIN");
            assertThat(service.crear(request("CLI-2", new BigDecimal("5000.00"))).limiteCredito()).isEqualByComparingTo("5000");
        }

        @Test void actualizarDetectaDuplicadosYCambios() {
            conPermisos("MAESTROS_CLIENTES_ADMIN");
            Cliente existente = conId(new Cliente("CLI-1", "Cliente Uno"), 12L);
            when(repository.findById(12L)).thenReturn(Optional.of(existente));
            when(repository.bloquearPorId(12L)).thenReturn(Optional.of(existente));
            service.actualizar(12L, new ClienteWriteRequest("CLI-1", "Cliente Uno SA", null, null, null, null, BigDecimal.ZERO, (short) 30));
            verify(audit).change(eq(AuditAction.CUSTOMER_UPDATED), eq(12L), anySet(), isNull(), isNull());
            when(repository.existsByCodigoAndIdNot("CLI-9", 12L)).thenReturn(true);
            status(() -> service.actualizar(12L, request("cli-9", BigDecimal.ZERO)), HttpStatus.CONFLICT);
            status(() -> service.crear(request("   ", BigDecimal.ZERO)), HttpStatus.BAD_REQUEST);
            assertThat(service.cambiarEstado(12L, false).activo()).isFalse();
        }
    }

    @Nested
    class Categorias {
        private final CategoriaProductoRepository repository = mock(CategoriaProductoRepository.class);
        private final CategoriaProductoService service = new CategoriaProductoService(repository, audit);
        private final CategoriaProducto raiz = conId(new CategoriaProducto(), 1L);
        private final CategoriaProducto hija = conId(new CategoriaProducto(), 2L);

        Categorias() {
            raiz.setCodigo("RAIZ"); raiz.setNombre("Raíz"); raiz.setActiva(true);
            hija.setCodigo("HIJA"); hija.setNombre("Hija"); hija.setCategoriaPadre(raiz); hija.setActiva(true);
            when(repository.findById(1L)).thenReturn(Optional.of(raiz));
            when(repository.findById(2L)).thenReturn(Optional.of(hija));
            when(repository.saveAndFlush(any())).thenAnswer(inv -> {
                CategoriaProducto c = inv.getArgument(0);
                if (c.getId() == null) conId(c, 9L);
                return c;
            });
        }

        @Test void creaBajoUnPadreYBloqueaLaJerarquia() {
            var created = service.crear(new CrearCategoriaRequest(" cab ", " Cables ", " ", 1L));
            assertThat(created.codigo()).isEqualTo("CAB");
            verify(repository).bloquearJerarquia();
            verify(audit).change(AuditAction.CATEGORY_CREATED, 9L);
        }

        @Test void impideCiclosEnLaJerarquia() {
            status(() -> service.actualizar(1L, new ActualizarCategoriaRequest("RAIZ", "Raíz", null, 2L)), HttpStatus.CONFLICT);
            status(() -> service.actualizar(1L, new ActualizarCategoriaRequest("RAIZ", "Raíz", null, 1L)), HttpStatus.CONFLICT);
        }

        @Test void actualizaAuditandoCambiosYCambiaEstado() {
            service.actualizar(2L, new ActualizarCategoriaRequest("HIJA", "Hija renombrada", null, null));
            verify(audit).change(AuditAction.CATEGORY_UPDATED, 2L, Set.of(AuditField.NOMBRE, AuditField.CATEGORIA_PADRE), null, null);
            service.cambiarEstado(2L, false);
            verify(audit).change(AuditAction.CATEGORY_STATUS_CHANGED, 2L, Set.of(AuditField.ACTIVA), AuditState.ACTIVO, AuditState.INACTIVO);
            when(repository.existsByCodigo("RAIZ")).thenReturn(true);
            status(() -> service.crear(new CrearCategoriaRequest("raiz", "X", null, null)), HttpStatus.CONFLICT);
            when(repository.findById(5L)).thenReturn(Optional.empty());
            status(() -> service.obtener(5L), HttpStatus.NOT_FOUND);
        }
    }
}
