# Matriz de trazabilidad: requisitos → código → pruebas

Relaciona cada requisito del [SRS](SRS_TechSupply_Solutions.md) con su implementación y las pruebas que lo verifican. Rutas de código relativas a `erp-backend/src/main/java/com/techsupply/erp_backend/` (backend), `frontend/src/` (frontend) y `erp-backend/src/test/java/com/techsupply/erp_backend/` (pruebas). Fecha de corte: 28/11/2026.

**Estados:** ✅ implementado y probado · 🟡 parcial · ❌ no implementado (fuera del prototipo).

## 1. Resumen de cobertura funcional

| Módulo | ✅ | 🟡 | ❌ | Total |
|---|---|---|---|---|
| Seguridad (SEG) | 4 | 0 | 0 | 4 |
| Gestión maestra (MAE) | 3 | 2 | 0 | 5 |
| Compras (COM) | 4 | 1 | 3 | 8 |
| Inventario (INV) | 7 | 0 | 0 | 7 |
| Ventas (VEN) | 6 | 1 | 2 | 9 |
| Contabilidad (CON) | 7 | 0 | 1 | 8 |
| Reportería (REP) | 4 | 0 | 1 | 5 |
| Transversales (SYS) | 2 | 0 | 0 | 2 |
| **Subtotal 7 módulos de la rúbrica + transversales** | **37** | **4** | **7** | **48** |
| Recursos humanos (RH) | 0 | 0 | 4 | 4 |
| **Total SRS** | **37** | **4** | **11** | **52** |

- Sobre los 7 módulos evaluados por la rúbrica (sin RR. HH.) y excluyendo los 2 requisitos de prioridad *Futura* (VEN-09, CON-08): **37 de 46 completos (80 %)**, **85 %** contando los parciales como medio.
- Sobre el total del SRS: 37/52 completos (71 %).

## 2. Requisitos funcionales

### Seguridad
| ID | Requisito | Estado | Código (backend) | UI | Pruebas |
|---|---|---|---|---|---|
| RF-SEG-01 | Autenticación | ✅ | `security/api/AuthController`, `security/application/AuthService` | `features/auth/LoginPage` | `security/AuthIntegrationIT`, `security/application/AuthServiceTest`, `PasswordValidationTest` |
| RF-SEG-02 | Roles y permisos | ✅ | `security/api/AdminUsuariosController`, `UserManagementService`, `@PreAuthorize` en todos los servicios | `features/seguridad/SeguridadPage`, `PermissionGate` | `AuthIntegrationIT`, pruebas 403 en cada `*ApiIT`, `permisos.test.ts` |
| RF-SEG-03 | Auditoría | ✅ | `audit/application/AuditTrail`, `JpaAuditTrail`, `audit/api/AuditController` | `features/seguridad/AuditoriaPage` | `audit/AuditIntegrationIT`, `AuditOpenApiContractTest` |
| RF-SEG-04 | Sesiones/token | ✅ | `security/infrastructure/security/OpaqueBearerAuthenticationFilter`, `OpaqueTokenService` | `api/http.ts`, `AuthContext` | `AuthIntegrationIT`, `OpaqueTokenServiceTest` |

### Gestión maestra
| ID | Requisito | Estado | Código | UI | Pruebas |
|---|---|---|---|---|---|
| RF-MAE-01 | Productos | ✅ | `maestros/api/ProductoController`, `ProductoService` | `features/productos` | `maestros/MasterCatalogApiIT`, `MasterCatalogPersistenceIT` |
| RF-MAE-02 | Categorías jerárquicas | ✅ | `CategoriaProductoController`, `CategoriaProductoService` | `features/categorias` | `CategoriaProductoIntegrationIT`, `CategoriaOpenApiContractTest` |
| RF-MAE-03 | Proveedores | ✅ | `ProveedorController`, `ProveedorService` | `features/proveedores` | `MasterCatalogApiIT` |
| RF-MAE-04 | Clientes | 🟡 | `ClienteController`, `ClienteService` | `features/clientes` | `ClienteApiIT` — el límite de crédito se registra pero no se aplica (no hay ventas a crédito) |
| RF-MAE-05 | Estructura interna | 🟡 | `DepartamentoController`, `AlmacenController` | `features/departamentos`, `features/almacenes` | `MasterCatalogApiIT` — empleados y puestos no implementados |

