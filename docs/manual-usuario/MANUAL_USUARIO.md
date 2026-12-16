# Manual de usuario — TechSupply Solutions ERP

Este manual explica, paso a paso, cómo usar cada pantalla del ERP. No necesitas conocimientos técnicos.

También está en PDF, listo para imprimir: [Manual-de-usuario.pdf](Manual-de-usuario.pdf).

**Cómo leerlo**
- Si es tu primer día, empieza por [Lo básico en cinco minutos](#lo-básico-en-cinco-minutos), sigue con las secciones 1 a 3 y después lee solo la del área en la que trabajas.
- Si necesitas hacer algo concreto, ve a [¿Qué quieres hacer?](#qué-quieres-hacer)
- Los **círculos rojos numerados** de las capturas corresponden a los números del texto que las acompaña.
- Las capturas son del sistema real, con datos ficticios (los códigos que empiezan con `DEMO`).

## ¿Qué quieres hacer?

| Quiero… | Ve a |
|---|---|
| Entrar, salir o entender por qué no veo un menú | [1. Acceso](#1-acceso-al-sistema) |
| Buscar un producto, cliente o proveedor | [2.2 Buscar y filtrar](#22-buscar-y-filtrar) |
| Dar de alta un producto, cliente, proveedor o almacén | [4. Catálogos](#4-catálogos) |
| Comprar mercancía | [5.1 Órdenes de compra](#51-órdenes-de-compra) |
| Registrar mercancía que llegó | [5.2 Recepción de bienes](#52-recepción-de-bienes) |
| Saber cuánto hay de un producto | [6.1 Existencias](#61-existencias) |
| Corregir una diferencia de inventario | [6.3 Conteos](#63-conteos-físicos) y [6.4 Ajustes](#64-ajustes) |
| Cotizar y vender | [7. Ventas](#7-ventas) |
| Registrar lo que pagó un cliente | [8.3 Cuentas por cobrar y cobros](#83-cuentas-por-cobrar-y-cobros) |
| Registrar la factura de un proveedor y pagarla | [8.4 Cuentas por pagar y pagos](#84-cuentas-por-pagar-y-pagos) |
| Ver estados financieros o cerrar el mes | [8. Contabilidad](#8-contabilidad) |
| Descargar un informe en Excel o PDF | [9. Informes](#9-informes) |
| Crear un usuario o cambiar sus permisos | [10.1 Seguridad](#101-seguridad) |
| Resolver un mensaje de error | [13. Resolución de problemas](#13-resolución-de-problemas) |

## Lo básico en cinco minutos

### Qué es este programa

Un **ERP** es un solo programa en el que toda la empresa anota lo que hace: qué compra, qué guarda en el almacén, qué vende y quién le debe dinero. Como todos escriben en el mismo lugar, nadie tiene que copiar datos de una hoja a otra.

TechSupply vende componentes electrónicos. Su trabajo diario se resume en dos caminos:

| Camino | Pasos |
|---|---|
| **Comprar** | Pedir al proveedor → alguien autoriza → llega la mercancía → llega su factura → se paga |
| **Vender** | Dar precio al cliente → acepta → se aparta la mercancía → se envía → se factura → se cobra |

Cada paso deja un **documento** en el sistema, con un número único llamado **folio**. Cuando un documento se confirma, el programa actualiza solo el almacén y la contabilidad.

### Tres ideas que aparecen en todo el manual

1. **Borrador y confirmado.** Un borrador es como escribir con lápiz: todavía no cambia nada. Confirmar es pasarlo a tinta: cambia las cantidades o el dinero y ya no se borra.
2. **Dos personas para lo delicado.** Quien pide una compra o un ajuste no puede autorizarlo. Así se evitan errores y fraudes.
3. **Nada se borra.** Si algo salió mal, se hace un documento que lo corrige. Siempre queda la historia completa.

### La contabilidad, sin ser contador

La contabilidad responde tres preguntas: **qué tenemos, qué debemos y si ganamos o perdimos**. El programa la lleva casi toda solo. Basta con entender esto:

| Palabra | En palabras sencillas | Ejemplo |
|---|---|---|
| **Cuenta contable** | Un cajón con etiqueta donde se anota un tipo de dinero o de bien | "Bancos", "Inventario", "Ventas" |
| **Asiento** | La nota que dice de qué cajón salió el valor y a cuál entró | Compramos $1,000 de mercancía a crédito |
| **Debe** y **Haber** | Las dos columnas de esa nota. No significan "deuda" ni "tener": son solo el lado izquierdo y el derecho | Debe: Inventario $1,000 · Haber: lo que debemos al proveedor $1,000 |
| **Cuadrar** | Las dos columnas siempre suman lo mismo. Si no, falta o sobra algo | $1,000 = $1,000 |
| **Cuenta por cobrar** | Lo que un cliente nos debe | Vendimos y aún no paga |
| **Cuenta por pagar** | Lo que debemos a un proveedor | Compramos y aún no pagamos |
| **Periodo contable** | El mes en el que se anota. Debe estar "abierto" para poder escribir | Del 01/12/2026 al 31/12/2026 |
| **Cerrar el periodo** | Guardar el cuaderno de ese mes bajo llave | Ya nadie cambia diciembre |

**Un ejemplo completo.** Compras un teclado en $100 y lo vendes en $150, sin contar impuestos:

| Qué pasó | Qué hace el programa |
|---|---|
| Llega el teclado | El almacén sube 1 pieza; el inventario vale $100 más |
| Llega la factura del proveedor | Anota que debes $100 |
| Pagas al proveedor | Bancos baja $100; ya no debes nada |
| Envías el teclado al cliente | El almacén baja 1 pieza; se anota un costo de $100 |
| Contabilidad procesa la factura de venta | Anota una venta de $150 y que el cliente te debe $150 |
| El cliente paga | Bancos sube $150; ya no te debe |
| **Resultado** | Vendiste $150, te costó $100: **ganaste $50** |

Si tu trabajo no es de contabilidad, con esto es suficiente: no necesitas abrir la sección 8.

## Índice
1. [Acceso al sistema](#1-acceso-al-sistema)
2. [Lo que es igual en todas las pantallas](#2-lo-que-es-igual-en-todas-las-pantallas)
3. [Panel](#3-panel)
4. [Catálogos](#4-catálogos)
5. [Compras](#5-compras)
6. [Inventario](#6-inventario)
7. [Ventas](#7-ventas)
8. [Contabilidad](#8-contabilidad)
9. [Informes](#9-informes)
10. [Sistema: seguridad, auditoría y notificaciones](#10-sistema-seguridad-auditoría-y-notificaciones)
11. [Procesos completos, de principio a fin](#11-procesos-completos-de-principio-a-fin)
12. [Glosario](#12-glosario)
13. [Resolución de problemas](#13-resolución-de-problemas)

---

## 1. Acceso al sistema

### 1.1 Iniciar sesión

![Inicio de sesión](capturas/01-login.png)

1. Escribe tu **usuario o correo**.
2. Escribe tu **contraseña**.
3. Pulsa **Entrar**.

- La sesión dura **2 horas**; al vencer, el sistema te regresa a esta pantalla.
- Después de **5 intentos fallidos**, la cuenta se bloquea **15 minutos**.
- No hay una opción para recuperar la contraseña desde esta pantalla. Si la olvidaste, avisa al administrador.

### 1.2 Cerrar sesión

![Menú de usuario](capturas/27-menu-usuario.png)

1. Pulsa el círculo con tu inicial, arriba a la derecha.
2. Ahí ves el rol que tienes asignado.
3. Pulsa **Cerrar sesión**. Hazlo siempre en equipos compartidos.

### 1.3 Por qué no veo todos los menús

Cada persona ve solo lo que su rol le permite. Este es el menú de alguien de Compras:

![Menú según el rol](capturas/28-menu-por-rol.png)

1. Solo aparecen Panel, Maestros, Compras y Notificaciones.
2. Si abre la dirección de otra sección, recibe el aviso *"Tu cuenta no tiene permiso para consultar esta sección"*.

Lo mismo pasa con los botones: si este manual menciona uno que no ves, tu rol no incluye esa acción o el documento está en un estado que no la permite. Los permisos los asigna el administrador ([10.1](#101-seguridad)).

## 2. Lo que es igual en todas las pantallas

### 2.1 El menú

| Grupo | Pantallas |
|---|---|
| — | Panel |
| Maestros | Proveedores, Productos, Categorías, Departamentos, Almacenes |
| Compras | Órdenes de compra, Recepción de bienes |
| Inventario | Existencias, Movimientos, Ajustes, Conteos físicos, Alertas de stock, Rotación |
| Reportería | Informes |
| Ventas | Clientes, Cotizaciones, Órdenes de venta, Despachos, Facturas |
| Contabilidad | Contabilidad (siete pestañas) |
| Sistema | Notificaciones, Auditoría, Seguridad |

En pantallas pequeñas el menú se abre con el botón ☰.

### 2.2 Buscar y filtrar

En los catálogos, **la lista se reduce mientras escribes**; no hace falta terminar la palabra ni pulsar Entrar.

![Búsqueda en productos](capturas/04-productos.png)

1. **Nuevo**: abre el formulario de alta.
2. **Buscar**: escribe parte del código o del nombre. Con `cpu` aparecen los dos procesadores. No importan las mayúsculas ni los acentos: `perifericos` encuentra "Periféricos".
3. **Estado**: muestra todos, solo activos o solo inactivos.
4. **Encabezados** de la tabla.
5. **Acciones** de cada renglón: editar (lápiz) y activar o desactivar (interruptor).

Debajo de la tabla eliges cuántas filas ver y pasas de página con las flechas.

> Algunos filtros piden un dato exacto en lugar de texto parcial: el de Recepciones (ID de la orden), el de Cuentas por cobrar (ID del cliente) y los de Auditoría.

### 2.3 Fechas

Todas las fechas se muestran y se escriben como **día/mes/año**, y las horas en formato de 24 horas.

![Campo de fecha](capturas/02b-campo-fecha.png)

1. Haz clic en el día y escribe los números seguidos: `01082026` queda como 01/08/2026.
2. O pulsa el icono de calendario y elige el día.

### 2.4 Iconos

| Icono | Significado |
|---|---|
| Ojo | Ver el detalle |
| Lápiz | Editar |
| Interruptor | Activar o desactivar |
| Avión de papel | Enviar a aprobación o emitir |
| Palomita | Aprobar, aceptar o confirmar |
| Camión | Marcar como enviada o ver despachos |
| Cruz | Cancelar o rechazar |
| Carrito | Convertir en pedido o ir a comprar |
| Reloj | Ver los movimientos del producto |
| Triángulo ▷ | Aplicar un ajuste |

Deja el puntero sobre un icono para leer su nombre.

### 2.5 Mensajes

Aparecen abajo a la derecha: **verde** si la operación se hizo, **rojo** si no, con el motivo. Los pasos importantes piden confirmación antes de ejecutarse.

### 2.6 Borrador y confirmado

Casi todos los documentos nacen como **borrador** (o *pendiente*), que no cambia existencias ni contabilidad. El efecto ocurre al **confirmar**, y después ya no se edita. Revisa antes de confirmar.

## 3. Panel

Es la primera pantalla: un resumen del negocio.

![Panel](capturas/02-dashboard.png)

1. **Menú** de navegación.
2. **Desde / Hasta**: rango para los importes facturados. No admite fechas futuras.
3. **Periodo financiero**: necesario para calcular el resultado contable.
4. **Actualizar**: aplica los filtros. Si los cambias y no actualizas, los indicadores se ocultan hasta que lo hagas.
5. **Exportar CSV**: descarga los indicadores.
6. **Indicadores**:

| Indicador | Qué te dice |
|---|---|
| Facturado por proveedores | Facturas de proveedor validadas en el rango, sin impuestos |
| Facturado en ventas | Facturas emitidas a clientes en el rango, sin impuestos |
| Productos con alerta global | Cuántos productos están hoy en su punto de reorden o por debajo |
| Resultado contable del periodo | Ingresos menos costos y gastos del periodo elegido |

Facturado no significa cobrado ni pagado. Si un indicador no se puede calcular, dice *No disponible* y el motivo. Solo ves los indicadores que tu rol permite.

## 4. Catálogos

Son los datos base que usan todos los demás módulos. Las seis pantallas funcionan igual.

**Dar de alta**
1. Pulsa **Nuevo…**
2. Llena los campos; los marcados con `*` son obligatorios.
3. Pulsa **Guardar cambios**. El código o SKU no puede repetirse.

**Editar:** pulsa el lápiz, cambia los datos y guarda.

**Desactivar:** pulsa el interruptor y confirma. Los registros no se borran, para conservar el historial; puedes activarlos de nuevo.

### 4.1 Productos

![Formulario de producto](capturas/04b-producto-formulario.png)

1. **SKU**: código único del producto.
2. **Categoría**: se elige de la lista; créala antes si no existe.
3. **Precio de lista**: se propone al cotizar. El **costo de referencia** se propone al comprar.
4. **Punto de reorden**: al llegar a esta cantidad disponible, el producto aparece en Alertas. La **cantidad de reorden** indica cuánto conviene comprar.
5. **Guardar cambios**.

También puedes indicar descripción, unidad de medida, proveedor principal y porcentaje de impuesto.

### 4.2 Categorías

![Categorías](capturas/03-categorias.png)

1. Nueva categoría · 2. Buscar · 3. Estado · 4. Encabezados · 5. Acciones

Tienen código, nombre y descripción. Una categoría puede depender de otra (**categoría padre**), pero no de sí misma ni de una que dependa de ella.

### 4.3 Proveedores

![Proveedores](capturas/05-proveedores.png)

1. Nuevo proveedor · 2. Buscar · 3. Estado · 4. Encabezados · 5. Acciones

Guarda razón social, identificador fiscal, persona de contacto, correo, teléfono, dirección y plazo de crédito en días. Solo los proveedores activos aparecen al crear órdenes de compra.

### 4.4 Clientes

Está en el menú **Ventas**.

![Clientes](capturas/17-clientes.png)

1. Nuevo cliente · 2. Buscar · 3. Estado · 4. Encabezados · 5. Acciones

Además de los datos de contacto, tiene **límite** y **plazo de crédito**; estos dos campos solo los llena quien tiene permiso de administrar crédito.

### 4.5 Almacenes

![Almacenes](capturas/06-almacenes.png)

1. Nuevo almacén · 2. Buscar · 3. Estado · 4. Encabezados · 5. Acciones

Guarda código, nombre, sede y ubicación. Las existencias se llevan por separado en cada almacén.

### 4.6 Departamentos

![Departamentos](capturas/07-departamentos.png)

1. Nuevo departamento · 2. Buscar · 3. Estado · 4. Encabezados · 5. Acciones

Código y nombre del área que solicita las compras.

## 5. Compras

### 5.1 Órdenes de compra

![Órdenes de compra](capturas/08-ordenes-compra.png)

1. **Nueva orden**.
2. Filtrar por **proveedor**.
3. Filtrar por **estado**.
4. **Acciones** disponibles según el estado.

**Crear una orden**

![Nueva orden](capturas/09a-nueva-orden.png)

1. Elige el **proveedor**.
2. Elige el **departamento** que la solicita.
3. Elige el **producto**. El precio y el impuesto se llenan solos.
4. Ajusta cantidad, **precio**, descuento e impuesto si hace falta.
5. **Agregar producto** para otra línea. Cada producto va una sola vez.
6. **Guardar borrador**.

**Llevarla hasta el proveedor**

| Estado | Siguiente paso | Quién |
|---|---|---|
| Borrador | *Enviar a aprobación* | Compras |
| Pendiente de aprobación | *Aprobar* | Otra persona con permiso para aprobar |
| Aprobada | *Marcar como enviada*, cuando la mandas al proveedor | Compras |
| Enviada | Registrar la recepción ([5.2](#52-recepción-de-bienes)) | Almacén |
| Recibida parcialmente | Registrar lo que falta | Almacén |
| Recibida | Registrar la factura del proveedor ([8.4](#84-cuentas-por-pagar-y-pagos)) | Contabilidad |

*Marcar como enviada* solo cambia el estado: el sistema no manda la orden por correo.

Quien crea una orden **no puede aprobarla**. Si lo intenta, recibe este aviso (1):

![Aviso al aprobar una orden propia](capturas/09b-error-segregacion.png)

**Consultar una orden:** pulsa el ojo.

![Detalle de la orden](capturas/09c-orden-detalle.png)

1. Cantidad pedida, aceptada y pendiente de cada producto.
2. Subtotal, impuestos y total.

> La pantalla no ofrece editar, rechazar ni cancelar una orden de compra. Revísala antes de enviarla a aprobación.

### 5.2 Recepción de bienes

![Recepciones](capturas/10-recepciones.png)

1. **Registrar recepción**.
2. Filtrar por el **ID de la orden de compra** (número exacto).
3. **Ver detalle** de una recepción.

**Registrar lo que llegó**

![Formulario de recepción](capturas/10b-recepcion-formulario.png)

1. Elige la **orden**. Solo aparecen las enviadas o recibidas parcialmente.
2. Elige el **almacén** que recibe.
3. **Recibido**: lo que llegó, sin pasar de lo pendiente.
4. **Aceptado**: lo que entra al inventario. El resto va en **Rechazado**; aceptado más rechazado debe sumar lo recibido.
5. **Motivo**, si rechazaste algo.
6. **Guardar recepción pendiente**. Todavía no cambia el inventario.

**Confirmar**

![Confirmar recepción](capturas/10c-recepcion-confirmar.png)

1. Revisa las cantidades.
2. Pulsa **Confirmar recepción** y acepta.

Al confirmar, en una sola operación: aumentan las existencias (solo lo aceptado), se registra el movimiento de entrada, se genera el asiento contable y se actualiza la orden. Si la dejaste pendiente, ábrela después desde la lista para confirmarla.

> Para confirmar debe existir un **periodo contable abierto** para ese día ([8.1](#81-cuentas-y-periodos)).

## 6. Inventario

### 6.1 Existencias

![Existencias](capturas/11-existencias.png)

1. Filtra por **producto** o **almacén**.
2. Tres cantidades por producto y almacén:
   - **Físico**: lo que hay.
   - **Reservado**: lo apartado para pedidos confirmados.
   - **Disponible**: físico menos reservado. Es lo que puedes vender.
3. **Ver kardex**: abre los movimientos de ese producto en ese almacén.

### 6.2 Movimientos

![Movimientos](capturas/12-movimientos.png)

1. Filtra por **producto** o **almacén**.
2. Cada renglón muestra fecha, tipo (entrada o salida), motivo, cantidad, costo y usuario.

Es un historial: no se puede editar ni borrar.

### 6.3 Conteos físicos

Sirven para comparar lo que dice el sistema con lo que hay en el almacén.

![Conteos](capturas/14-conteos.png)

1. **Nuevo conteo**.
2. Filtrar por **estado**.
3. **Abrir** el conteo para capturar o consultar. Si sigue abierto, también puedes cancelarlo.

**Iniciar**

![Nuevo conteo](capturas/14b-conteo-nuevo.png)

1. **Almacén**.
2. **Fecha programada**.
3. **Clase**: *cíclico* (una parte) o *general* (todo).
4. **Iniciar conteo**.

**Capturar**

![Captura del conteo](capturas/14c-conteo-captura.png)

1. Elige el **producto**.
2. Escribe la **cantidad contada**.
3. **Capturar producto**. Si te equivocas, captúralo de nuevo.
4. La tabla muestra lo contado y la **diferencia** con el sistema.
5. **Cerrar conteo** cuando termines. Ya no se podrá modificar.

Cerrar el conteo **no cambia las existencias**. Para corregirlas, solicita un ajuste.

### 6.4 Ajustes

Un ajuste corrige las diferencias de un **conteo cerrado**. Pasa por tres pasos y al menos dos personas.

**Paso 1. Solicitar**

![Solicitar ajuste](capturas/13b-ajuste-formulario.png)

1. Elige el **conteo cerrado**. Las diferencias se cargan solas.
2. Escribe el **costo unitario** de los productos que sobran.
3. Explica el **motivo**.
4. **Enviar a aprobación**.

**Paso 2. Aprobar o rechazar.** Lo hace una persona distinta, que recibe una notificación:

![Aprobar ajuste](capturas/13c-ajuste-aprobar.png)

1. **Aprobar**.
2. **Rechazar**, con un motivo obligatorio.

**Paso 3. Aplicar**

![Aplicar ajuste](capturas/13-ajustes.png)

1. Botón para solicitar un ajuste.
2. Filtro por estado.
3. **Aplicar**: en este momento cambian las existencias y se genera el asiento contable.

### 6.5 Alertas de stock

![Alertas](capturas/15-alertas.png)

1. **Configurar mínimo** por almacén.
2. Cuántos productos están en alerta.
3. Disponible actual, punto de reorden y cantidad sugerida.
4. **Ir a órdenes de compra** para reponer.

La alerta suma **todos los almacenes** y usa el punto de reorden del producto. Para vigilar un almacén en particular, define su mínimo:

![Mínimo por almacén](capturas/15b-minimo-almacen.png)

1. **Producto** · 2. **Almacén** · 3. **Mínimo** · 4. **Guardar**

Los productos por debajo de ese mínimo se consultan en Informes → *Bajo mínimo configurado*.

### 6.6 Rotación

Indica qué tan rápido sale cada producto.

![Rotación](capturas/16-rotacion.png)

1. **Rango de fechas** (y almacén, si quieres).
2. **Exportar**.
3. Salidas, existencia media diaria y **rotación** (salidas entre existencia media). Un número mayor significa que se vende más rápido.

Si faltan datos para calcularla, el renglón dice *No disponible* y explica por qué.

## 7. Ventas

El camino es siempre el mismo:

**Cotización → Pedido → Despacho → Factura → Cobro**

### 7.1 Cotizaciones

![Cotizaciones](capturas/18-cotizaciones.png)

1. **Nueva cotización**.
2. Filtrar por **cliente**.
3. **Emitir** un borrador.
4. **Cancelar**.

**Crear una cotización**

![Nueva cotización](capturas/18b-nueva-cotizacion.png)

1. **Cliente**.
2. **Vigente hasta**: último día en que es válida.
3. **Producto** y cantidad.
4. **Precio unitario**: se llena con el de lista; puedes cambiarlo y aplicar descuento. El impuesto viene del producto.
5. **Agregar producto** para otra línea.
6. **Guardar cotización**.

| Estado | Siguiente paso |
|---|---|
| Borrador | *Emitir*. Después ya no se edita |
| Vigente | *Marcar aceptada*, cuando el cliente dice que sí |
| Aceptada | *Convertir en pedido*, mientras siga vigente |
| Cancelada | Ninguno; se conserva como historial |

**Convertir en pedido**

![Convertir en pedido](capturas/18c-convertir-pedido.png)

1. Elige el **almacén** desde el que se enviará.
2. **Crear pedido**. Conserva cliente, productos, precios y descuentos.

### 7.2 Pedidos

En el menú aparece como **Órdenes de venta**.

![Pedidos](capturas/19-pedidos.png)

1. Filtrar por **cliente**.
2. **Confirmar**: aparta las existencias. Si no alcanza lo disponible, se rechaza y nada cambia.
3. **Cancelar**: pide un motivo y libera lo apartado. Si el pedido tiene despachos en borrador, cancélalos primero.
4. **Despachos** de ese pedido.

Los pedidos se crean solo a partir de una cotización aceptada y vigente. La modalidad *CONTADO* no significa que ya esté pagado.

### 7.3 Despachos

![Despachos](capturas/20-despachos.png)

1. **Nuevo despacho**.
2. **Ver** un despacho, para confirmarlo o cancelarlo.

**Preparar el envío**

![Nuevo despacho](capturas/20b-nuevo-despacho.png)

1. Elige un **pedido** confirmado o parcialmente despachado.
2. Ajusta la **cantidad a despachar**. Puedes enviar una parte y el resto después.
3. **Guardar borrador**. Aún no cambia el inventario.

**Confirmar la salida:** abre el despacho desde la lista.

![Confirmar despacho](capturas/20c-despacho-confirmar.png)

1. **Cancelar borrador**, si no se enviará. El pedido sigue con su reserva.
2. **Confirmar despacho**: descuenta las existencias y registra el costo de ventas.

### 7.4 Facturas

![Facturas](capturas/21-facturas.png)

1. **Emitir factura**.
2. Filtrar por **cliente**.
3. **Ver** una factura.

**Emitir**

![Emitir factura](capturas/21b-emitir-factura.png)

1. Elige el **pedido**. Debe estar despachado por completo y sin factura.
2. **Emitir factura**.

El detalle muestra productos, impuestos, total y vencimiento:

![Detalle de la factura](capturas/21c-factura-detalle.png)

> **Dos cosas importantes**
> - Es un documento comercial interno. **No es un CFDI** ni sustituye a la factura fiscal.
> - Emitirla **no crea por sí sola la cuenta por cobrar**. Contabilidad debe procesarla en la pestaña *Integraciones* ([8.5](#85-integraciones-facturas-por-contabilizar)).

## 8. Contabilidad

Una sola pantalla con siete pestañas; solo ves las que tu rol permite. Si no conoces los términos, lee antes [La contabilidad, sin ser contador](#la-contabilidad-sin-ser-contador).

| Si quieres… | Pestaña |
|---|---|
| Crear los "cajones" donde se anota el dinero, o abrir y cerrar un mes | Cuentas y periodos |
| Ver o escribir notas contables | Asientos |
| Registrar que un cliente pagó | CxC y cobros |
| Registrar y pagar la factura de un proveedor | CxP y pagos |
| Hacer que una factura de venta se convierta en deuda del cliente | Integraciones |
| Saber si la empresa ganó o perdió | Reportes |
| Elegir qué cuentas usa el programa al anotar solo | Configuración |

### 8.1 Cuentas y periodos

**Plan de cuentas**

![Plan de cuentas](capturas/22a-contabilidad-plan-de-cuentas.png)

1. Pestaña **Plan de cuentas**.
2. **Nueva cuenta**: código, nombre, tipo, naturaleza, cuenta padre y uso.
3. **Editar** o **activar/desactivar**.

Una cuenta que *acepta movimientos* puede usarse en asientos; una *agrupadora* solo ordena a otras. El tipo y la naturaleza no se cambian después de crearla, y no se puede desactivar una cuenta con movimientos.

**Periodos contables**

![Periodos contables](capturas/22a2-contabilidad-periodos.png)

1. Pestaña **Periodos contables**.
2. **Nuevo periodo**: fecha de inicio y de fin. No pueden traslaparse.
3. **Cerrar periodo**.

> **Cada mes debe tener su periodo abierto** antes de trabajar. Sin él no se pueden confirmar recepciones ni registrar operaciones contables de esas fechas.

> **Cerrar un periodo es definitivo: no se puede reabrir.** El sistema lo impide si quedan asientos en borrador.

### 8.2 Asientos

Las recepciones, los despachos, los ajustes, los cobros y los pagos generan su asiento automáticamente. Aquí los consultas y registras los manuales.

![Asientos](capturas/22b-contabilidad-asientos.png)

1. **Nuevo asiento**.
2. Un **borrador** se puede ver, editar (con motivo), cancelar (con motivo) o **contabilizar**.
3. Un asiento **contabilizado** ya no cambia. Para corregirlo, pulsa **Crear contraasiento**, elige una fecha de un periodo abierto y escribe el motivo.

**Crear un asiento manual**

![Nuevo asiento](capturas/22b2-nuevo-asiento.png)

1. **Periodo abierto**.
2. **Fecha contable**, dentro del periodo, y una descripción.
3. **Cuenta** de cada partida.
4. **Debe** o **Haber**: solo uno por partida.
5. **Agregar partida** si necesitas más de dos.
6. **Crear borrador**. Se activa cuando el total del debe es igual al del haber.

### 8.3 Cuentas por cobrar y cobros

![Cuentas por cobrar](capturas/22d-contabilidad-cxc-y-cobros.png)

1. Filtra por el **ID del cliente** (número exacto, es el de la columna *Cliente*).
2. Haz clic en una **factura** para registrar su cobro.

¿No aparece la factura? Falta procesarla en [Integraciones](#85-integraciones-facturas-por-contabilizar).

**Registrar un cobro: tres pasos seguidos**

![Cuenta por cobrar](capturas/22d2-cxc-detalle.png)

1. Pulsa **Registrar cobro para esta factura** y llena los datos:

![Registrar cobro](capturas/22d3-registrar-cobro.png)

   - (1) **Monto** recibido; puede ser menor que el saldo.
   - (2) **Medio**: efectivo, transferencia, cheque, tarjeta u otro.
   - (3) **Referencia**, por ejemplo el número de transferencia.
   - (4) **Registrar**.

2. **Confirma** el cobro para contabilizarlo:

![Confirmar cobro](capturas/22d4-confirmar-cobro.png)

   - (1) Fecha contable · (2) **Confirmar y contabilizar cobro**

3. **Aplícalo** para que baje el saldo de la factura:

![Aplicar cobro](capturas/22d5-aplicar-cobro.png)

   - (1) Monto a aplicar · (2) **Aplicar cobro**

> **Haz los tres pasos sin cerrar la ventana.** El saldo baja solo al aplicar, y esta pantalla no tiene una lista para retomar cobros que quedaron a medias.

### 8.4 Cuentas por pagar y pagos

![Cuentas por pagar](capturas/22e-contabilidad-cxp-y-pagos.png)

1. Filtrar por **proveedor**.
2. **Registrar factura proveedor**.
3. **Pagar saldo** de una cuenta.
4. Lista de **facturas de proveedor** y su estado.

**Paso 1. Registrar la factura**

![Factura de proveedor](capturas/22e2-factura-proveedor.png)

1. **Orden recibida**: debe estar recibida por completo.
2. **Número** que trae la factura del proveedor.
3. **Fechas** de emisión y vencimiento.
4. **Registrar factura**. Las líneas se copian de la orden.

**Paso 2. Validarla**

![Validar factura](capturas/22e3-validar-factura-proveedor.png)

1. **Validar y crear CxP**: compara la factura con la orden y la recepción, y crea la cuenta por pagar con su asiento. Si la cerraste, ábrela de nuevo con *Detalle*.

**Paso 3. Pagar**

![Pagar saldo](capturas/22e4-pagar-saldo.png)

1. **Confirmar pago**.

La pantalla paga el **saldo completo**, por transferencia y con fecha de hoy; no admite pagos parciales. El sistema registra el pago, pero **no mueve dinero del banco**.

### 8.5 Integraciones: facturas por contabilizar

Cada factura de venta emitida llega aquí como **pendiente**. Al procesarla se crean su asiento y su cuenta por cobrar.

![Integraciones](capturas/22f-contabilidad-integraciones.png)

1. Pestaña **Integraciones**.
2. Factura pendiente y, si hubo, el último error.
3. **Reintentar**: se usa también la **primera vez**.

![Procesar factura](capturas/22f2-procesar-factura.png)

1. **Fecha contable**: déjala vacía para usar la de emisión. Si ese periodo está cerrado, elige una de un periodo abierto.
2. **Reintentar**.

Si sale bien, la factura desaparece de esta lista y aparece en *CxC y cobros*.

### 8.6 Reportes contables

![Reportes contables](capturas/22c-contabilidad-reportes.png)

1. Elige el **periodo**.
2. Elige una **cuenta** si quieres ver su libro mayor.
3. **Exportar** cada reporte.

| Reporte | Para qué sirve |
|---|---|
| Balance de prueba | Comprobar que el debe y el haber cuadran |
| Estado de resultados | Ingresos, costos, gastos y resultado |
| Balance general | Activos, pasivos y patrimonio; la *diferencia* debe ser 0.00 |
| Flujo de efectivo | Entradas y salidas de efectivo. Requiere clasificar las cuentas en *Configuración* |
| Resultado del periodo | El resultado en una sola cifra |
| Mayor | Todos los movimientos de una cuenta |

> El botón *Exportar* del **Mayor** descarga actualmente el balance de prueba. Consulta el mayor en pantalla.

### 8.7 Configuración

La usa el responsable contable al poner en marcha el sistema.

![Configuración contable](capturas/22g-contabilidad-configuracion.png)

| Sección | Qué define |
|---|---|
| Integración de facturas de venta | Cuentas de clientes, ventas e impuestos |
| Integración de inventario | Cuentas de inventario, mercancía por facturar, costo de ventas y ajustes |
| Factura de proveedor | IVA acreditable y cuentas por pagar |
| Pagos a proveedores | Cuenta de la que sale el dinero |
| Cobros de clientes | Cuentas de fondos y de anticipos, por cada medio de cobro |
| Clasificación de flujo de efectivo | A qué parte del flujo pertenece cada cuenta o partida, y desde cuándo |

Los cambios valen para operaciones nuevas, no para las anteriores. Al crear una clasificación de flujo, su ID queda en pantalla por si necesitas anularla: hazlo antes de salir, porque no hay una lista para consultarla después.

## 9. Informes

Menú **Reportería → Informes**.

![Informes](capturas/23-reportes.png)

1. Elige el **informe**.
2. Llena sus **filtros**; cambian según el informe.
3. **Consultar**.
4. **Exportar**.

| Informe | Responde a |
|---|---|
| Facturado por proveedores | ¿Cuánto nos facturaron en el rango? |
| Facturado en ventas | ¿Cuánto facturamos en el rango? |
| Productos con alerta global | ¿Cuántos productos hay que reponer hoy? |
| Bajo mínimo configurado | ¿Qué falta en cada almacén? |
| Sin movimiento registrado | ¿Qué no se ha movido en los días que indiques? |
| Clasificación ABC | ¿Qué productos concentran el costo de lo vendido? A son los principales |
| Rotación de inventario | Abre la pantalla de [Rotación](#66-rotación) |
| Rentabilidad bruta por cliente | ¿Qué clientes dejan más margen? |
| Margen operativo | ¿Qué margen dejó la operación del periodo? |

**Exportar**

![Formatos de exportación](capturas/23b-exportar.png)

1. Elige **CSV**, **PDF** o **XLSX** (Excel).

- En los informes con varias páginas se exporta **la página que estás viendo**.
- Algunos encabezados salen en inglés y los productos, clientes y almacenes aparecen por su número de ID.
- Las fechas de los archivos exportados van como año-mes-día.
- Si falta información, el informe dice *No disponible* en lugar de mostrar un cero.

## 10. Sistema: seguridad, auditoría y notificaciones

### 10.1 Seguridad

Solo para administradores. Un **permiso** autoriza una acción, un **rol** agrupa permisos y cada **usuario** tiene uno o varios roles.

**Usuarios**

![Usuarios](capturas/24-seguridad.png)

1. Pestaña **Usuarios**.
2. **Crear**, después de llenar usuario, correo, contraseña temporal (de 12 a 72 caracteres) y al menos un rol.
3. **Desactivar** o activar. Al desactivar se cierran sus sesiones. El último administrador no puede desactivarse.
4. **Roles**: cambia los que tiene asignados.

![Cambiar roles](capturas/24b-cambiar-roles.png)

1. **Reemplazar roles**: sustituye **todos** los anteriores y cierra las sesiones de esa persona, que deberá entrar de nuevo.

**Roles**

![Roles](capturas/24c-roles.png)

1. **Código**, nombre y descripción.
2. **Permisos propios**: elige los que tendrá. Solo puedes dar permisos que tú tienes.
3. **Crear**; se activa al elegir al menos un permiso.
4. **Editar permisos** de un rol existente.

Da a cada rol solo lo que necesita. Para que funcione la doble autorización, al menos **dos personas** deben poder aprobar órdenes y ajustes.

**Permisos**

![Permisos](capturas/24d-permisos.png)

1. **Crear** un permiso. Úsalo solo si lo pide soporte técnico: crear el código no habilita ninguna función ni lo asigna a un rol.
2. Lista de permisos con su módulo, acción y descripción.

### 10.2 Auditoría

Responde quién hizo qué, cuándo y con qué resultado.

![Auditoría](capturas/25-auditoria.png)

1. **Filtros** combinables: ID de usuario, módulo, entidad, ID de la entidad, fechas y resultado (*éxito* o *denegado*). Los textos deben ser los códigos exactos que aparecen en la tabla, por ejemplo `COMPRAS`.
2. **Buscar**; *Limpiar* quita los filtros.
3. Resultados, del más reciente al más antiguo. Desliza la tabla a la derecha para ver todas las columnas.

Los eventos no se pueden modificar ni borrar.

### 10.3 Notificaciones

![Notificaciones](capturas/26-notificaciones.png)

1. Filtrar por **leídas** o **no leídas**.
2. El aviso indica el tipo y el número del documento.
3. **Marcar leída**.

Recibes un aviso cuando una orden de compra o un ajuste espera tu aprobación. Los avisos se consultan aquí; no se envían por correo.

## 11. Procesos completos, de principio a fin

### Antes de empezar (una vez)
1. El administrador crea roles y usuarios ([10.1](#101-seguridad)).
2. Contabilidad crea el plan de cuentas, el periodo del mes y la configuración ([8.1](#81-cuentas-y-periodos), [8.7](#87-configuración)).
3. Se cargan categorías, departamentos, almacenes, proveedores, productos y clientes ([4](#4-catálogos)).

### Comprar y pagar
1. Compras crea la orden y la envía a aprobación.
2. Otra persona la aprueba; Compras la marca como enviada.
3. Almacén registra la recepción y la **confirma**.
4. Contabilidad registra la factura del proveedor y la **valida**.
5. Al llegar el vencimiento: *Pagar saldo*.

### Vender y cobrar
1. Ventas crea la cotización, la emite y la marca aceptada.
2. La convierte en pedido y lo **confirma** (aparta existencias).
3. Almacén crea el despacho y lo **confirma** (salen las existencias).
4. Ventas emite la factura.
5. Contabilidad la procesa en *Integraciones*.
6. Al recibir el pago: registrar, confirmar y **aplicar** el cobro.

### Corregir el inventario
1. Nuevo conteo → capturar productos → cerrar.
2. Solicitar el ajuste de ese conteo.
3. Otra persona lo aprueba.
4. Aplicar.

### Cerrar el mes
1. Procesa las facturas pendientes en *Integraciones*.
2. Contabiliza o cancela los asientos en borrador.
3. Revisa el balance de prueba y que la diferencia del balance general sea 0.00.
4. Exporta los reportes.
5. Crea el periodo del mes siguiente, si aún no existe.
6. Cierra el periodo. No se puede reabrir.

### Dar acceso a una persona
1. Comprueba que exista el rol adecuado o créalo.
2. Crea el usuario con una contraseña temporal y ese rol.
3. Entrégale sus datos de forma privada.

> La aplicación no tiene una pantalla para que cada persona cambie su contraseña.

## 12. Glosario

| Término | Significado |
|---|---|
| **Ajuste** | Corrección autorizada de las existencias |
| **Análisis ABC** | Clasificación de productos según su peso en el costo de lo vendido |
| **Asiento contable** | Registro con partidas de debe y haber que suman lo mismo |
| **Contraasiento** | Asiento inverso que anula los efectos de uno contabilizado |
| **Cuenta contable** | Cajón con etiqueta donde se anota un tipo de dinero o de bien |
| **Cotización** | Oferta al cliente con precios y vigencia |
| **CxC / CxP** | Cuentas por cobrar a clientes / por pagar a proveedores |
| **Debe / Haber** | Las dos columnas de un asiento; siempre suman lo mismo |
| **Despacho** | Salida de mercancía de un pedido |
| **Disponible** | Físico menos reservado; lo que se puede vender |
| **Existencia física** | Unidades que hay en el almacén |
| **Folio** | Número único y legible de un documento, como `OC-000000000026` |
| **ID** | Número interno de un registro; algunos filtros lo piden |
| **IVA acreditable** | Impuesto que la empresa pagó al comprar y puede restar del que cobra al vender |
| **Kardex** | Historial de entradas y salidas de un producto |
| **Orden de compra (OC)** | Documento con el que se pide mercancía a un proveedor |
| **Pedido** | Compromiso de venta creado desde una cotización aceptada |
| **Periodo contable** | Fechas en que se registran operaciones; cerrado no admite cambios |
| **Punto de reorden** | Cantidad que activa la alerta de reposición |
| **Recepción** | Registro de la mercancía que llega de una orden |
| **Reservado** | Unidades apartadas para pedidos confirmados |
| **Rol** | Grupo de permisos que se asigna a una persona según su trabajo |
| **Rotación** | Rapidez con que sale un producto |
| **Segregación de funciones** | Regla que impide crear y aprobar el mismo documento |
| **SKU** | Código único de un producto |

## 13. Resolución de problemas

| Qué pasa | Por qué | Qué hacer |
|---|---|---|
| *Credenciales inválidas o cuenta no disponible* | Datos incorrectos, cuenta inactiva o bloqueada | Revisa los datos; si fallaste 5 veces, espera 15 minutos; si sigue, avisa al administrador |
| La sesión regresa al inicio | Pasaron 2 horas o cambiaron tus roles | Entra de nuevo |
| *Tu cuenta no tiene permiso para consultar esta sección* o *Permiso insuficiente* | Tu rol no incluye esa pantalla o acción | Solicita el permiso al administrador |
| No veo un botón que menciona el manual | Falta el permiso o el documento está en otro estado | Revisa el estado del documento y después tu rol |
| *El aprobador debe ser distinto del creador* | Nadie aprueba lo que creó | Pide a otra persona autorizada que apruebe |
| No se puede confirmar una recepción, un despacho o un cobro | No hay periodo contable abierto para esa fecha, o falta configurar cuentas | Pide a Contabilidad que revise [periodos](#81-cuentas-y-periodos) y [configuración](#87-configuración) |
| *Pedido o disponibilidad incompatible* | No alcanza lo disponible | Consulta Existencias; recibe mercancía o haz un pedido menor |
| *La cotización debe estar aceptada y vigente* | Venció o no se marcó como aceptada | Márcala aceptada o crea una nueva |
| Un pedido no aparece al emitir la factura | No está despachado por completo | Confirma los despachos que falten |
| Una factura no aparece en cuentas por cobrar | Falta procesarla | Contabilidad → Integraciones → *Reintentar* |
| Una orden no aparece al registrar la factura del proveedor | No está recibida por completo | Registra y confirma lo que falta |
| *No disponible* en un indicador o informe | Faltan datos, periodo o clasificaciones | Lee el motivo que aparece al lado |
| La búsqueda no encuentra nada | El filtro *Estado* oculta el registro, o ese campo pide un dato exacto | Quita el filtro o revisa [2.2](#22-buscar-y-filtrar) |
| *No hay conexión con el servidor* | El servidor no responde | Reintenta; si sigue, avisa a soporte técnico |
