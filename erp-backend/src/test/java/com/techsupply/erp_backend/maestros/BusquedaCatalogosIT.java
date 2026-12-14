package com.techsupply.erp_backend.maestros;

import com.techsupply.erp_backend.security.PostgresIntegrationSupport;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.ObjectMapper;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

/** El filtro "buscar" devuelve coincidencias parciales por código o nombre en los seis catálogos. */
@SpringBootTest
@AutoConfigureMockMvc
class BusquedaCatalogosIT extends PostgresIntegrationSupport {
    @Autowired MockMvc http;
    @Autowired JdbcTemplate db;
    @Autowired ObjectMapper json;
    @Autowired PasswordEncoder passwords;

    private String token(String... authorities) throws Exception {
        String key = UUID.randomUUID().toString();
        String password = UUID.randomUUID().toString();
        long role = db.queryForObject("insert into roles(codigo,nombre) values (?,?) returning id", Long.class,
            "T_" + key.substring(0, 20).toUpperCase(Locale.ROOT), "Test");
        for (String code : authorities) {
            db.update("insert into roles_permisos(rol_id,permiso_id) select ?,id from permisos where codigo=?", role, code);
        }
        long user = db.queryForObject("insert into usuarios(username,correo,password_hash) values (?,?,?) returning id",
            Long.class, key, key + "@example.test", passwords.encode(password));
        db.update("insert into usuarios_roles(usuario_id,rol_id) values (?,?)", user, role);
        String result = http.perform(post("/api/v1/auth/login").contentType("application/json")
            .content(json.writeValueAsString(Map.of("identificador", key, "password", password))))
            .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        return json.readTree(result).get("accessToken").asText();
    }

    private void crear(String ruta, String codigo, String nombre) {
        switch (ruta) {
            case "products" -> db.update("insert into productos(sku,nombre,unidad_medida,categoria_id,precio_lista,costo_referencia,tasa_impuesto,punto_reorden,cantidad_reorden) "
                + "select ?,?,'PIEZA',id,1,1,16,0,0 from categorias_producto order by id limit 1", codigo, nombre);
            case "suppliers" -> db.update("insert into proveedores(codigo,nombre_razon_social) values (?,?)", codigo, nombre);
            case "customers" -> db.update("insert into clientes(codigo,nombre_razon_social) values (?,?)", codigo, nombre);
            case "warehouses" -> db.update("insert into almacenes(codigo,nombre) values (?,?)", codigo, nombre);
            case "departments" -> db.update("insert into departamentos(codigo,nombre) values (?,?)", codigo, nombre);
            default -> db.update("insert into categorias_producto(codigo,nombre) values (?,?)", codigo, nombre);
        }
    }

    @Test void encuentraCoincidenciasParcialesPorCodigoONombre() throws Exception {
        for (String[] catalogo : new String[][] {{"categories", "CATEGORIAS", "codigo"}, {"products", "PRODUCTOS", "sku"},
                {"suppliers", "PROVEEDORES", "codigo"}, {"customers", "CLIENTES", "codigo"},
                {"warehouses", "ALMACENES", "codigo"}, {"departments", "DEPARTAMENTOS", "codigo"}}) {
            String ruta = "/api/v1/" + catalogo[0], campo = "content[0]." + catalogo[2];
            String auth = "Bearer " + token("MAESTROS_" + catalogo[1] + "_LEER");
            String marca = UUID.randomUUID().toString().substring(0, 8);
            String codigo = "BQ-" + marca.toUpperCase(Locale.ROOT) + "-01", otro = "ZZ-" + marca.toUpperCase(Locale.ROOT).substring(1) + "-02";
            crear(catalogo[0], codigo, "PERIFÉRICO Ñandú cien " + marca);
            crear(catalogo[0], otro, "Otro registro");
            // Cada prefijo que se teclea sigue encontrando el registro.
            for (int fin = 4; fin <= marca.length(); fin++)
                http.perform(get(ruta).header("Authorization", auth).param("buscar", "bq-" + marca.substring(0, fin)))
                    .andExpect(status().isOk()).andExpect(jsonPath("totalElements").value(1)).andExpect(jsonPath(campo).value(codigo));
            for (String texto : new String[] {"periferico ñandu cien " + marca, "Periférico ÑANDÚ cien " + marca, " " + marca + "-01 "})
                http.perform(get(ruta).header("Authorization", auth).param("buscar", texto))
                    .andExpect(status().isOk()).andExpect(jsonPath("totalElements").value(1)).andExpect(jsonPath(campo).value(codigo));
            // Los comodines de LIKE se tratan como texto y el filtro se combina con los demás.
            http.perform(get(ruta).header("Authorization", auth).param("buscar", "bq_" + marca))
                .andExpect(status().isOk()).andExpect(jsonPath("totalElements").value(0));
            http.perform(get(ruta).header("Authorization", auth).param("buscar", marca)
                .param(catalogo[0].equals("categories") ? "activa" : "activo", "false"))
                .andExpect(status().isOk()).andExpect(jsonPath("totalElements").value(0));
            for (String invalido : new String[] {"  ", "x".repeat(101)})
                http.perform(get(ruta).header("Authorization", auth).param("buscar", invalido)).andExpect(status().isBadRequest());
        }
    }
}