### Compras
| ID | Requisito | Estado | Código | UI | Pruebas |
|---|---|---|---|---|---|
| RF-COM-01 | Requisición | ❌ | — | — | — |
| RF-COM-02 | Aprobar requisición | ❌ | — (la aprobación se aplica a la OC) | — | — |
| RF-COM-03 | Orden de compra | ✅ | `compras/api/OrdenCompraController`, `OrdenCompraService`, `domain/model/OrdenCompra` | `features/compras/ordenes` | `OrdenCompraApiIT`, `TransicionesOrdenTest`, `CalculoOrdenTest`, `notifications/AvisosAprobacionIT` |
| RF-COM-04 | Recepción parcial | ✅ | `RecepcionCompraService` | `features/compras/recepciones` | `ConfirmarRecepcionIT` |
| RF-COM-05 | Confirmar recepción (atómica) | ✅ | `RecepcionCompraService`, `inventario/application/InventarioService`, `IntegracionInventarioContableService` | ídem | `ConfirmarRecepcionIT`, `FlujoCompraInventarioIT`, `RecepcionCompraApiIT` |
| RF-COM-06 | Factura de proveedor | ✅ | `FacturaProveedorController`, `FacturaProveedorService` | `features/contabilidad/CuentasPorPagarTab` | `integracion/RecorridoHttpRealIT`, `CuentasPorPagarOpenApiContractTest` |
| RF-COM-07 | Devolución a proveedor | ❌ | — | — | — |
| RF-COM-08 | Historial de proveedores | 🟡 | `FacturacionProveedorReportService` (facturado por proveedor) | `features/reporteria` | `FacturacionProveedorReportOpenApiContractTest` |

### Inventario
| ID | Requisito | Estado | Código | UI | Pruebas |
|---|---|---|---|---|---|
| RF-INV-01 | Existencias por almacén | ✅ | `inventario/api/ExistenciaController`, `InventarioService` | `features/inventario/existencias` | `InventarioIntegrationIT` |
| RF-INV-02 | Movimientos | ✅ | `MovimientoController`, `MovimientoConsultaService` | `features/inventario/movimientos` | `MovimientoConsultaIT`, `InventarioHistorialIT` |
| RF-INV-03 | Reserva de ventas | ✅ | `InventarioService.reservarLineaPedido` | `features/ventas/documentos/PedidosPage` | `ventas/ConfirmarPedidoIT` (incluye concurrencia, CA-02) |
| RF-INV-04 | Despacho | ✅ | `ventas/application/DespachoService` | `features/ventas/despachos` | `ConfirmarDespachoIT` (CA-03) |
| RF-INV-05 | Conteo físico | ✅ | `ConteoInventarioController`, `ConteoInventarioService` | `features/inventario/conteos` | `ConteoInventarioIT` |
| RF-INV-06 | Ajustes autorizados | ✅ | `AjusteInventarioService` | `features/inventario/ajustes` | `AjusteInventarioIT`, `AutorizarAjusteIT`, `AplicarAjusteIT` (CA-06), `AvisosAprobacionIT` |
| RF-INV-07 | Alertas e informes | ✅ | `AlertaStockService`, `reporteria/application/AnalyticalReportsService` | `features/inventario/alertas`, `reportes/RotacionPage` | `AlertaStockIT`, `reporteria/AnalyticalReportsApiIT` |

