package com.techsupply.erp_backend.notifications;

import com.techsupply.erp_backend.security.PostgresIntegrationSupport;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.ObjectMapper;
import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/** RF-SYS-02: el componente de notificaciones se reutiliza en compras e inventario para avisar aprobaciones pendientes. */
@SpringBootTest @AutoConfigureMockMvc
class AvisosAprobacionIT extends PostgresIntegrationSupport {
    @Autowired MockMvc http; @Autowired JdbcTemplate db; @Autowired ObjectMapper json; @Autowired PasswordEncoder passwords;
    record Cuenta(long id, String token) {}

    private Cuenta cuenta(String... permissions) throws Exception {
        String key = UUID.randomUUID().toString(), password = UUID.randomUUID().toString();
        long role = db.queryForObject("insert into roles(codigo,nombre) values (?,?) returning id", Long.class, "N_" + key.substring(0, 20).toUpperCase(Locale.ROOT), "Test");
        for (String p : permissions) db.update("insert into roles_permisos(rol_id,permiso_id) select ?,id from permisos where codigo=?", role, p);
        long user = db.queryForObject("insert into usuarios(username,correo,password_hash) values (?,?,?) returning id", Long.class, key, key + "@example.test", passwords.encode(password));
        db.update("insert into usuarios_roles(usuario_id,rol_id) values (?,?)", user, role);
        String body = http.perform(post("/api/v1/auth/login").contentType("application/json")
                .content(json.writeValueAsString(Map.of("identificador", key, "password", password))))
            .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        return new Cuenta(user, json.readTree(body).get("accessToken").asText());
    }

    private int avisos(long usuario, String entidad, long id) {
        return db.queryForObject("select count(*) from notificaciones where usuario_id=? and tipo_evento='APROBACION_PENDIENTE' and entidad=? and entidad_id=?",
            Integer.class, usuario, entidad, id);
    }

    @Test void ordenEnviadaAAprobacionAvisaAAprobadoresYNoAlSolicitante() throws Exception {
        String key = "N" + UUID.randomUUID().toString().substring(0, 12).toUpperCase(Locale.ROOT);
        long category = db.queryForObject("insert into categorias_producto(codigo,nombre) values (?,?) returning id", Long.class, key, "Test");
        long product = db.queryForObject("insert into productos(sku,nombre,categoria_id) values (?,?,?) returning id", Long.class, key, "Test", category);
        long supplier = db.queryForObject("insert into proveedores(codigo,nombre_razon_social) values (?,?) returning id", Long.class, key, "Test");
        long department = db.queryForObject("insert into departamentos(codigo,nombre) values (?,?) returning id", Long.class, key, "Test");
        Cuenta creator = cuenta("COMPRAS_ORDENES_ADMIN", "COMPRAS_ORDENES_APROBAR");
        Cuenta approver = cuenta("COMPRAS_ORDENES_APROBAR");
        Cuenta reader = cuenta("COMPRAS_ORDENES_LEER");
        String body = http.perform(post("/api/v1/purchase-orders").header("Authorization", "Bearer " + creator.token()).contentType("application/json")
                .content(json.writeValueAsString(Map.of("proveedorId", supplier, "departamentoId", department,
                    "detalles", List.of(Map.of("productoId", product, "cantidad", 2, "precioUnitario", 5, "descuentoPct", 0, "tasaImpuesto", 16))))))
            .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        long order = json.readTree(body).get("id").asLong();
        assertThat(avisos(approver.id(), "ORDEN_COMPRA", order)).isZero();

        http.perform(post("/api/v1/purchase-orders/{id}/submit", order).header("Authorization", "Bearer " + creator.token())).andExpect(status().isOk());

        assertThat(avisos(approver.id(), "ORDEN_COMPRA", order)).isEqualTo(1);
        assertThat(avisos(creator.id(), "ORDEN_COMPRA", order)).as("el solicitante no puede aprobar su orden").isZero();
        assertThat(avisos(reader.id(), "ORDEN_COMPRA", order)).as("sin permiso de aprobación").isZero();
        // Un reintento rechazado no duplica ni revierte el aviso ya emitido.
        http.perform(post("/api/v1/purchase-orders/{id}/submit", order).header("Authorization", "Bearer " + creator.token())).andExpect(status().isConflict());
        assertThat(avisos(approver.id(), "ORDEN_COMPRA", order)).isEqualTo(1);
    }

    @Test void ajusteRegistradoAvisaAQuienPuedeAprobarlo() throws Exception {
        String key = "N" + UUID.randomUUID().toString().substring(0, 12).toUpperCase(Locale.ROOT);
        long category = db.queryForObject("insert into categorias_producto(codigo,nombre) values (?,?) returning id", Long.class, key, "Test");
        long product = db.queryForObject("insert into productos(sku,nombre,categoria_id) values (?,?,?) returning id", Long.class, key, "Test", category);
        long warehouse = db.queryForObject("insert into almacenes(codigo,nombre) values (?,?) returning id", Long.class, key, "Test");
        Cuenta clerk = cuenta("INVENTARIO_AJUSTES_REGISTRAR");
        Cuenta supervisor = cuenta("INVENTARIO_AJUSTES_APROBAR");
        String body = http.perform(post("/api/v1/inventory/adjustments").header("Authorization", "Bearer " + clerk.token()).contentType("application/json")
                .content(json.writeValueAsString(Map.of("almacenId", warehouse, "motivo", "Sobrante en conteo", "claveIdempotencia", key,
                    "detalles", List.of(Map.of("productoId", product, "tipo", "POSITIVO", "cantidad", 3, "costoUnitario", 10))))))
            .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        long adjustment = json.readTree(body).get("id").asLong();
        assertThat(avisos(supervisor.id(), "AJUSTE_INVENTARIO", adjustment)).isEqualTo(1);
        assertThat(avisos(clerk.id(), "AJUSTE_INVENTARIO", adjustment)).isZero();
    }
}
