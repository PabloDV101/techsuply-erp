package com.techsupply.erp_backend.security;

import com.techsupply.erp_backend.audit.application.AuditAction;
import com.techsupply.erp_backend.audit.application.AuditField;
import com.techsupply.erp_backend.audit.application.AuditState;
import com.techsupply.erp_backend.audit.application.AuditTrail;
import com.techsupply.erp_backend.security.api.AuthErrorWriter;
import com.techsupply.erp_backend.security.application.AuthenticatedActor;
import com.techsupply.erp_backend.security.application.AuthenticatedUserProvider;
import com.techsupply.erp_backend.security.application.UserManagementService;
import com.techsupply.erp_backend.security.application.dto.*;
import com.techsupply.erp_backend.security.config.AdminBootstrapRunner;
import com.techsupply.erp_backend.security.domain.model.*;
import com.techsupply.erp_backend.security.infrastructure.persistence.*;
import com.techsupply.erp_backend.security.infrastructure.security.*;
import jakarta.servlet.FilterChain;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.*;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DataAccessResourceFailureException;
import org.springframework.http.HttpStatus;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;
import tools.jackson.databind.json.JsonMapper;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

/** Reglas de seguridad sin base de datos: delegación de permisos, último administrador y token Bearer. */
class SeguridadUnitTest {
    private static final Instant AHORA = Instant.parse("2026-11-28T18:00:00Z");
    private static final Clock CLOCK = Clock.fixed(AHORA, ZoneOffset.UTC);

    private static <T> T conId(T entity, long id) { ReflectionTestUtils.setField(entity, "id", id); return entity; }

    private static Permiso permiso(long id, String codigo) {
        Permiso p = conId(new Permiso(), id); p.setCodigo(codigo); p.setModulo("M"); p.setAccion(codigo); return p;
    }

    private static Rol rol(long id, String codigo, boolean activo, Permiso... permisos) {
        Rol r = conId(new Rol(), id); r.setCodigo(codigo); r.setNombre(codigo); r.setActivo(activo); r.setPermisos(Set.of(permisos)); return r;
    }

    private static void status(Runnable action, HttpStatus expected) {
        assertThatThrownBy(action::run).isInstanceOfSatisfying(ResponseStatusException.class,
            ex -> assertThat(ex.getStatusCode()).isEqualTo(expected));
    }

    @AfterEach void limpiar() { SecurityContextHolder.clearContext(); }

    @Nested
    class GestionUsuarios {
        private final UsuarioRepository usuarios = mock(UsuarioRepository.class);
        private final RolRepository roles = mock(RolRepository.class);
        private final PermisoRepository permisos = mock(PermisoRepository.class);
        private final TokenSesionRepository tokens = mock(TokenSesionRepository.class);
        private final PasswordEncoder encoder = mock(PasswordEncoder.class);
        private final AuthenticatedUserProvider actor = mock(AuthenticatedUserProvider.class);
        private final AuditTrail audit = mock(AuditTrail.class);
        private final UserManagementService service =
            new UserManagementService(usuarios, roles, permisos, tokens, encoder, actor, audit, CLOCK);

        private final Permiso usuariosAdmin = permiso(1, "SEGURIDAD_USUARIOS_ADMIN");
        private final Permiso rolesAdmin = permiso(2, "SEGURIDAD_ROLES_ADMIN");
        private final Permiso permisosAdmin = permiso(3, "SEGURIDAD_PERMISOS_ADMIN");
        private final Permiso ventas = permiso(4, "VENTAS_PEDIDOS_LEER");
        private final Rol administrador = rol(10, "ADMINISTRADOR", true, usuariosAdmin, rolesAdmin, permisosAdmin);
        private final Rol vendedor = rol(11, "VENDEDOR", true, ventas);

        GestionUsuarios() {
            when(encoder.encode(any())).thenReturn("hash");
            when(usuarios.saveAndFlush(any())).thenAnswer(inv -> { Usuario u = inv.getArgument(0); if (u.getId() == null) conId(u, 50L); return u; });
            when(usuarios.save(any())).thenAnswer(inv -> inv.getArgument(0));
            when(roles.saveAndFlush(any())).thenAnswer(inv -> conId(inv.getArgument(0), 60L));
            when(roles.save(any())).thenAnswer(inv -> inv.getArgument(0));
            when(permisos.saveAndFlush(any())).thenAnswer(inv -> conId(inv.getArgument(0), 70L));
        }