### Ventas
| ID | Requisito | Estado | Código | UI | Pruebas |
|---|---|---|---|---|---|
| RF-VEN-01 | Cotizaciones | ✅ | `ventas/api/CotizacionController`, `CotizacionService` | `features/ventas/documentos/CotizacionesPage` | `CotizacionApiIT`, `CotizacionConsultaIT`, `CalculoCotizacionTest` |
| RF-VEN-02 | Pedido de venta | ✅ | `PedidoController`, `PedidoService` | `PedidosPage` | `PedidoApiIT` |
| RF-VEN-03 | Validar pedido | ✅ | `PedidoService.confirmar` (vigencia, condiciones, disponibilidad) | ídem | `ConfirmarPedidoIT`, `TransicionesVentaTest` |
| RF-VEN-04 | Despachos parciales | ✅ | `DespachoService` | `features/ventas/despachos` | `DespachoApiIT`, `ConfirmarDespachoIT` |
| RF-VEN-05 | Factura comercial | ✅ | `FacturaController`, `FacturaService`, `contabilidad/application/IntegracionFacturaVentaService` | `features/ventas/facturas` | `FacturaApiIT` |
| RF-VEN-06 | Pagos de clientes | ✅ | `contabilidad/application/CobrosClientesService` | `features/contabilidad/CuentasPorCobrarTab` | `FacturaApiIT` (CA-04), `CobrosClientesOpenApiContractTest` |
| RF-VEN-07 | Historial del cliente | 🟡 | Filtros por cliente en pedidos y CxC | — | `RecorridoHttpRealIT` — sin vista integrada de historial |
| RF-VEN-08 | Portal de clientes | ❌ | — | — | — |
| RF-VEN-09 | Comisiones (Futura) | ❌ | — | — | — |

### Contabilidad
| ID | Requisito | Estado | Código | UI | Pruebas |
|---|---|---|---|---|---|
| RF-CON-01 | Plan de cuentas y periodos | ✅ | `CuentaContableService`, `PeriodoContableService` | `CuentasPeriodosTab` | `CuentaContableApiIT`, `PeriodoContableApiIT` |
| RF-CON-02 | Asientos | ✅ | `AsientoContableService` | `AsientosTab` | `AsientoContableApiIT` |
| RF-CON-03 | Contabilización y reversión | ✅ | `AsientoContableService.contabilizar/reversar` | `AsientosTab` | `AsientoContableApiIT` (CA-05), `ContabilidadDominioTest` |
| RF-CON-04 | Cuentas por pagar | ✅ | `FacturaProveedorService`, `PagosProveedorService` | `CuentasPorPagarTab` | `RecorridoHttpRealIT` |
| RF-CON-05 | Cuentas por cobrar | ✅ | `CuentasPorCobrarService` | `CuentasPorCobrarTab` | `FacturaApiIT`, `RecorridoHttpRealIT` |
| RF-CON-06 | Pagos y cobros | ✅ | `PagosProveedorService`, `CobrosClientesService` | CxC/CxP | `RecorridoHttpRealIT`, `FacturaApiIT` |
| RF-CON-07 | Estados financieros | ✅ | `EstadosFinancierosService`, `ReportesContablesService`, `ResultadoFinancieroService` | `ReportesTab` | `ReportesContablesApiIT`, `ResultadoFinancieroServiceTest` |
| RF-CON-08 | Control presupuestario (Futura) | ❌ | — | — | — |

### Recursos humanos
| ID | Requisito | Estado |
|---|---|---|
| RF-RH-01 … RF-RH-04 | Expediente, asistencia, nómina, pago de nómina | ❌ Diseñado (casos de uso, clases y proceso), no implementado |

### Reportería y transversales
| ID | Requisito | Estado | Código | UI | Pruebas |
|---|---|---|---|---|---|
| RF-REP-01 | Dashboard | ✅ | `reporteria/application/DashboardService`, `DashboardCsvService` | `features/dashboard` | `DashboardApiIT`, `DashboardServiceTest`, `PrepararDashboardIT` |
| RF-REP-02 | Informes parametrizables | ✅ | `AnalyticalReportsService`, `ReportExportService` + `export/*ReportRenderer` | `features/reporteria` | `AnalyticalReportsApiIT`, `reporteria/export/ReportRendererTest` |
| RF-REP-03 | Análisis de gestión (ABC, rentabilidad, margen) | ✅ | `AnalyticalReportsService`, `ReportingPoliciesService` | `ReportesPage` | `AnalyticalReportsApiIT` |
| RF-REP-04 | Reportes y permisos | ✅ | `@PreAuthorize` por reporte; la exportación reaplica el permiso del reporte fuente | ídem | `AnalyticalReportsApiIT` (403 en exportación, CA-08) |
| RF-REP-05 | Costos de personal | ❌ | Depende de RR. HH. | — | — |
| RF-SYS-01 | Validación y errores | ✅ | DTO con Bean Validation, `common/api/GlobalApiExceptionHandler` | `api/http.ts` `errorMessage` | `GlobalApiExceptionHandlerTest`, 31 `*OpenApiContractTest`, `http.test.ts` |
| RF-SYS-02 | Notificaciones | ✅ | `notifications/*`, `AvisosAprobacion` | `features/notificaciones` | `NotificationIntegrationIT`, `AvisosAprobacionIT` |

