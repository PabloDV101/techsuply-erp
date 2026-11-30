# Manual de usuario — TechSupply Solutions ERP

Este manual explica cómo usar cada módulo del ERP. Las capturas provienen del sistema real en un entorno de demostración (datos ficticios del script `database/demo_seed.sql` más operaciones creadas por la API). Los **números rojos** de cada captura se explican en la tabla que la acompaña.

> **Permisos.** Cada persona ve solo los menús y botones que su rol permite. Aunque alguien intentara una acción sin permiso, el servidor la rechaza con *"Permiso insuficiente"*.

## Índice
1. [Acceso al sistema](#1-acceso-al-sistema)
2. [Elementos comunes de las pantallas](#2-elementos-comunes-de-las-pantallas)
3. [Panel (dashboard)](#3-panel-dashboard)
4. [Gestión maestra](#4-gestión-maestra)
5. [Compras](#5-compras)
6. [Inventario](#6-inventario)
7. [Ventas](#7-ventas)
8. [Contabilidad](#8-contabilidad)
9. [Reportes](#9-reportes)
10. [Seguridad, auditoría y notificaciones](#10-seguridad-auditoría-y-notificaciones)
11. [Procedimientos de los casos de uso principales](#11-procedimientos-de-los-casos-de-uso-principales)
12. [Glosario](#12-glosario)
13. [Resolución de problemas](#13-resolución-de-problemas)

---

## 1. Acceso al sistema

![Inicio de sesión](capturas/01-login.png)

| # | Elemento | Uso |
|---|---|---|
| 1 | Usuario o correo | Escribe tu nombre de usuario o tu correo registrado |
| 2 | Contraseña | Mínimo 12 caracteres |
| 3 | Entrar | Inicia la sesión (dura 2 horas) |

- Tras **5 intentos fallidos** la cuenta se bloquea 15 minutos.
- Para salir, abre el menú de tu avatar (esquina superior derecha) y elige *Cerrar sesión*. Si la sesión vence, el sistema te regresa a esta pantalla.

## 2. Elementos comunes de las pantallas

![Pantalla tipo de listado](capturas/08-ordenes-compra.png)

| # | Elemento | Uso |
|---|---|---|
| 1 | Menú lateral | Módulos agrupados: Maestros, Compras, Inventario, Reportería, Ventas, Contabilidad, Administración |
| 2 | Título | Módulo en el que estás |
| 3 | Acción principal | Crea un registro nuevo (*Nueva orden*, *Nuevo producto*…) |
| 4 | Filtros | Reducen la lista por texto, estado, proveedor, fechas, etc. |
| 5 | Tabla | Resultados paginados (10–100 por página); la columna *Acciones* muestra solo lo que tu rol puede hacer en ese estado |

Iconos de acción frecuentes: 👁 ver detalle · ✓ aprobar/confirmar · ✈ enviar · ✕ cancelar. Las operaciones irreversibles piden confirmación. Los mensajes de resultado aparecen abajo a la derecha (verde = éxito, rojo = error con el motivo).

## 3. Panel (dashboard)

![Panel](capturas/02-dashboard.png)

| # | Elemento | Uso |
|---|---|---|
| 1 | Menú lateral | Navegación |
| 2 | Rango de fechas | *Desde/Hasta* para indicadores de facturación (no se permiten fechas futuras) |
| 3 | Actualizar | Recalcula con los filtros elegidos |
| 4 | Exportar CSV | Descarga los indicadores mostrados |
| 5 | Indicador | Facturado a proveedores, facturado en ventas, productos con alerta y resultado contable (este último requiere elegir *Periodo financiero*) |

Si un indicador no puede calcularse, la tarjeta dice *No disponible* y el motivo (nunca muestra un cero falso).

## 4. Gestión maestra

Todas las pantallas de catálogo funcionan igual: **Nuevo** abre el formulario, *Editar* modifica y *Activar/Desactivar* cambia el estado (los registros no se borran para conservar el historial).

| Catálogo | Captura | Datos clave y reglas |
|---|---|---|
| Categorías | ![](capturas/03-categorias.png) | Código único; pueden tener categoría padre (no se permiten ciclos) |
| Productos | ![](capturas/04-productos.png) | SKU único, categoría, unidad, precio y costo (no negativos), stock mínimo |
| Proveedores | ![](capturas/05-proveedores.png) | Código, razón social, contacto, plazo de crédito. Solo los activos aparecen en órdenes nuevas |
| Almacenes | ![](capturas/06-almacenes.png) | Código, sede y ubicación |
| Departamentos | ![](capturas/07-departamentos.png) | Departamento solicitante de las compras |
| Clientes | ![](capturas/17-clientes.png) | Código, razón social, contacto, límite y plazo de crédito |

Números en las capturas de catálogo: **1** menú, **2** título, **3** botón *Nuevo*, **4** búsqueda/filtros, **5** tabla.

## 5. Compras

### 5.1 Órdenes de compra
Estados: *Borrador → Pendiente de aprobación → Aprobada → Enviada → Recibida parcialmente → Recibida* (o *Cancelada*).

![Nueva orden](capturas/09a-nueva-orden.png)

| # | Elemento | Uso |
|---|---|---|
| 1 | Proveedor | Solo proveedores activos |
| 2 | Departamento | Área que solicita |
| 3 | Agregar producto | Una línea por producto: cantidad, precio, descuento % e impuesto % |
| 4 | Guardar borrador | El servidor calcula los totales definitivos |

Pasos: crear borrador → icono ✈ *Enviar a aprobación* (se notifica a los aprobadores) → otra persona con permiso de aprobación pulsa ✓ *Aprobar* → *Marcar como enviada* al proveedor.

![Regla de segregación](capturas/09b-error-segregacion.png)

**(1)** Si quien creó la orden intenta aprobarla, el sistema la rechaza con el motivo *"El aprobador debe ser distinto del creador"*.

### 5.2 Recepción de bienes
![Recepciones](capturas/10-recepciones.png)

1. *Registrar recepción* → elige la orden *Enviada* y el almacén.
2. Por línea indica **recibida**, **aceptada** y **rechazada** (aceptada + rechazada = recibida; no puede superar lo pendiente).
3. *Confirmar*: en una sola operación aumenta la existencia, registra el movimiento de entrada, genera el asiento contable de inventario y actualiza la orden (*Recibida parcialmente* si queda saldo).

### 5.3 Facturas de proveedor y cuentas por pagar
En *Contabilidad → CxP y pagos* se registra la factura del proveedor de una orden **completamente recibida**; al validarla se crea la cuenta por pagar y su asiento. Los pagos se registran y se aplican a una o varias cuentas por pagar.

## 6. Inventario

| Pantalla | Captura | Para qué sirve |
|---|---|---|
| Existencias | ![](capturas/11-existencias.png) | Físico, reservado y disponible (físico − reservado) por producto y almacén |
| Movimientos | ![](capturas/12-movimientos.png) | Historial inmutable de entradas y salidas con documento origen |
| Ajustes | ![](capturas/13-ajustes.png) | Corrigen diferencias. Se registran *Pendientes*, otra persona los *Aprueba* o *Rechaza* y luego se *Aplican* (se notifica a los aprobadores) |
| Conteos físicos | ![](capturas/14-conteos.png) | *Programado → En captura → Cerrado*; las diferencias pueden originar ajustes |
| Alertas de stock | ![](capturas/15-alertas.png) | Productos agotados, críticos o bajo mínimo; permite definir el mínimo por almacén |
| Rotación | ![](capturas/16-rotacion.png) | Rotación por producto en un rango de fechas |

## 7. Ventas

Flujo: **Cotización → Pedido → Despacho → Factura**.

| Pantalla | Captura | Uso |
|---|---|---|
| Cotizaciones | ![](capturas/18-cotizaciones.png) | Crear con cliente, vigencia y líneas; *Emitir* (queda Vigente) y *Marcar aceptada* cuando el cliente confirma |
| Pedidos | ![](capturas/19-pedidos.png) | *Convertir* una cotización aceptada y vigente; *Confirmar* reserva existencias (si no alcanza el disponible, se rechaza) |
| Despachos | ![](capturas/20-despachos.png) | Registrar cantidades por línea (se permiten parciales) y *Confirmar*: descuenta físico y reservado |
| Facturas | ![](capturas/21-facturas.png) | *Emitir* la factura del pedido despachado; genera cuenta por cobrar y asiento contable |

Un pedido puede cancelarse indicando el motivo; se liberan sus reservas (primero deben cancelarse sus despachos en borrador).

## 8. Contabilidad

| Pestaña | Captura | Uso |
|---|---|---|
| Cuentas y periodos | ![](capturas/22a-contabilidad-cuentas-y-periodos.png) | Plan de cuentas (tipo y naturaleza) y periodos (abrir/cerrar) |
| Asientos | ![](capturas/22b-contabilidad-asientos.png) | Asientos manuales: debe = haber, periodo abierto. *Contabilizar* los vuelve inmutables; se corrigen con *Crear contraasiento* |
| Reportes | ![](capturas/22c-contabilidad-reportes.png) | Balance de prueba, libro mayor, estado de resultados, balance general y flujo de efectivo por periodo |
| CxC y cobros | ![](capturas/22d-contabilidad-cxc-y-cobros.png) | Cuentas por cobrar de facturas; registrar, confirmar y aplicar cobros |
| CxP y pagos | ![](capturas/22e-contabilidad-cxp-y-pagos.png) | Facturas de proveedor, cuentas por pagar y pagos |
| Integraciones | ![](capturas/22f-contabilidad-integraciones.png) | Estado de la contabilización automática de facturas de venta; *Reintentar* las fallidas |
| Configuración | ![](capturas/22g-contabilidad-configuracio-n.png) | Cuentas que usan las integraciones automáticas (ventas, inventario, proveedores, cobros, pagos) |

Números: **1** pestaña activa, **2** acción principal, **3** tabla.

## 9. Reportes

![Reportes](capturas/23-reportes.png)

Elige el informe (stock bajo, productos sin movimiento, ABC de inventario, rotación, rentabilidad por cliente, margen operativo, facturación de compras/ventas), define filtros y pulsa *Consultar*. Cada informe se exporta a **CSV, Excel (XLSX) o PDF**. Solo aparecen los informes que tu rol puede consultar.

## 10. Seguridad, auditoría y notificaciones

| Pantalla | Captura | Uso |
|---|---|---|
| Seguridad | ![](capturas/24-seguridad.png) | Crear usuarios, asignar roles, crear roles y asignarles permisos; activar/desactivar cuentas (no se puede desactivar al último administrador) |
| Auditoría | ![](capturas/25-auditoria.png) | Consulta quién hizo qué, cuándo, sobre qué registro y con qué resultado (incluye accesos denegados). Los eventos no se pueden modificar |
| Notificaciones | ![](capturas/26-notificaciones.png) | Bandeja de avisos (p. ej. *Aprobación pendiente*); marcar como leídos |

## 11. Procedimientos de los casos de uso principales

**CU-1 Comprar y recibir mercancía**
1. Compras → Órdenes de compra → *Nueva orden*; captura proveedor, departamento y productos → *Guardar borrador*.
2. ✈ *Enviar a aprobación*. El aprobador recibe una notificación.
3. El aprobador (otra persona) → ✓ *Aprobar*. El comprador → *Marcar como enviada*.
4. Almacén → Recepción de bienes → *Registrar recepción* → cantidades recibidas/aceptadas/rechazadas → *Confirmar*.
5. Verifica en Inventario → Existencias y Movimientos.

**CU-2 Vender y facturar**
1. Ventas → Cotizaciones → *Nueva cotización* → *Emitir* → *Marcar aceptada*.
2. Ventas → Pedidos → convertir la cotización, elegir almacén → *Confirmar* (reserva).
3. Ventas → Despachos → *Nuevo despacho* del pedido → *Confirmar*.
4. Ventas → Facturas → *Emitir factura* del pedido. Revisa la CxC en Contabilidad → CxC y cobros.

**CU-3 Cobrar a un cliente**
Contabilidad → CxC y cobros → *Registrar cobro* (cliente, monto, medio) → *Confirmar* → *Aplicar* a una o varias cuentas por cobrar; el saldo pendiente disminuye.

**CU-4 Corregir inventario**
Inventario → Conteos físicos (opcional) → Ajustes → *Solicitar ajuste* (motivo, productos, positivo/negativo) → el supervisor *Aprueba* → *Aplicar*. Queda el movimiento y el asiento.

**CU-5 Cerrar el mes**
Contabilidad → Asientos (verifica que no haya borradores) → Reportes: balance de prueba y estados financieros → Cuentas y periodos → *Cerrar periodo*.

**CU-6 Dar acceso a una persona**
Seguridad → *Crear usuario* (usuario, correo, contraseña de 12+ caracteres) → asignar uno o varios roles. Para un perfil nuevo: pestaña *Roles* → crear rol → asignar permisos.

## 12. Glosario

| Término | Significado |
|---|---|
| **SKU** | Código único de un producto |
| **Existencia física** | Unidades presentes en el almacén |
| **Reservado** | Unidades comprometidas con pedidos confirmados aún no despachados |
| **Disponible** | Físico − reservado; lo que se puede vender |
| **Orden de compra (OC)** | Documento que solicita mercancía a un proveedor |
| **Recepción** | Registro de la mercancía que llega contra una OC |
| **Cotización** | Oferta al cliente con precios y vigencia |
| **Pedido de venta** | Compromiso de venta creado desde una cotización aceptada |
| **Despacho** | Salida física de mercancía de un pedido |
| **Folio** | Número legible y único de un documento (p. ej. `OC-000000000001`) |
| **Asiento contable** | Registro con partidas de debe y haber que deben sumar lo mismo |
| **Contraasiento / reversión** | Asiento inverso que anula los efectos de uno contabilizado |
| **Periodo contable** | Intervalo de fechas en que se registran asientos; cerrado no admite cambios |
| **CxC / CxP** | Cuentas por cobrar (clientes) / por pagar (proveedores) |
| **Análisis ABC** | Clasificación de productos por su peso en el valor del inventario |
| **Rotación** | Frecuencia con que el inventario se vende y repone |
| **Segregación de funciones** | Regla que impide que una misma persona cree y apruebe un documento |
| **Clave de idempotencia** | Identificador que evita duplicar un documento si la misma operación se envía dos veces |

## 13. Resolución de problemas

| Mensaje | Qué significa | Qué hacer |
|---|---|---|
| *Credenciales inválidas o cuenta no disponible* | Usuario/contraseña incorrectos, cuenta inactiva o bloqueada | Revisa los datos; espera 15 min si fallaste 5 veces; contacta al administrador |
| *Tu cuenta no tiene permiso para consultar esta sección* | Tu rol no incluye ese módulo | Solicita el permiso al administrador |
| *Permiso insuficiente* | Intentaste una acción no autorizada | Igual que arriba |
| *El aprobador debe ser distinto del creador* | Segregación de funciones | Pide a otro usuario con permiso que apruebe |
| *Pedido o disponibilidad incompatible* | No hay disponible suficiente para reservar | Revisa Existencias; recibe mercancía o reduce cantidades |
| *La cotización debe estar aceptada y vigente* | La cotización venció o no fue aceptada | Crea o acepta una cotización vigente |
| *No hay conexión con el servidor* | El servidor no responde | Reintenta; avisa a soporte técnico |
| La sesión regresa al inicio | Venció la sesión de 2 horas | Inicia sesión de nuevo |