        private void actorCon(String... autoridades) {
            when(actor.currentUser()).thenReturn(Optional.of(new AuthenticatedActor(1L, "admin", Set.of(autoridades))));
        }

        private Usuario usuario(long id, boolean activo, Rol... asignados) {
            Usuario u = conId(new Usuario(), id); u.setUsername("u" + id); u.setCorreo("u" + id + "@example.test");
            u.setActivo(activo); u.setRoles(Set.of(asignados)); return u;
        }

        @Test void creaUsuarioNormalizadoConRolesDelegablesYRegistraAsignador() {
            actorCon("SEGURIDAD_ROLES_ADMIN", "VENTAS_PEDIDOS_LEER");
            when(roles.findByCodigoInAndActivoTrue(Set.of("VENDEDOR"))).thenReturn(List.of(vendedor));

            var creado = service.crearUsuario(new CrearUsuarioRequest(" Ana ", " ANA@Example.test ", "clave-segura-12", Set.of(" vendedor "), null, null));

            assertThat(creado.username()).isEqualTo("ana");
            assertThat(creado.correo()).isEqualTo("ana@example.test");
            assertThat(creado.roles()).containsExactly("VENDEDOR");
            verify(usuarios).bloquearAdministracion();
            verify(usuarios).registrarAsignadorDeRoles(50L, 1L, AHORA);
            verify(audit).change(AuditAction.USER_CREATED, 50L);
        }

        @Test void rechazaDuplicadosVinculoDobleRolesInexistentesYDelegacionIndebida() {
            actorCon("SEGURIDAD_ROLES_ADMIN");
            when(usuarios.existsByUsernameIgnoreCaseOrCorreoIgnoreCase("dup", "dup")).thenReturn(true);
            status(() -> service.crearUsuario(new CrearUsuarioRequest("dup", "x@example.test", "clave-segura-12", Set.of("VENDEDOR"), null, null)), HttpStatus.CONFLICT);
            status(() -> service.crearUsuario(new CrearUsuarioRequest("b", "b@example.test", "clave-segura-12", Set.of("VENDEDOR"), 1L, 2L)), HttpStatus.BAD_REQUEST);
            when(roles.findByCodigoInAndActivoTrue(any())).thenReturn(List.of());
            status(() -> service.crearUsuario(new CrearUsuarioRequest("c", "c@example.test", "clave-segura-12", Set.of("NO_EXISTE"), null, null)), HttpStatus.BAD_REQUEST);
            when(roles.findByCodigoInAndActivoTrue(Set.of("VENDEDOR"))).thenReturn(List.of(vendedor));
            status(() -> service.crearUsuario(new CrearUsuarioRequest("d", "d@example.test", "clave-segura-12", Set.of("VENDEDOR"), null, null)), HttpStatus.FORBIDDEN);
            actorCon("VENTAS_PEDIDOS_LEER");
            status(() -> service.crearUsuario(new CrearUsuarioRequest("e", "e@example.test", "clave-segura-12", Set.of("VENDEDOR"), null, null)), HttpStatus.FORBIDDEN);
            verify(usuarios, never()).saveAndFlush(any());
        }

        @Test void noDesactivaNiQuitaRolAlUltimoAdministrador() {
            actorCon("SEGURIDAD_ROLES_ADMIN", "VENTAS_PEDIDOS_LEER");
            Usuario admin = usuario(5, true, administrador);
            when(usuarios.buscarParaActualizacion(5L)).thenReturn(Optional.of(admin));
            when(usuarios.contarAdministradoresActivos()).thenReturn(1L);
            status(() -> service.cambiarEstado(5L, false), HttpStatus.CONFLICT);
            when(roles.findByCodigoInAndActivoTrue(Set.of("VENDEDOR"))).thenReturn(List.of(vendedor));
            status(() -> service.reemplazarRoles(5L, new ReemplazarRolesRequest(Set.of("VENDEDOR"))), HttpStatus.CONFLICT);
            when(usuarios.buscarParaActualizacion(6L)).thenReturn(Optional.empty());
            status(() -> service.cambiarEstado(6L, false), HttpStatus.NOT_FOUND);
        }

