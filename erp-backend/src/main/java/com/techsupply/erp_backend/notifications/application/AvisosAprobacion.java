package com.techsupply.erp_backend.notifications.application;

import com.techsupply.erp_backend.security.application.AuthenticatedActor;
import com.techsupply.erp_backend.security.application.AuthenticatedUserProvider;
import com.techsupply.erp_backend.security.application.DestinatariosPorPermiso;
import org.springframework.stereotype.Service;

/**
 * Caso de uso reutilizable de RF-SYS-02 "aprobación pendiente": avisa en la bandeja interna a quienes
 * tienen el permiso de aprobación, excepto a quien originó la solicitud (no puede aprobarla él mismo).
 * Se invoca dentro de la transacción de negocio; la escritura ocurre solo tras el commit.
 */
@Service
public class AvisosAprobacion {
    private final NotificationPublisher publisher;
    private final DestinatariosPorPermiso destinatarios;
    private final AuthenticatedUserProvider users;

    public AvisosAprobacion(NotificationPublisher publisher, DestinatariosPorPermiso destinatarios,
            AuthenticatedUserProvider users) {
        this.publisher = publisher; this.destinatarios = destinatarios; this.users = users;
    }

    public void aprobacionPendiente(String modulo, String recurso, Long recursoId, String permisoAprobacion) {
        Long solicitante = users.currentUser().map(AuthenticatedActor::usuarioId).orElse(null);
        var ids = destinatarios.usuariosActivosCon(permisoAprobacion, solicitante);
        if (ids.isEmpty()) return; // Nadie puede aprobar todavía: no hay a quién avisar.
        publisher.publishAfterCommit(new NotificationRequest(NotificationType.APROBACION_PENDIENTE, modulo, recurso,
            recursoId, recurso + "-" + recursoId + "-PENDIENTE", ids));
    }
}
