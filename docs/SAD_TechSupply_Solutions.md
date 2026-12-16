# Documento de Arquitectura de Software (SAD)

**Proyecto:** Sistema ERP para Distribuidora TechSupply Solutions
**Identificador:** SAD-TSS-ERP-001
**Versión:** 1.0 — entrega final (prototipo funcional)
**Fecha:** 28 de noviembre de 2026
**Documentos relacionados:** [SRS](SRS_TechSupply_Solutions.md) · [Manual técnico](MANUAL_TECNICO.md) · [Manual de usuario](manual-usuario/MANUAL_USUARIO.md) · [Plan y reporte de pruebas](pruebas/PLAN_Y_REPORTE_PRUEBAS.md) · [Matriz de trazabilidad](MATRIZ_TRAZABILIDAD.md) · [Contratos OpenAPI](api/README.md) · [Modelo DBML](../database/modelo.dbml)

---

## 1. Introducción

### 1.1 Propósito
Este documento describe la arquitectura **tal como está implementada** en el repositorio, organizada con el modelo **4 + 1 vistas** de Kruchten. Justifica las decisiones principales, identifica los componentes reutilizables y los patrones de diseño aplicados y señala los límites conocidos del prototipo.

### 1.2 Alcance
Cubre el backend (`erp-backend/`, Java 21 + Spring Boot 4.1.1), el frontend (`frontend/`, React 19 + TypeScript + Vite 8), la base de datos PostgreSQL administrada con Flyway y el entorno de despliegue. Los requisitos y su estado de implementación están en el SRS y en la matriz de trazabilidad.

### 1.3 Cifras del sistema (medidas en el repositorio)

| Elemento | Cantidad |
|---|---|
| Módulos de negocio del backend | 9 (`security`, `maestros`, `compras`, `inventario`, `ventas`, `contabilidad`, `reporteria`, `audit`, `notifications`) + `common` |
| Clases Java de producción / líneas | 331 / ~12 300 |
| Controladores REST / endpoints | 41 / 161 |
| Permisos granulares (módulo + acción) | 77 |
| Acciones de auditoría tipificadas | 97 |
| Migraciones Flyway | 25 (V1–V25) |
| Tablas / claves foráneas / `CHECK` / índices secundarios / triggers (medido en la base migrada) | 56 / 129 / 219 / 58 / 47 |
| Archivos de prueba backend / pruebas ejecutadas | 110 / 565 (331 unitarias + 234 de integración) |
| Archivos TypeScript del frontend / pruebas Vitest | 85 / 29 |
| Diagramas PlantUML (4+1 vistas) | 46 |

---

## 2. Representación arquitectónica

| Vista 4+1 | Pregunta que responde | Artefactos |
|---|---|---|
| **Escenarios (+1)** | ¿Qué hace el sistema y para quién? | 9 diagramas de casos de uso que cubren los 161 endpoints (`docs/diagrams/1-escenarios/`), casos de aceptación CA-01…CA-08 del SRS |
| **Lógica** | ¿Qué abstracciones del dominio existen? | Paquetes del dominio, 9 diagramas de clases generados del esquema (56 tablas) y 3 de estados (`docs/diagrams/2-logica/`) |
| **Procesos** | ¿Cómo colaboran en tiempo de ejecución y cómo se controla la concurrencia? | 7 actividades y 10 secuencias (`docs/diagrams/3-procesos/`) |
| **Desarrollo / implementación** | ¿Cómo se organiza el código? | Capas, componentes, dependencias de paquetes, estructura de módulo y patrones (`docs/diagrams/4-desarrollo/`) |
| **Despliegue / física** | ¿Dónde se ejecuta? | Despliegue de desarrollo y de producción (`docs/diagrams/5-fisica/`) |

**Estilo arquitectónico:** monolito modular en capas, API REST sin estado y SPA. Los módulos se separan por paquete; cada uno replica la plantilla `api / application / domain / infrastructure` ([estructura de módulo](diagramas-renderizados/4-desarrollo/03-estructura-modulo.svg)).

### 2.1 Diagrama de capas

![Arquitectura en capas](diagramas-renderizados/4-desarrollo/00-capas.svg)