        @Test void desactivarRevocaSesionesYAudita() {
            Usuario u = usuario(7, true, vendedor);
            when(usuarios.buscarParaActualizacion(7L)).thenReturn(Optional.of(u));
            assertThat(service.cambiarEstado(7L, false).activo()).isFalse();
            verify(tokens).revocarSesionesActivasDeUsuario(7L, AHORA);
            verify(audit).change(AuditAction.USER_STATUS_CHANGED, 7L, Set.of(AuditField.ACTIVO), AuditState.ACTIVO, AuditState.INACTIVO);
            reset(audit, tokens);
            service.cambiarEstado(7L, false);
            verifyNoInteractions(audit);
        }

        @Test void reemplazarRolesRevocaSesionesYAuditaSoloSiCambian() {
            actorCon("SEGURIDAD_ROLES_ADMIN", "VENTAS_PEDIDOS_LEER");
            Usuario u = usuario(8, true);
            when(usuarios.buscarParaActualizacion(8L)).thenReturn(Optional.of(u));
            when(roles.findByCodigoInAndActivoTrue(Set.of("VENDEDOR"))).thenReturn(List.of(vendedor));
            service.reemplazarRoles(8L, new ReemplazarRolesRequest(Set.of("VENDEDOR")));
            verify(tokens).revocarSesionesActivasDeUsuario(8L, AHORA);
            verify(audit).change(AuditAction.USER_ROLES_REPLACED, 8L, Set.of(AuditField.ROLES), null, null);
            reset(audit);
            service.reemplazarRoles(8L, new ReemplazarRolesRequest(Set.of("VENDEDOR")));
            verifyNoInteractions(audit);
        }

        @Test void creaRolesYPermisosSoloConPermisosPropiosYProtegeAlAdministrador() {
            actorCon("VENTAS_PEDIDOS_LEER");
            when(permisos.findByCodigoIn(Set.of("VENTAS_PEDIDOS_LEER"))).thenReturn(List.of(ventas));
            var creado = service.crearRol(new CrearRolRequest(" cajero ", " Cajero ", " Caja ", Set.of("ventas_pedidos_leer")));
            assertThat(creado.codigo()).isEqualTo("CAJERO");
            assertThat(creado.permisos()).containsExactly("VENTAS_PEDIDOS_LEER");
            verify(audit).change(AuditAction.ROLE_CREATED, 60L);

            when(roles.existsByCodigoIgnoreCase("CAJERO")).thenReturn(true);
            status(() -> service.crearRol(new CrearRolRequest("cajero", "X", null, Set.of("VENTAS_PEDIDOS_LEER"))), HttpStatus.CONFLICT);
            when(permisos.findByCodigoIn(Set.of("SEGURIDAD_ROLES_ADMIN"))).thenReturn(List.of(rolesAdmin));
            status(() -> service.crearRol(new CrearRolRequest("OTRO", "X", null, Set.of("SEGURIDAD_ROLES_ADMIN"))), HttpStatus.FORBIDDEN);
            when(permisos.findByCodigoIn(Set.of("NO_EXISTE"))).thenReturn(List.of());
            status(() -> service.crearRol(new CrearRolRequest("OTRO", "X", null, Set.of("NO_EXISTE"))), HttpStatus.BAD_REQUEST);

            when(roles.buscarConPermisosPorId(10L)).thenReturn(Optional.of(administrador));
            status(() -> service.reemplazarPermisosDeRol(10L, new ReemplazarPermisosRolRequest(Set.of("VENTAS_PEDIDOS_LEER"))), HttpStatus.BAD_REQUEST);
            when(roles.buscarConPermisosPorId(11L)).thenReturn(Optional.of(vendedor));
            assertThat(service.reemplazarPermisosDeRol(11L, new ReemplazarPermisosRolRequest(Set.of("VENTAS_PEDIDOS_LEER"))).permisos())
                .containsExactly("VENTAS_PEDIDOS_LEER");
            when(roles.buscarConPermisosPorId(99L)).thenReturn(Optional.empty());
            status(() -> service.reemplazarPermisosDeRol(99L, new ReemplazarPermisosRolRequest(Set.of())), HttpStatus.NOT_FOUND);
        }