## 3. Requisitos no funcionales

| ID | Requisito | Estado | Evidencia |
|---|---|---|---|
| RNF-01 | Disponibilidad 99,5 % | 🟡 Diseño | Backend sin estado y escalable; no medido en producción |
| RNF-02 | Consultas < 2 s (p95) | ✅ en el escenario medido | p95 1,41–1,43 s con 200 usuarios ([reporte](pruebas/PLAN_Y_REPORTE_PRUEBAS.md#6-pruebas-de-rendimiento-y-carga)) |
| RNF-03 | Reportes < 5 s (p95) | ✅ en el escenario medido | p95 1,49–1,56 s con 200 usuarios |
| RNF-04 | 200 usuarios concurrentes | ✅ lectura | 6 400 solicitudes, 0 errores |
| RNF-05 | Seguridad de transporte/almacenamiento | 🟡 | BCrypt(12) y hash de tokens implementados; TLS documentado para producción |
| RNF-06 | Control de acceso | ✅ | `@PreAuthorize` en 251 puntos; pruebas 401/403 |
| RNF-07 | Integridad transaccional | ✅ | `ConfirmarRecepcionIT`, `ConfirmarPedidoIT`, `AplicarAjusteIT` (fallos inyectados revierten todo) |
| RNF-08 | Idempotencia | ✅ | Claves de idempotencia + pruebas de reintento concurrente |
| RNF-09 | Auditoría inmutable | ✅ | Trigger `auditoria_solo_insercion`; `AuditIntegrationIT` |
| RNF-10 | Mantenibilidad | ✅ | Monolito modular, plantilla por módulo, CI |
| RNF-11 | Reutilización (≥5 componentes) | ✅ | 9 componentes ([SAD §8](SAD_TechSupply_Solutions.md#8-componentes-reutilizables-matriz)) |
| RNF-12 | Pruebas ≥70 % cobertura | ✅ combinada / 🟡 unitaria | 96,7 % líneas combinadas; 45,8 % solo unitarias (331 pruebas) |
| RNF-13 | Usabilidad | ✅ | Validaciones en formularios, confirmaciones, mensajes de negocio |
| RNF-14 | Compatibilidad | ✅ | Probado en Chromium; diseño responsivo MUI |
| RNF-15 | Migraciones | ✅ | Flyway V1–V25; `*MigrationIT` |
| RNF-16 | Respaldos | ❌ | Procedimiento descrito en el manual técnico; no automatizado |
| RNF-17 | Documentación | ✅ | SRS, SAD, OpenAPI, manuales, matriz, plan de pruebas |
| RNF-18 | Exactitud monetaria | ✅ | `BigDecimal`/`numeric`; `CalculoImportesTest`, `format.test.ts` |
| RNF-19 | Integridad referencial | ✅ | 129 FK, 224 `CHECK`; `*PersistenceIT` |
| RNF-20 | Despliegue reproducible | ✅ | Docker Compose, `.env.example`, manual técnico |

## 4. Casos de aceptación del SRS

| Caso | Prueba automatizada | Resultado |
|---|---|---|
| CA-01 Compra y recepción parcial | `compras/ConfirmarRecepcionIT`, `RecorridoHttpRealIT` | ✅ |
| CA-02 Sobreventa y concurrencia | `ventas/ConfirmarPedidoIT` | ✅ |
| CA-03 Despacho parcial | `ventas/ConfirmarDespachoIT` | ✅ |
| CA-04 Pago parcial | `ventas/FacturaApiIT`, `RecorridoHttpRealIT` | ✅ |
| CA-05 Contabilización | `contabilidad/AsientoContableApiIT` | ✅ |
| CA-06 Autorización de ajuste | `inventario/AplicarAjusteIT`, `AutorizarAjusteIT` | ✅ |
| CA-07 Nómina | — | ❌ (RR. HH. no implementado) |
| CA-08 Reportería protegida | `reporteria/AnalyticalReportsApiIT`, `DashboardApiIT` | ✅ |