| Capa | Responsabilidad | Implementación | No debe |
|---|---|---|---|
| 1. Presentación | Interacción, validación de formulario, navegación según permisos | `frontend/src/features/*`, `shared/*` (CrudPage, DataTable, LineasForm), `AuthContext`, TanStack Query | Decidir autorizaciones ni calcular importes definitivos |
| 2. Servicios (API REST) | Autenticación Bearer, contrato HTTP, validación de entrada (Bean Validation), traducción de errores a `ApiError` | `SecurityFilterChain`, `OpaqueBearerAuthenticationFilter`, `*Controller`, DTO `record`, `GlobalApiExceptionHandler` | Contener reglas de negocio |
| 3. Lógica de negocio | Casos de uso transaccionales, autorización por permiso, invariantes del dominio, integración entre módulos | `*Service` con `@Transactional` + `@PreAuthorize`, entidades con métodos de transición, funciones puras (`CalculoImportes`, `TipoFolio`) | Exponer entidades JPA como contrato |
| 4. Acceso a datos | Persistencia, consultas parametrizadas, bloqueos e idempotencia | Spring Data JPA (`*Repository`), `JdbcTemplate`, `SELECT … FOR UPDATE`, `pg_advisory_xact_lock` | Construir SQL con entrada del usuario |
| 5. Persistencia | Esquema normalizado y restricciones como última línea de defensa | PostgreSQL 17, Flyway V1–V25, `CHECK`, FK, triggers de inmutabilidad | — |

---

## 3. Objetivos y restricciones arquitectónicas