        @Test void creaPermisosNormalizadosYRechazaDuplicados() {
            var creado = service.crearPermiso(new CrearPermisoRequest(" reportes_x_leer ", " reportes ", " x_leer ", " Leer X "));
            assertThat(creado.codigo()).isEqualTo("REPORTES_X_LEER");
            assertThat(creado.modulo()).isEqualTo("REPORTES");
            assertThat(creado.descripcion()).isEqualTo("Leer X");
            verify(audit).change(AuditAction.PERMISSION_CREATED, 70L);
            when(permisos.existsByModuloIgnoreCaseAndAccionIgnoreCase("REPORTES", "X_LEER")).thenReturn(true);
            status(() -> service.crearPermiso(new CrearPermisoRequest("OTRO", "reportes", "x_leer", null)), HttpStatus.CONFLICT);
        }

        @Test void listadosMapeanEntidadesARespuestas() {
            when(usuarios.listarConRolesYPermisos()).thenReturn(List.of(usuario(1, true, vendedor)));
            when(roles.findAllByActivoTrueOrderByCodigoAsc()).thenReturn(List.of(vendedor));
            when(roles.buscarConPermisosPorId(11L)).thenReturn(Optional.of(vendedor));
            when(permisos.findAllByOrderByModuloAscAccionAsc()).thenReturn(List.of(ventas));
            assertThat(service.listarUsuarios()).singleElement().satisfies(u -> assertThat(u.permisos()).containsExactly("VENTAS_PEDIDOS_LEER"));
            assertThat(service.listarRoles()).singleElement().satisfies(r -> assertThat(r.codigo()).isEqualTo("VENDEDOR"));
            assertThat(service.listarPermisos()).singleElement().satisfies(p -> assertThat(p.codigo()).isEqualTo("VENTAS_PEDIDOS_LEER"));
        }
    }

    @Nested
    class FiltroBearer {
        private final TokenSesionRepository tokens = mock(TokenSesionRepository.class);
        private final OpaqueTokenService tokenService = new OpaqueTokenService();
        private final AuthErrorWriter errors = new AuthErrorWriter(JsonMapper.builder().build());
        private final OpaqueBearerAuthenticationFilter filter = new OpaqueBearerAuthenticationFilter(tokens, tokenService, CLOCK, errors);
        private final FilterChain chain = mock(FilterChain.class);
        private final String token = tokenService.generarToken();

        private MockHttpServletRequest request(String header) {
            var r = new MockHttpServletRequest("GET", "/api/v1/sales/orders");
            if (header != null) r.addHeader("Authorization", header);
            return r;
        }

        private Usuario usuario(boolean activo, Instant bloqueadoHasta) {
            Usuario u = conId(new Usuario(), 3L); u.setUsername("ana"); u.setActivo(activo); u.setBloqueadoHasta(bloqueadoHasta);
            u.setRoles(Set.of(rol(1, "VENDEDOR", true, permiso(1, "VENTAS_PEDIDOS_LEER")), rol(2, "INACTIVO", false, permiso(2, "X"))));
            return u;
        }

        private void sesion(Usuario u) {
            when(tokens.findByTokenHashAndRevocadoEnIsNullAndVenceEnAfter(tokenService.calcularHash(token), AHORA))
                .thenReturn(Optional.of(new TokenSesion(u, "h", AHORA, AHORA.plusSeconds(7200))));
        }

        @Test void tokenValidoAutenticaConRolesYPermisosDeRolesActivos() throws Exception {
            sesion(usuario(true, null));
            filter.doFilter(request("Bearer " + token), new MockHttpServletResponse(), chain);

            var auth = SecurityContextHolder.getContext().getAuthentication();
            assertThat(auth.getAuthorities()).extracting(GrantedAuthority::getAuthority)
                .containsExactlyInAnyOrder("ROLE_VENDEDOR", "VENTAS_PEDIDOS_LEER");
            assertThat(new SecurityContextAuthenticatedUserProvider().currentUser())
                .hasValueSatisfying(a -> assertThat(a.usuarioId()).isEqualTo(3L));
            assertThat(new SecurityAuditActorProvider(new SecurityContextAuthenticatedUserProvider()).currentUserId()).contains(3L);
            verify(chain).doFilter(any(), any());
        }

