DIAGRAMS = {
 '01-seguridad-auditoria': dict(
  title='Vista lógica — Seguridad, auditoría y notificaciones (módulos security, audit, notifications)',
  tables=['usuarios','roles','permisos','usuarios_roles','tokens_sesion','identificadores_usuario','eventos_auditoria','notificaciones'],
  compositions=[('usuarios','tokens_sesion','*'),('usuarios','identificadores_usuario','1..*')],
  assoc_class={'usuarios_roles':('usuario_id','rol_id')},
  extra='left to right direction',
  more_rels=['Rol "*" -- "*" Permiso : roles_permisos >','(Usuario, Rol) .. UsuarioRol'],
  tail='''note right of TokenSesion
  Solo se guarda el SHA-256 del token Bearer.
  Vigencia de 2 h; logout y desactivación lo revocan.
end note
note right of AuditEvent
  Solo inserción (trigger auditoria_solo_insercion).
end note
note right of IdentificadorUsuario
  Username y correo normalizados que
  garantizan unicidad entre ambos campos.
end note
''',
 ),
 '02-gestion-maestra': dict(
  title='Vista lógica — Gestión maestra (módulo maestros)',
  tables=['categorias_producto','productos','proveedores','clientes','almacenes','departamentos'],
  tail='''Cliente -[hidden]right- Almacen
Almacen -[hidden]right- Departamento
note top of CategoriaProducto
  Jerarquía sin ciclos: una categoría no
  puede ser su propio ancestro (servicio).
end note
note bottom of Departamento
  Ningún catálogo se elimina: se desactiva
  y conserva la integridad del historial.
end note
''',
 ),
 '03-compras': dict(
  title='Vista lógica — Compras (módulo compras)',
  tables=['ordenes_compra','detalles_orden_compra','recepciones_compra','detalles_recepcion','facturas_proveedor','detalles_factura_proveedor'],
  compositions=[('ordenes_compra','detalles_orden_compra','1..*'),('recepciones_compra','detalles_recepcion','1..*'),('facturas_proveedor','detalles_factura_proveedor','1..*')],
  utilities=['CalculoOrden'],
  tail='''note right of OrdenCompra
  aprobar(): aprobador ≠ creador y totales
  iguales a la suma de las líneas.
end note
note bottom of DetalleRecepcion
  aceptada + rechazada = recibida;
  aceptado acumulado ≤ cantidad ordenada.
end note
''',
 ),
 '04-inventario': dict(
  title='Vista lógica — Inventario (módulo inventario)',
  tables=['existencias','minimos_producto_almacen','movimientos_inventario','conteos_inventario','detalles_conteo','ajustes_inventario','detalles_ajuste_inventario'],
  compositions=[('conteos_inventario','detalles_conteo','*'),('ajustes_inventario','detalles_ajuste_inventario','1..*')],
  utilities=['CalculoConteo','ValoracionInventario'],
  tail='''MovimientoInventario ..> Existencia : actualiza
note top of Existencia
  disponible = física − reservada.
  Se bloquea (FOR UPDATE) al recibir,
  reservar, despachar o ajustar.
end note
note bottom of MovimientoInventario
  Exactamente un documento origen: detalleRecepcion,
  detalleDespacho o detalleAjuste (trigger).
end note
''',
 ),
 '05-ventas': dict(
  title='Vista lógica — Ventas (módulo ventas)',
  tables=['cotizaciones','detalles_cotizacion','pedidos_venta','detalles_pedido','despachos','detalles_despacho','facturas_venta','detalles_factura_venta'],
  compositions=[('cotizaciones','detalles_cotizacion','1..*'),('pedidos_venta','detalles_pedido','1..*'),('despachos','detalles_despacho','1..*'),('facturas_venta','detalles_factura_venta','1..*')],
  utilities=['CalculoCotizacion','ValoresVenta','VigenciaCotizacion'],
  tail='''note right of PedidoVenta
  Solo desde una cotización ACEPTADA y vigente;
  copia líneas y condiciones. confirmar() reserva
  existencias; cancelar() libera la reserva.
end note
''',
 ),
 '06-contabilidad-general': dict(
  title='Vista lógica — Contabilidad general (plan de cuentas, periodos y asientos)',
  tables=['cuentas_contables','periodos_contables','asientos_contables','partidas_asiento','historial_asientos_contables'],
  compositions=[('asientos_contables','partidas_asiento','2..*'),('asientos_contables','historial_asientos_contables','*','asiento_id')],
  utilities=['BalanceAsiento','ImporteContable','JerarquiaCuentas'],
  tail='''note left of AsientoContable
  contabilizar(): Σ debe = Σ haber y periodo ABIERTO.
  Contabilizado = inmutable; se corrige con
  contraasiento (contraasientoDe).
end note
''',
 ),
 '07-cuentas-por-cobrar': dict(
  title='Vista lógica — Facturación contable, cuentas por cobrar y cobros',
  tables=['integracion_factura_venta_contabilidad','cuentas_por_cobrar','cobros_clientes','aplicaciones_cobro','configuracion_cuentas_cobro','configuracion_cuentas_factura_venta'],
  compositions=[('cobros_clientes','aplicaciones_cobro','*')],
  tail='''note bottom of IntegracionFacturaVenta
  Bandeja de salida (outbox): la factura se encola al
  emitirse y se contabiliza con un reintento autorizado.
end note
note bottom of AplicacionCobro
  Σ aplicaciones ≤ monto del cobro y ≤ saldo de la
  cuenta por cobrar; mismo cliente.
end note
''',
 ),
 '08-cuentas-por-pagar': dict(
  title='Vista lógica — Cuentas por pagar y pagos a proveedores',
  tables=['cuentas_por_pagar','pagos_proveedor','aplicaciones_pago_proveedor','configuracion_cuenta_pago_proveedor','configuracion_cuentas_factura_proveedor'],
  compositions=[('pagos_proveedor','aplicaciones_pago_proveedor','*')],
  tail='''note bottom of CuentaPorPagar
  Se crea al validar la factura de proveedor
  (trigger factura_validada_requiere_cxp).
end note
''',
 ),
 '09-configuracion-clasificaciones': dict(
  title='Vista lógica — Integración contable de inventario y clasificaciones para reportes',
  tables=['configuracion_cuentas_inventario','clasificaciones_flujo_cuenta','clasificaciones_flujo_partida','clasificaciones_margen_cuenta'],
  enum_names={('clasificaciones_flujo_cuenta','clasificacion'):'ClasificacionFlujoCuenta_',('clasificaciones_flujo_partida','clasificacion'):'ClasificacionFlujoPartida_',('clasificaciones_margen_cuenta','clasificacion'):'ClasificacionMargen',('configuracion_cuentas_inventario','concepto'):'ConceptoInventario'},
  tail='''note bottom of ClasificacionFlujoCuenta
  Vigencias sin traslape (exclusión por rango);
  las clasificaciones no se editan, se anulan.
end note
''',
 ),
}