| Atributo | Decisión que lo soporta | Evidencia |
|---|---|---|
| Integridad de datos (RNF-07, RNF-19) | Transacción por caso de uso; bloqueo pesimista de documentos y existencias; restricciones en BD; triggers que impiden modificar historiales | Pruebas `*IT` de concurrencia (p. ej. `ConfirmarPedidoIT`, `AplicarAjusteIT`) |
| Idempotencia (RNF-08) | `claveIdempotencia` única por documento + bloqueo consultivo por clave + huella SHA-256 de la solicitud | `CotizacionApiIT.reintentosYCarrerasNoDuplicanYConflictosSeDetectan` |
| Seguridad (RNF-05, RNF-06) | Token opaco aleatorio de 256 bits; solo se guarda su SHA-256; BCrypt(12); bloqueo tras 5 intentos; `@PreAuthorize` en cada servicio | `AuthIntegrationIT`, `AuditIntegrationIT` |
| Auditoría (RNF-09) | Puerto `AuditTrail` llamado dentro de la transacción de negocio; tabla protegida contra `UPDATE/DELETE` | `AuditIntegrationIT` |
| Exactitud monetaria (RNF-18) | `BigDecimal`/`numeric(14,2)`; redondeo `HALF_UP` por línea; el frontend formatea decimales exactos sin coma flotante | `CalculoImportesTest`, `format.test.ts` |
| Rendimiento (RNF-02…04) | Paginación acotada (≤100), consultas por lotes para evitar N+1, índices, sin `open-in-view`, *code-splitting* en el frontend | [Prueba de carga](pruebas/PLAN_Y_REPORTE_PRUEBAS.md#6-pruebas-de-rendimiento-y-carga) |
| Mantenibilidad (RNF-10, RNF-11) | Módulos con plantilla común, puertos explícitos, componentes reutilizables, CI | Este documento §8–§10 |

**Restricciones:** stack fijado por el equipo (Java 21, Spring Boot, PostgreSQL, React + TS); sin servicios externos obligatorios; alcance académico de prototipo.

---

## 4. Vista de escenarios (+1)

Actores: Administrador, Comprador, Gerente de compras (aprobador), Almacenista, Vendedor, Contador, Gerente/Dirección y Auditor (detalle en SRS §2.4).

| Diagrama | Contenido |
|---|---|
| [General](diagramas-renderizados/1-escenarios/00-general.svg) | Actores y casos de uso principales por módulo |
| [Seguridad](diagramas-renderizados/1-escenarios/01-seguridad.svg) · [Gestión maestra](diagramas-renderizados/1-escenarios/02-gestion-maestra.svg) · [Compras](diagramas-renderizados/1-escenarios/03-compras.svg) · [Inventario](diagramas-renderizados/1-escenarios/04-inventario.svg) | Casos de uso por módulo |
| [Ventas](diagramas-renderizados/1-escenarios/05-ventas.svg) · [Contabilidad general](diagramas-renderizados/1-escenarios/06-contabilidad.svg) · [CxC, CxP y tesorería](diagramas-renderizados/1-escenarios/07-tesoreria-cxc-cxp.svg) · [Reportería](diagramas-renderizados/1-escenarios/08-reporteria.svg) | Casos de uso por módulo |

**Escenarios que unifican las vistas** (se recorren en la demo y en `RecorridoHttpRealIT`):

1. **Compra → recepción → inventario → CxP:** OC creada por el comprador, aprobada por otra persona, recibida parcial/total, existencia y movimiento actualizados en la misma transacción, factura de proveedor validada genera asiento y cuenta por pagar.
2. **Cotización → pedido → reserva → despacho → factura → CxC:** la confirmación del pedido reserva existencias con bloqueo; el despacho descuenta físico y reservado; la factura genera asiento y cuenta por cobrar.
3. **Contabilización y reportes:** asiento equilibrado en periodo abierto, reversión por contraasiento, balance de prueba, estados financieros y dashboard.

---

## 5. Vista lógica

![Vista lógica de módulos](diagramas-renderizados/2-logica/00-modulos.svg)

| Módulo | Agregados principales | Reglas clave |
|---|---|---|
| Seguridad | Usuario, Rol, Permiso, TokenSesion | Bloqueo tras 5 fallos; administrador no puede quitarse el último rol administrador |
| Maestros | Producto, CategoriaProducto (jerárquica), Proveedor, Cliente, Almacen, Departamento | SKU/código únicos; sin ciclos en categorías; desactivar en vez de borrar |
| Compras | OrdenCompra + detalles, RecepcionCompra, FacturaProveedor | Aprobador ≠ creador; recepción ≤ pendiente; factura solo de OC recibida |
| Inventario | Existencia (producto × almacén), MovimientoInventario, ConteoInventario, AjusteInventario | Disponible = físico − reservado; ajustes requieren aprobación; historial inmutable |
| Ventas | Cotizacion, PedidoVenta, Despacho, FacturaVenta | Pedido solo desde cotización aceptada y vigente; reserva atómica; despacho parcial |
| Contabilidad | CuentaContable, PeriodoContable, AsientoContable + partidas, CxC, CxP, CobroCliente, PagoProveedor | Debe = haber; periodo abierto; contabilizados inmutables (se corrigen con contraasiento) |
| Reportería | Dashboard, informes analíticos, exportación | Cada reporte reaplica permisos del servicio fuente |
| Auditoría / Notificaciones | EventoAuditoria, InternalNotification | Escritura transaccional / publicación tras *commit* |

Diagramas de clases (generados del esquema real con `docs/diagrams/herramientas/`): [Seguridad y auditoría](diagramas-renderizados/2-logica/01-seguridad-auditoria.svg) · [Gestión maestra](diagramas-renderizados/2-logica/02-gestion-maestra.svg) · [Compras](diagramas-renderizados/2-logica/03-compras.svg) · [Inventario](diagramas-renderizados/2-logica/04-inventario.svg) · [Ventas](diagramas-renderizados/2-logica/05-ventas.svg) · [Contabilidad general](diagramas-renderizados/2-logica/06-contabilidad-general.svg) · [CxC y cobros](diagramas-renderizados/2-logica/07-cuentas-por-cobrar.svg) · [CxP y pagos](diagramas-renderizados/2-logica/08-cuentas-por-pagar.svg) · [Configuración y clasificaciones](diagramas-renderizados/2-logica/09-configuracion-clasificaciones.svg). Estados: [compras e inventario](diagramas-renderizados/2-logica/10-estados-compras-inventario.svg) · [ventas](diagramas-renderizados/2-logica/11-estados-ventas.svg) · [contabilidad](diagramas-renderizados/2-logica/12-estados-contabilidad.svg).

El modelo relacional completo está en [`database/modelo.dbml`](../database/modelo.dbml) (validado contra las migraciones con `docs/diagrams/validar-modelo.cjs`). Las tablas cumplen 3FN: los totales de documentos se almacenan de forma deliberada (desnormalización controlada) y se verifican contra sus líneas al aprobar/confirmar.

---

## 6. Vista de procesos

### 6.1 Flujos de negocio
[Integración de procesos](diagramas-renderizados/3-procesos/00-integracion-procesos.svg) · [Compra y recepción](diagramas-renderizados/3-procesos/01-compras-recepcion.svg) · [Venta y despacho](diagramas-renderizados/3-procesos/02-ventas-despacho.svg) · [Conteos y ajustes](diagramas-renderizados/3-procesos/03-conteos-ajustes.svg) · [Ciclo contable](diagramas-renderizados/3-procesos/04-contabilidad.svg) · [Gestión de accesos](diagramas-renderizados/3-procesos/05-seguridad-accesos.svg) · [CxP y pagos](diagramas-renderizados/3-procesos/06-cuentas-por-pagar-pagos.svg)

### 6.2 Secuencias
[Autenticación y autorización](diagramas-renderizados/3-procesos/10-secuencia-autenticacion.svg) · [Confirmar recepción](diagramas-renderizados/3-procesos/11-secuencia-confirmar-recepcion.svg) · [Reserva concurrente de pedido](diagramas-renderizados/3-procesos/12-secuencia-confirmar-pedido.svg) · [Confirmar despacho](diagramas-renderizados/3-procesos/13-secuencia-confirmar-despacho.svg) · [Factura y contabilización](diagramas-renderizados/3-procesos/14-secuencia-factura-venta.svg) · [Cobro de cliente](diagramas-renderizados/3-procesos/15-secuencia-cobro-cliente.svg) · [Cancelar pedido](diagramas-renderizados/3-procesos/16-secuencia-cancelar-pedido.svg) · [Aplicar ajuste](diagramas-renderizados/3-procesos/17-secuencia-aplicar-ajuste.svg) · [Pago a proveedor](diagramas-renderizados/3-procesos/18-secuencia-pago-proveedor.svg) · [Exportar reporte](diagramas-renderizados/3-procesos/19-secuencia-exportar-reporte.svg).

### 6.3 Concurrencia y sincronización

| Mecanismo | Dónde | Propósito |
|---|---|---|
| `SELECT … FOR UPDATE` sobre el documento | Confirmar pedido/despacho/recepción, aprobar ajuste | Serializar transiciones de estado |
| Bloqueo de existencias ordenado por `producto_id` | `InventarioService.reservarLineaPedido` | Evitar sobreventa (CA-02) y *deadlocks* |
| `pg_advisory_xact_lock(hash(clave))` | Alta de documentos idempotentes | Dos reintentos simultáneos con la misma clave producen un solo documento |
| Aislamiento `REPEATABLE_READ` | Estados financieros y exportaciones | Reportes consistentes en una sola instantánea |
| Publicación *after commit* | `AfterCommitNotificationPublisher` | Una notificación nunca anuncia algo revertido |
| Sesión sin estado | Token Bearer opaco validado en BD | Permite varias instancias del backend |

---

## 7. Vista de desarrollo / implementación

![Dependencias entre paquetes](diagramas-renderizados/4-desarrollo/02-dependencias-paquetes.svg)

```
erp-backend/src/main/java/com/techsupply/erp_backend/
├── common/            api (ApiError, PageRequests, manejador global) · domain (funciones puras) · infrastructure (GeneradorFolios)
├── security/          api · application · domain · infrastructure (filtro Bearer, tokens) · config
├── maestros/ compras/ inventario/ ventas/ contabilidad/
│   ├── api/                 *Controller (contrato HTTP)
│   ├── application/         *Service (casos de uso) + dto/ (record)
│   ├── domain/model/        entidades, enums de estado, cálculos
│   └── infrastructure/persistence/  *Repository
├── reporteria/        api · application (+ export/: estrategias de formato)
├── audit/  notifications/
frontend/src/
├── features/<módulo>/  páginas y diálogos por módulo (cargados con React.lazy)
├── shared/             CrudPage, DataTable, LineasForm, estados.ts, lineas.ts, format.ts
├── api/ config/        cliente HTTP con Bearer, rutas y permisos del contrato
```

Reglas de dependencia: los controladores solo llaman a servicios de su módulo; los módulos se integran mediante servicios de aplicación (p. ej. `PedidoService → InventarioService`), nunca mediante controladores o repositorios ajenos; `common` no depende de ningún módulo.

---

## 8. Componentes reutilizables (matriz)

| # | Componente | Interfaz / contrato | Implementación | Contextos de uso demostrados |
|---|---|---|---|---|
| 1 | **Autenticación** | `POST /auth/login`, `/auth/logout`, `/auth/me`; puerto `AuthenticatedUserProvider` | `AuthService`, `OpaqueBearerAuthenticationFilter`, `SecurityContextAuthenticatedUserProvider` | Todos los módulos obtienen el actor por el puerto (compras, inventario, ventas, contabilidad…) |
| 2 | **Búsqueda avanzada** (filtro, paginación, orden) | `PageRequests.of(page,size,sort,dir,allowlist)` → `PageResponse<T>` | `common/api` | Categorías, productos, proveedores, clientes, órdenes, movimientos, auditoría, notificaciones, reportes (≥10 endpoints) |
| 3 | **Reportería** | `GET /reports/*`, `GET /reports/export?report&format`; `ReportRenderer` | `AnalyticalReportsService`, `DashboardService`, `ReportExportService` + estrategias CSV/XLSX/PDF | Inventario (stock bajo, ABC, rotación), ventas (rentabilidad), finanzas (estados, balance de prueba), dashboard |
| 4 | **Auditoría** | `AuditTrail.change(acción, id, campos, antes, después)` | `JpaAuditTrail` | 97 acciones en seguridad, maestros, compras, inventario, ventas, contabilidad y reportería |
| 5 | **Notificaciones** | `NotificationPublisher.publishAfterCommit(request)`; caso de uso `AvisosAprobacion.aprobacionPendiente(...)` | `AfterCommitNotificationPublisher` + `DestinatariosPorPermiso` + bandeja `/notifications` | Compras (OC enviada a aprobación) e inventario (ajuste registrado) avisan a quienes tienen el permiso de aprobación; canal en‑app (email/SMS no implementados) |
| 6 | **Validación** | Bean Validation en DTO + `GlobalApiExceptionHandler` (`ApiError`) + invariantes de dominio | `common/api`, entidades | Todas las API; mensajes de negocio claros en 4xx |
| 7 | **CRUD** | Backend: patrón Controller/Service/Repository por catálogo. Frontend: `<CrudPage endpoint columns fields>` | `shared/CrudPage.tsx` | Categorías, departamentos, almacenes, proveedores, productos, clientes |
| 8 | **Folios documentales** | `GeneradorFolios.siguiente(TipoFolio)` | `common/infrastructure` + `common/domain/TipoFolio` | 12 documentos: OC, recepción, factura proveedor, conteo, ajuste, cotización, pedido, despacho, factura venta, asiento, cobro, pago |
| 9 | **Cálculo de importes** | `CalculoImportes.calcular(List<Linea>)` | `common/domain` | Órdenes de compra, cotizaciones, pedidos, facturas de venta y de proveedor |

El [diagrama de componentes](diagramas-renderizados/4-desarrollo/01-componentes.svg) muestra las interfaces ofrecidas y sus consumidores. Contratos HTTP: [`docs/api/`](api/README.md).

---

## 9. Patrones de diseño aplicados

![Patrones de diseño](diagramas-renderizados/4-desarrollo/04-patrones-diseno.svg)

| Patrón | Dónde (archivo) | Problema que resuelve |
|---|---|---|
| **MVC** (en capas) | `*Controller` (C) → `*Service`/dominio (M) → JSON + vistas React (V) | Separa contrato HTTP, reglas y presentación |
| **DAO / Repository** | `*/infrastructure/persistence/*Repository.java` (Spring Data JPA) | Aísla el acceso a datos; los servicios no escriben SQL de CRUD |
| **Factory** | `common/infrastructure/GeneradorFolios` + `TipoFolio` | Antes 13 servicios repetían `nextval` + formato + límite; ahora un único punto |
| **Factory + Strategy** | `reporteria/application/export/ReportRendererFactory` + `CsvReportRenderer`, `XlsxReportRenderer`, `PdfReportRenderer` | Agregar un formato = agregar una clase; elimina `switch` por formato |
| **Registry (funcional)** | `ReportExportService.registrarFuentes()` (`Map<String, ReportSource>`) | Sustituye un `switch` de 15 casos por un mapa inmutable de funciones |
| **Facade** | Cada `*Service` de aplicación | Un caso de uso coordina varios repositorios y módulos bajo una transacción |
| **Ports & Adapters** | `AuditTrail`/`JpaAuditTrail`, `NotificationPublisher`/`AfterCommitNotificationPublisher`, `AuthenticatedUserProvider`/`SecurityContextAuthenticatedUserProvider`, `AuthorizationDenialRecorder` | Los módulos dependen de interfaces, no de implementaciones técnicas |
| **Observer** (tras *commit*) | `AfterCommitNotificationPublisher` (`TransactionSynchronization.afterCommit`) | Reaccionar a eventos de negocio sin acoplar ni arriesgar la transacción |
| **Chain of Responsibility** | `SecurityFilterChain` + `OpaqueBearerAuthenticationFilter`; `@RestControllerAdvice` ordenados | Autenticación y manejo de errores transversales |
| **Domain Model / State** | `OrdenCompra.aprobar()`, `PedidoVenta.confirmar()`, `AsientoContable.contabilizar()` + `enum Estado*` | Las transiciones válidas viven en la entidad, no en el controlador |
| **DTO** | `application/dto/*` (`record`) | Contratos públicos inmutables; las entidades JPA no se exponen |
| **Template / Composite UI** | `CrudPage`, `DataTable`, `LineasForm` | Pantallas de catálogo y documentos con una sola implementación |
| **Provider / Context** (frontend) | `AuthProvider`, `NotifyProvider`, `QueryClientProvider` | Estado transversal sin *prop drilling* |

## 10. Programación funcional

| Técnica | Ejemplos |
|---|---|
| Funciones puras y deterministas | `CalculoImportes.calcular`, `TipoFolio.formatear`, `Hashes.sha256Hex`, `CsvReportRenderer.celda`; en el frontend `estadoInfo`, `lineTotal`, `subtotal`, `tienePermisos`, `exactDecimal`, `normalizePage` |
| Inmutabilidad | DTO `record`; `Map.ofEntries`/`toUnmodifiableMap`; `Object.freeze` en el catálogo de estados; listas `toList()` inmutables |
| Funciones de orden superior | `PageResponse.from(page, mapper)`; `transition(id, acción, Consumer<OrdenCompra>)`; registro `Map<String, ReportSource>` de lambdas |
| Streams declarativos | Agrupación de líneas por documento (`groupingBy`) para evitar N+1; validaciones con `allMatch/anyMatch`; `Collectors.joining` en CSV |
| `Optional` en vez de `null` | Repositorios, `ReportRendererFactory.para`, `AuthenticatedUserProvider.currentUser` |

Las funciones puras se prueban sin Spring ni base de datos (`TipoFolioTest`, `HashesTest`, `CalculoImportesTest`, `estados.test.ts`, `lineas.test.ts`, `format.test.ts`).

---

## 11. Vista de despliegue

![Despliegue de desarrollo](diagramas-renderizados/5-fisica/00-despliegue-desarrollo.svg)

| Entorno | Topología | Estado |
|---|---|---|
| Desarrollo / demo | Navegador → Vite (5173, proxy `/api`) → Spring Boot (8080) → PostgreSQL 17 en Docker Compose (5432) | **Verificado** |
| Pruebas | JUnit + Testcontainers (PostgreSQL desechable por suite); CI en GitHub Actions | **Verificado** localmente; CI configurado en `.github/workflows/ci.yml` |
| Producción objetivo | Proxy inverso TLS sirviendo `frontend/dist` y reenviando `/api` a 1..N instancias del JAR; PostgreSQL gestionado con respaldos | Diseñado ([diagrama](diagramas-renderizados/5-fisica/01-despliegue-produccion.svg)); procedimiento en el [manual técnico](MANUAL_TECNICO.md#12-despliegue-en-producción) |

---

## 12. Decisiones arquitectónicas (ADR)

| ID | Decisión | Alternativas | Justificación | Consecuencias |
|---|---|---|---|---|
| ADR-01 | Monolito modular | Microservicios | Equipo pequeño, transacciones que cruzan inventario/ventas/contabilidad, un solo despliegue | Atomicidad sencilla; la modularidad depende de disciplina de paquetes |
| ADR-02 | PostgreSQL + Flyway, `ddl-auto=validate` | Esquema generado por Hibernate | Migraciones revisables y reproducibles; restricciones y triggers explícitos | El esquema es la fuente ejecutable; el DBML se valida contra él |
| ADR-03 | Token opaco en BD (hash SHA-256) | JWT | Revocación inmediata (logout, desactivar usuario) y sin secreto de firma que custodiar | Una consulta por solicitud (con *entity graph* para evitar N+1) |
| ADR-04 | Autorización por permisos en servicios (`@PreAuthorize`) | Solo en controladores / solo en UI | Protege también llamadas internas entre módulos | Doble anotación en algunos controladores |
| ADR-05 | Idempotencia por clave + huella | Confiar en el cliente | Evita duplicar documentos en reintentos de red (RNF-08) | El cliente debe generar `claveIdempotencia` |
| ADR-06 | Folios con secuencias PostgreSQL + `GeneradorFolios` | Tabla de contadores, UUID | Sin bloqueo global y legibles; la fábrica centraliza formato y límite | Las secuencias pueden dejar huecos tras un *rollback* (aceptado y documentado) |
| ADR-07 | Contabilidad integrada por servicios síncronos | Eventos asíncronos | Consistencia inmediata; el asiento se crea en la misma transacción que el documento (factura de venta usa *outbox* con reintento) | Una falla contable revierte la operación (salvo factura de venta, que queda pendiente de reintento) |
| ADR-08 | Mensajes de negocio en respuestas 4xx | Mensajes genéricos | Errores comprensibles para el usuario (rúbrica: "mensajes claros") sin exponer detalles internos (5xx y 403 siguen genéricos) | Los textos de `ResponseStatusException` son parte del contrato visible |
| ADR-09 | SPA React con carga diferida por ruta | Bundle único | Bundle inicial de 1 095 kB a 471 kB | Breve indicador de carga al abrir un módulo por primera vez |

---

## 13. Calidad y riesgos

**Verificado:** 565 pruebas backend + 29 frontend pasan; cobertura combinada 96,7 % de líneas (45,9 % solo unitarias); 200 usuarios concurrentes con 0 errores y p95 < 1,6 s en el escenario medido (ver plan de pruebas).

**Limitaciones conocidas (prototipo):**
- Sin implementar: RR. HH./nómina, requisiciones automáticas, devoluciones a proveedor, crédito operativo de clientes, portal de clientes, control presupuestario, CFDI/timbrado, notificaciones por email/SMS, códigos de barras.
- TLS, respaldos automatizados y alta disponibilidad se describen pero no se configuran en el repositorio.
- La cobertura de pruebas *unitarias aisladas* es 45,9 %, por debajo del 70 % que pide la rúbrica; la lógica transaccional se prueba con integración real sobre PostgreSQL (decisión deliberada: los *mocks* ocultarían errores de bloqueos y restricciones).
- La prueba de carga usa datos sintéticos de lectura; no mide escrituras concurrentes masivas.

**Evolución recomendada:** módulo de RR. HH. siguiendo la plantilla de paquetes; publicar contratos con Springdoc/Swagger UI; caché de lectura para catálogos; separación del dashboard a réplicas de lectura si crece el volumen.
