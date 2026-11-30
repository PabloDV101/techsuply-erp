# Diagramas renderizados

Imágenes generadas desde [`docs/diagrams/`](../diagrams/README.md), organizadas según el modelo 4 + 1 vistas (46 diagramas). Cada diagrama está disponible en SVG (enlazado) y PNG con el mismo nombre.

## Vista de escenarios (+1) — casos de uso

- [Casos de uso generales del ERP](1-escenarios/00-general.svg) · [PNG](1-escenarios/00-general.png)
- [Seguridad, auditoría y notificaciones](1-escenarios/01-seguridad.svg) · [PNG](1-escenarios/01-seguridad.png)
- [Gestión maestra](1-escenarios/02-gestion-maestra.svg) · [PNG](1-escenarios/02-gestion-maestra.png)
- [Compras](1-escenarios/03-compras.svg) · [PNG](1-escenarios/03-compras.png)
- [Inventario](1-escenarios/04-inventario.svg) · [PNG](1-escenarios/04-inventario.png)
- [Ventas](1-escenarios/05-ventas.svg) · [PNG](1-escenarios/05-ventas.png)
- [Contabilidad general](1-escenarios/06-contabilidad.svg) · [PNG](1-escenarios/06-contabilidad.png)
- [Cuentas por cobrar, cuentas por pagar e integraciones contables](1-escenarios/07-tesoreria-cxc-cxp.svg) · [PNG](1-escenarios/07-tesoreria-cxc-cxp.png)
- [Reportería](1-escenarios/08-reporteria.svg) · [PNG](1-escenarios/08-reporteria.png)

## Vista lógica — paquetes, clases y estados

- [Módulos del dominio y sus dependencias](2-logica/00-modulos.svg) · [PNG](2-logica/00-modulos.png)
- [Seguridad, auditoría y notificaciones (módulos security, audit, notifications)](2-logica/01-seguridad-auditoria.svg) · [PNG](2-logica/01-seguridad-auditoria.png)
- [Gestión maestra (módulo maestros)](2-logica/02-gestion-maestra.svg) · [PNG](2-logica/02-gestion-maestra.png)
- [Compras (módulo compras)](2-logica/03-compras.svg) · [PNG](2-logica/03-compras.png)
- [Inventario (módulo inventario)](2-logica/04-inventario.svg) · [PNG](2-logica/04-inventario.png)
- [Ventas (módulo ventas)](2-logica/05-ventas.svg) · [PNG](2-logica/05-ventas.png)
- [Contabilidad general (plan de cuentas, periodos y asientos)](2-logica/06-contabilidad-general.svg) · [PNG](2-logica/06-contabilidad-general.png)
- [Facturación contable, cuentas por cobrar y cobros](2-logica/07-cuentas-por-cobrar.svg) · [PNG](2-logica/07-cuentas-por-cobrar.png)
- [Cuentas por pagar y pagos a proveedores](2-logica/08-cuentas-por-pagar.svg) · [PNG](2-logica/08-cuentas-por-pagar.png)
- [Integración contable de inventario y clasificaciones para reportes](2-logica/09-configuracion-clasificaciones.svg) · [PNG](2-logica/09-configuracion-clasificaciones.png)
- [Estados de documentos de compras e inventario](2-logica/10-estados-compras-inventario.svg) · [PNG](2-logica/10-estados-compras-inventario.png)
- [Estados de documentos de ventas](2-logica/11-estados-ventas.svg) · [PNG](2-logica/11-estados-ventas.png)
- [Estados de documentos contables y financieros](2-logica/12-estados-contabilidad.svg) · [PNG](2-logica/12-estados-contabilidad.png)

## Vista de procesos — actividades y secuencias