        @Test void cuentaInactivaBloqueadaTokenMalformadoOAusenteNoAutentican() throws Exception {
            sesion(usuario(false, null));
            filter.doFilter(request("Bearer " + token), new MockHttpServletResponse(), chain);
            assertThat(SecurityContextHolder.getContext().getAuthentication()).isNull();

            sesion(usuario(true, AHORA.plusSeconds(60)));
            filter.doFilter(request("Bearer " + token), new MockHttpServletResponse(), chain);
            assertThat(SecurityContextHolder.getContext().getAuthentication()).isNull();

            filter.doFilter(request("Bearer corto"), new MockHttpServletResponse(), chain);
            filter.doFilter(request(null), new MockHttpServletResponse(), chain);
            assertThat(SecurityContextHolder.getContext().getAuthentication()).isNull();
            assertThat(new SecurityContextAuthenticatedUserProvider().currentUser()).isEmpty();
            verify(chain, times(4)).doFilter(any(), any());
        }

        @Test void falloDeBaseDeDatosResponde503SinContinuarLaCadena() throws Exception {
            when(tokens.findByTokenHashAndRevocadoEnIsNullAndVenceEnAfter(any(), any()))
                .thenThrow(new DataAccessResourceFailureException("db"));
            var response = new MockHttpServletResponse();
            filter.doFilter(request("Bearer " + token), response, chain);
            assertThat(response.getStatus()).isEqualTo(503);
            assertThat(response.getContentAsString()).contains("\"code\":\"SERVICE_UNAVAILABLE\"");
            verifyNoInteractions(chain);
        }

        @Test void escritorDeErroresAgregaDesafioBearerEn401() throws Exception {
            var response = new MockHttpServletResponse();
            errors.write(response, HttpStatus.UNAUTHORIZED, "Autenticación requerida");
            assertThat(response.getHeader("WWW-Authenticate")).isEqualTo("Bearer");
            assertThat(response.getContentType()).startsWith("application/json");

            SecurityContextHolder.getContext().setAuthentication(new UsernamePasswordAuthenticationToken("anonimo", null, List.of()));
            assertThat(new SecurityContextAuthenticatedUserProvider().currentUser()).isEmpty();
        }
    }

    @Nested
    class ArranqueAdministrador {
        private final UsuarioRepository usuarios = mock(UsuarioRepository.class);
        private final RolRepository roles = mock(RolRepository.class);
        private final PasswordEncoder encoder = mock(PasswordEncoder.class);
        private final AuditTrail audit = mock(AuditTrail.class);

        private AdminBootstrapRunner runner(String password) {
            return new AdminBootstrapRunner(usuarios, roles, encoder, audit, " Admin ", " Admin@Example.test ", password);
        }

        @Test void creaAdministradorUnaSolaVez() {
            when(roles.findByCodigoAndActivoTrue("ADMINISTRADOR")).thenReturn(Optional.of(rol(1, "ADMINISTRADOR", true)));
            when(encoder.encode(any())).thenReturn("hash");
            when(usuarios.saveAndFlush(any())).thenAnswer(inv -> conId(inv.getArgument(0), 9L));
            runner("clave-muy-segura").run(null);
            verify(usuarios).saveAndFlush(argThat(u -> u.getUsername().equals("admin") && u.getCorreo().equals("admin@example.test")));
            verify(audit).systemBootstrap(9L);

            reset(usuarios, audit);
            when(usuarios.existsByUsernameIgnoreCaseOrCorreoIgnoreCase("Admin", "Admin")).thenReturn(true);
            runner("clave-muy-segura").run(null);
            verify(usuarios, never()).saveAndFlush(any());
        }

        @Test void validaContrasenaYRolAdministrador() {
            assertThatThrownBy(() -> runner("corta").run(null)).isInstanceOf(IllegalStateException.class);
            when(roles.findByCodigoAndActivoTrue("ADMINISTRADOR")).thenReturn(Optional.empty());
            assertThatThrownBy(() -> runner("clave-muy-segura").run(null)).hasMessageContaining("ADMINISTRADOR");
        }
    }
}
