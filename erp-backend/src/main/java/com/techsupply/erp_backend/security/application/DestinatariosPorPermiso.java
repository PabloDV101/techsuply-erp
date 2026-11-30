package com.techsupply.erp_backend.security.application;

import java.util.LinkedHashSet;
import java.util.Objects;
import java.util.Set;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/**
 * Resuelve qué usuarios pueden actuar sobre una tarea a partir de un permiso. Lo usan los módulos que
 * notifican trabajo pendiente sin conocer el modelo de roles (solo usuarios y roles activos).
 */
@Service
public class DestinatariosPorPermiso {
    private final JdbcTemplate db;

    public DestinatariosPorPermiso(JdbcTemplate db) { this.db = db; }

    /** Usuarios activos con el permiso por algún rol activo, excluyendo opcionalmente a uno (p. ej. el solicitante). */
    public Set<Long> usuariosActivosCon(String permiso, Long excluirUsuarioId) {
        Objects.requireNonNull(permiso, "permiso");
        var ids = db.queryForList("""
            select distinct u.id from usuarios u
            join usuarios_roles ur on ur.usuario_id = u.id
            join roles r on r.id = ur.rol_id and r.activo
            join roles_permisos rp on rp.rol_id = r.id
            join permisos p on p.id = rp.permiso_id
            where u.activo and p.codigo = ? order by u.id
            """, Long.class, permiso);
        var result = new LinkedHashSet<>(ids);
        if (excluirUsuarioId != null) result.remove(excluirUsuarioId);
        return Set.copyOf(result);
    }
}