- [Integración de los procesos de negocio](3-procesos/00-integracion-procesos.svg) · [PNG](3-procesos/00-integracion-procesos.png)
- [Compra y recepción de mercancía](3-procesos/01-compras-recepcion.svg) · [PNG](3-procesos/01-compras-recepcion.png)
- [Venta, despacho y facturación](3-procesos/02-ventas-despacho.svg) · [PNG](3-procesos/02-ventas-despacho.png)
- [Conteo físico y ajuste de inventario](3-procesos/03-conteos-ajustes.svg) · [PNG](3-procesos/03-conteos-ajustes.png)
- [Ciclo contable del periodo](3-procesos/04-contabilidad.svg) · [PNG](3-procesos/04-contabilidad.png)
- [Gestión de accesos y sesión](3-procesos/05-seguridad-accesos.svg) · [PNG](3-procesos/05-seguridad-accesos.png)
- [Factura de proveedor, cuenta por pagar y pago](3-procesos/06-cuentas-por-pagar-pagos.svg) · [PNG](3-procesos/06-cuentas-por-pagar-pagos.png)
- [Autenticación y autorización de una solicitud](3-procesos/10-secuencia-autenticacion.svg) · [PNG](3-procesos/10-secuencia-autenticacion.png)
- [Confirmar recepción de compra (transacción única)](3-procesos/11-secuencia-confirmar-recepcion.svg) · [PNG](3-procesos/11-secuencia-confirmar-recepcion.png)
- [Confirmar pedido y reservar existencias (concurrencia)](3-procesos/12-secuencia-confirmar-pedido.svg) · [PNG](3-procesos/12-secuencia-confirmar-pedido.png)
- [Confirmar despacho (total o parcial)](3-procesos/13-secuencia-confirmar-despacho.svg) · [PNG](3-procesos/13-secuencia-confirmar-despacho.png)
- [Emitir factura y contabilizarla (bandeja de salida)](3-procesos/14-secuencia-factura-venta.svg) · [PNG](3-procesos/14-secuencia-factura-venta.png)
- [Registrar, confirmar y aplicar un cobro](3-procesos/15-secuencia-cobro-cliente.svg) · [PNG](3-procesos/15-secuencia-cobro-cliente.png)
- [Cancelar pedido y liberar la reserva](3-procesos/16-secuencia-cancelar-pedido.svg) · [PNG](3-procesos/16-secuencia-cancelar-pedido.png)
- [Aprobar y aplicar un ajuste de inventario](3-procesos/17-secuencia-aplicar-ajuste.svg) · [PNG](3-procesos/17-secuencia-aplicar-ajuste.png)
- [Registrar y confirmar un pago a proveedor](3-procesos/18-secuencia-pago-proveedor.svg) · [PNG](3-procesos/18-secuencia-pago-proveedor.png)
- [Exportar un reporte (Strategy + Factory)](3-procesos/19-secuencia-exportar-reporte.svg) · [PNG](3-procesos/19-secuencia-exportar-reporte.png)

## Vista de desarrollo (implementación)

- [Arquitectura en capas](4-desarrollo/00-capas.svg) · [PNG](4-desarrollo/00-capas.png)
- [Componentes del backend e interfaces](4-desarrollo/01-componentes.svg) · [PNG](4-desarrollo/01-componentes.png)
- [Dependencias reales entre paquetes Java (com.techsupply.erp_backend)](4-desarrollo/02-dependencias-paquetes.svg) · [PNG](4-desarrollo/02-dependencias-paquetes.png)
- [Estructura interna de un módulo (ejemplo: ventas)](4-desarrollo/03-estructura-modulo.svg) · [PNG](4-desarrollo/03-estructura-modulo.png)
- [Patrones de diseño aplicados](4-desarrollo/04-patrones-diseno.svg) · [PNG](4-desarrollo/04-patrones-diseno.png)

## Vista física (despliegue)

- [Despliegue de desarrollo y demostración (verificado)](5-fisica/00-despliegue-desarrollo.svg) · [PNG](5-fisica/00-despliegue-desarrollo.png)
- [Despliegue objetivo de producción (propuesto)](5-fisica/01-despliegue-produccion.svg) · [PNG](5-fisica/01-despliegue-produccion.png)
