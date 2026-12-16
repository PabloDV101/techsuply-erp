# Plan y reporte de pruebas — TechSupply Solutions ERP

**Versión:** 1.0 · **Fecha de ejecución:** 28/11/2026 · **Rama:** `integracion` (incluye los cambios de la auditoría final, aún sin *commit*)
Relacionado: [Matriz de trazabilidad](../MATRIZ_TRAZABILIDAD.md) · [SRS](../SRS_TechSupply_Solutions.md) · [Manual técnico §10](../MANUAL_TECNICO.md#10-pruebas-e-integración-continua)

## 1. Objetivo y alcance
Verificar que los flujos de negocio de los 7 módulos funcionan de extremo a extremo, que las reglas de integridad, seguridad y concurrencia se cumplen y que el sistema atiende la carga objetivo. RR. HH. queda fuera porque no está implementado.

## 2. Estrategia

| Nivel | Herramienta | Qué verifica | Ubicación |
|---|---|---|---|
| Unitarias de dominio | JUnit 5 + AssertJ | Cálculos (importes, redondeo), transiciones de estado, folios, hashes, exportadores | `erp-backend/src/test/**/*Test.java` |
| Contrato | JUnit + parser YAML | Que cada endpoint, parámetro y esquema de error del código coincida con `docs/api/openapi-*.yaml` | `*OpenApiContractTest` (31 clases) |
| Integración / API | Spring Boot Test + MockMvc + **Testcontainers PostgreSQL 17** | Endpoints reales con base real: 200/201/400/401/403/404/409, transacciones, bloqueos, idempotencia, auditoría, migraciones | `*IT.java` (failsafe) |
| Extremo a extremo | Servidor embebido + HTTP real | Compra → recepción → CxP → pago y cotización → pedido → despacho → factura → CxC → dashboard | `integracion/RecorridoHttpRealIT` |
| Frontend | Vitest | Funciones puras: permisos, formato numérico, catálogo de estados, cálculo de líneas, manejo de errores HTTP | `frontend/src/**/*.test.ts` |
| Rendimiento y carga | `tools/performance/medir_backend.py` | Latencia p50/p95/p99 y errores con 1, 50 y 200 usuarios concurrentes | [§6](#6-pruebas-de-rendimiento-y-carga) |
| Exploratoria / demo | Playwright + recorrido por API | Pantallas reales con datos de demostración (capturas del manual) | `docs/manual-usuario/capturas/` |

**Criterios de entrada:** compila, migraciones aplican sobre base vacía. **Criterios de salida:** 0 fallos, cobertura combinada ≥ 70 %, p95 de consultas < 2 s y de reportes < 5 s con 200 usuarios.

## 3. Casos de prueba representativos

| ID | Requisito | Caso | Tipo | Esperado | Prueba automatizada | Resultado |
|---|---|---|---|---|---|---|
| CP-01 | SEG-01 | Login con contraseña incorrecta 5 veces | Negativo | 401 y bloqueo 15 min | `AuthIntegrationIT` | ✅ |
| CP-02 | SEG-04 | Token revocado tras logout | Negativo | 401 | `AuthIntegrationIT` | ✅ |
| CP-03 | SEG-02 | Usuario sin permiso invoca la API directamente | Negativo | 403 y evento de auditoría `DENEGADO` | `AuditIntegrationIT`, `*ApiIT` | ✅ |
| CP-04 | MAE-01 | SKU duplicado / precio negativo | Negativo | 409 / 400 | `MasterCatalogApiIT` | ✅ |
| CP-05 | MAE-02 | Categoría que sería su propio ancestro | Negativo | 409 | `CategoriaProductoIntegrationIT` | ✅ |
| CP-06 | COM-03 | El creador aprueba su propia OC | Negativo | 409 "El aprobador debe ser distinto del creador" | `OrdenCompraApiIT` | ✅ |
| CP-07 | COM-05 | Recepción 20 = 18 aceptadas + 2 rechazadas | Positivo | +18 físico, OC parcialmente recibida (CA-01) | `ConfirmarRecepcionIT` | ✅ |
| CP-08 | COM-05 | Falla la auditoría durante la confirmación | Robustez | Se revierte existencia, movimiento y documento | `ConfirmarRecepcionIT` | ✅ |
| CP-09 | INV-03 | Dos pedidos concurrentes por más del disponible | Concurrencia | Solo uno reserva (CA-02) | `ConfirmarPedidoIT` | ✅ |
| CP-10 | INV-04 | Despacho de 4 de 10 reservadas | Positivo | Físico −4, reservado −4, pedido parcial (CA-03) | `ConfirmarDespachoIT` | ✅ |
| CP-11 | INV-06 | Ajuste aplicado sin aprobación / por usuario sin permiso | Negativo | 409 / 403 (CA-06) | `AutorizarAjusteIT`, `AplicarAjusteIT` | ✅ |
| CP-12 | INV-02 | Intento de modificar un movimiento histórico | Integridad | Rechazado por trigger | `InventarioHistorialIT` | ✅ |
| CP-13 | VEN-01 | Mismo `claveIdempotencia` enviado dos veces en paralelo | Idempotencia | Un solo documento | `CotizacionApiIT` | ✅ |
| CP-14 | VEN-05 | Factura de pedido sin despacho | Negativo | 409 | `FacturaApiIT` | ✅ |
| CP-15 | VEN-06 | Cobro de 300 aplicado a CxC de 1 000; aplicación excesiva | Positivo/negativo | Saldo 700; exceso rechazado (CA-04) | `FacturaApiIT` | ✅ |
| CP-16 | CON-03 | Asiento desbalanceado / en periodo cerrado | Negativo | 409 (CA-05) | `AsientoContableApiIT` | ✅ |
| CP-17 | CON-03 | Reintento de contabilización | Idempotencia | No duplica asiento | `AsientoContableApiIT` | ✅ |
| CP-18 | REP-04 | Exportar reporte financiero sin permiso | Seguridad | 403 (CA-08) | `AnalyticalReportsApiIT` | ✅ |
| CP-19 | REP-02 | Exportación CSV con texto `=FÓRMULA` | Seguridad | Celda neutralizada `'=` | `ReportRendererTest` | ✅ |
| CP-20 | SYS-01 | Regla de negocio violada | Usabilidad | 409 con el motivo de negocio; 5xx sin detalles | `GlobalApiExceptionHandlerTest` | ✅ |
| CP-21 | SYS-02 | OC enviada a aprobación / ajuste registrado | Positivo | Aviso a aprobadores, no al solicitante | `AvisosAprobacionIT` | ✅ |
| CP-22 | E2E | Flujo compra→venta→contabilidad→dashboard | Extremo a extremo | Existencias, CxC, CxP, asientos e indicadores correctos | `RecorridoHttpRealIT` | ✅ |
| CP-23 | RNF-18 | Formato de importes en la interfaz | Frontend | `23,000.00` (es-MX), sin pérdida de precisión | `format.test.ts` | ✅ |
| CP-24 | RNF-15 | Migraciones V1–V25 sobre base vacía | Integración | Esquema válido para Hibernate | `*MigrationIT`, `ErpBackendApplicationIT` | ✅ |

La lista completa (565 pruebas backend) está en los reportes `erp-backend/target/surefire-reports/` y `target/failsafe-reports/` tras ejecutar `./mvnw verify`.

## 4. Reporte de ejecución

### 4.1 Comandos y resultados (29/11/2026)

| Comando | Resultado |
|---|---|
| `cd erp-backend && ./mvnw -B -Pcoverage verify` | **BUILD SUCCESS** — unitarias: 331 ejecutadas, 0 fallos · integración: 233 ejecutadas, 0 fallos (también en un clon limpio, con otro orden de clases) |
| `psql -f database/demo_seed.sql` + `psql -f database/demo_datos_prueba.sql` (base desechable) | Carga sin errores ni violaciones de triggers; segunda ejecución no duplica; reportes vía API: balance general con diferencia 0,00 |
| `cd frontend && npm test` | **23/23** pruebas en 6 archivos |
| `cd frontend && npm run lint` | 0 advertencias, 0 errores |
| `cd frontend && npm run build` | OK; bundle inicial 471 kB (antes 1 095 kB) |
| `node docs/api/validar-openapi.cjs` · `validar-ejemplos-ventas.cjs` | 9 contratos válidos; 7 ejemplos válidos y 3 inválidos rechazados |
| `node docs/diagrams/validar-modelo.cjs` | DBML coherente con las migraciones cubiertas |
| `python3 docs/diagrams/renderizar.py` | 46 diagramas PlantUML válidos (4+1 vistas) |
| `python3 tools/performance/medir_backend.py --rounds 8` + `verificar_evidencia.py` | Ver §6; evidencia recalculada y coherente |

Línea base antes de la auditoría (mismo día): 105 unitarias + 230 de integración, todas en verde.

**Actualización del 14/12/2026** (asiento de despacho D-12, búsqueda parcial en catálogos y fechas dd/mm/aaaa): `./mvnw -B -Pcoverage verify` ejecutó 331 unitarias y 234 de integración sin fallos; `npm test`, 29/29 en 8 archivos (incluye D-16); lint y build sin advertencias; 9 contratos OpenAPI válidos. Cobertura de líneas: 96,7 % combinada (4 523 / 4 676), 94,7 % solo integración y 45,9 % solo unitarias. Las tablas de esta sección conservan la medición del 29/11/2026. Además se recorrieron en Chromium, con idioma inglés de EE. UU., los siete pasos de la demostración.

### 4.2 Cobertura de código (JaCoCo, backend)

| Medida | Líneas | Ramas |
|---|---|---|
| **Combinada (unitarias + integración)** | **96,7 %** (4 513 / 4 666) | 73,4 % |
| Solo integración | 94,7 % | 67,5 % |
| Solo unitarias | 45,8 % (2 139 / 4 666) | 27,5 % |

| Módulo | Líneas | Cobertura combinada (líneas) | Ramas | Solo unitarias |
|---|---|---|---|---|
| audit | 233 | 97,4 % | 66,7 % | 52,4 % |
| common | 128 | 87,5 % | 75,5 % | 81,2 % |
| compras | 561 | 97,7 % | 68,6 % | 26,7 % |
| contabilidad | 1 151 | 93,5 % | 67,1 % | 28,5 % |
| inventario | 590 | 98,1 % | 79,1 % | 25,6 % |
| maestros | 580 | 99,8 % | 79,7 % | 88,6 % |
| notifications | 90 | 98,9 % | 70,7 % | 25,6 % |
| reporteria | 274 | 97,8 % | 68,8 % | 57,3 % |
| security | 446 | 97,3 % | 78,2 % | 86,8 % |
| ventas | 610 | 98,4 % | 77,5 % | 33,3 % |

> **Interpretación honesta:** la rúbrica pide 70 % de cobertura con pruebas unitarias. Se supera ampliamente con la cobertura combinada (96,7 %). La cobertura unitaria aislada pasó de 18,6 % a 45,8 % en la última iteración: reglas de dominio de todos los documentos (`CicloVidaDocumentosTest`), servicios de maestros, seguridad y catálogo contable con *mocks* (`MaestrosServicesTest`, `SeguridadUnitTest`, `CatalogoContableServicesTest`), contrato 201/200 de las altas idempotentes (`AltasIdempotentesTest`) y una regla de arquitectura que recorre los 161 endpoints (`ControladoresDelgadosTest`). Lo que falta es lógica de servicios que depende de bloqueos, restricciones y triggers de PostgreSQL; simularla con *mocks* ocultaría justo los errores de integración, por lo que se prueba contra una base real (Testcontainers). Los reportes HTML se regeneran con `./mvnw -Pcoverage verify`.

## 5. Defectos encontrados y soluciones (auditoría final)

| # | Defecto | Severidad | Solución | Verificación |
|---|---|---|---|---|
| D-01 | El manejador global reemplazaba todos los mensajes de negocio 4xx por textos genéricos ("Conflicto con el estado actual del recurso") | Media (usabilidad) | `GlobalApiExceptionHandler` devuelve el motivo de negocio en 4xx; 403/5xx siguen genéricos | `GlobalApiExceptionHandlerTest` (2 casos nuevos), captura `09b` del manual |
| D-02 | Al aprobar una OC propia el mensaje era "Transición de orden no permitida" | Baja | Se propaga la invariante del dominio ("El aprobador debe ser distinto del creador") | Recorrido de demo |
| D-03 | Importes del dashboard/reportes como `23,000,00` (coma de miles **y** decimal) y formato distinto al de otras pantallas (`23.000,00`) | Media (exactitud percibida) | `exactDecimal` y `money` usan la convención es-MX única `23,000.00` | `format.test.ts` |
| D-04 | Estados `VENCIDA`, `DESPACHADO`, `CONTABILIZADO`, `REVERSADO`, `ABIERTO`, etc. se mostraban como código | Baja | Catálogo de estados completado (`shared/estados.ts`) | `estados.test.ts` |
| D-05 | El componente de notificaciones no estaba conectado a ningún módulo | Media (rúbrica de reutilización) | `AvisosAprobacion` + `DestinatariosPorPermiso` en compras e inventario | `AvisosAprobacionIT` |
| D-06 | `application.yaml` versionado con contraseña de BD por defecto (`123456`) y `.gitignore` que ignoraba `application.yaml` | Media (seguridad) | Sin contraseña por defecto; se lee del `.env` privado; `.gitignore` corregido | Arranque real sin `DB_PASSWORD` exportada |
| D-07 | 12 servicios usaban `Instant.now()` en lugar del `Clock` inyectado (inconsistente con la validación de sesiones) | Baja | `clock.instant()` en todos | Suite completa |
| D-08 | Folios de 10 dígitos sin control de desbordamiento | Baja | `TipoFolio.formatear` rechaza valores fuera de rango (409) | `TipoFolioTest` |
| D-09 | Bundle de 1 095 kB con advertencia de tamaño | Baja (rendimiento) | *Code-splitting* por ruta (`React.lazy`) | `npm run build` sin advertencia |
| D-10 | Código muerto (página de crédito no enrutada, recursos de plantilla Vite) y 15 advertencias de lint | Baja | Eliminados / refactor de exportaciones | `npm run lint` limpio |
| D-11 | `FacturaApiIT` cerraba el periodo contable del día en la base compartida; según el orden de las clases (distinto en CI y en clones limpios), 30 pruebas posteriores fallaban con "La fecha del movimiento requiere un periodo abierto" | Media (pruebas no deterministas) | La clase usa su propio contenedor PostgreSQL; prueba de guarda `usaUnaBaseDeDatosAislada` | Suite completa en el orden local y en un clon limpio |
| D-12 | El asiento automático al confirmar un despacho estaba invertido: cargaba Inventario y abonaba Costo de ventas. La prueba solo comparaba los totales de debe y haber, que cuadraban igual | Alta (estados financieros incorrectos) | Se corrigen las cuentas en `contabilizarDespacho` | `ConfirmarDespachoIT.criterioCa03CuatroDeDiezUnidades` comprueba el importe de cada cuenta |
| D-13 | Rotación de inventario mostraba "undefined — descripción" en lugar del SKU y el nombre | Baja | La tabla usa `productoLabel`, como las demás pantallas | Recorrido en navegador |
| D-14 | Contabilidad → Configuración mostraba vacías las cuentas de factura de proveedor aunque estuvieran guardadas: la pantalla no leía las claves por concepto del contrato | Media | `ConfiguracionContableTab` lee `IVA_ACREDITABLE` y `CUENTAS_POR_PAGAR` | Recorrido en navegador |
| D-15 | La etiqueta "Precio unitario" se encimaba con el precio al elegir un producto en cotizaciones y órdenes | Baja | Etiqueta siempre elevada | Recorrido en navegador |
| D-16 | Tras confirmar un despacho parcial, la pantalla indicaba que el pedido no tenía cantidades pendientes: restaba lo despachado de una reserva que el servidor ya había descontado | Alta | Mismo cálculo que `DespachoService.validarLineas`, en `pendientes.ts` | `pendientes.test.ts` y recorrido en navegador |

## 6. Pruebas de rendimiento y carga

**Escenario** ([metodología](../../tools/performance/README.md)): backend y PostgreSQL 17 desechables; 1 000 categorías, 10 000 productos, 30 000 existencias y mínimos; cada usuario con sesión propia hace 32 GET sin pausas (2 consultas paginadas y 2 reportes). Equipo: AMD Ryzen 7 7730U (16 hilos), 15 GB RAM, JVM `-Xmx768m` con SerialGC, pool Hikari por defecto. Evidencia completa: [`evidencia/rendimiento-2026-11-28.json`](evidencia/rendimiento-2026-11-28.json) (incluye todas las muestras).

| Usuarios | Solicitudes | Errores | Throughput | Consulta categorías p95 | Consulta productos p95 | Reporte stock bajo p95 | Dashboard p95 |
|---|---|---|---|---|---|---|---|
| 1 | 32 | 0 | 34 req/s | 24 ms | 23 ms | 47 ms | 53 ms |
| 50 | 1 600 | 0 | 200 req/s | 355 ms | 352 ms | 495 ms | 393 ms |
| **200** | **6 400** | **0** | **222 req/s** | **1 414 ms** | **1 434 ms** | **1 562 ms** | **1 489 ms** |

Con 200 usuarios: consultas bajo 2 s en 3 188/3 200 (99,6 %; máx. 2,43 s); reportes bajo 5 s en 3 200/3 200. **Cumple RNF-02, RNF-03 y RNF-04 en este escenario.**

**Limitaciones:** carga de solo lectura, datos sintéticos sin historial de facturas/movimientos, una sola máquina con cliente y servidor juntos. No demuestra disponibilidad (RNF-01) ni rendimiento de escrituras concurrentes masivas.

## 7. Pruebas no ejecutadas y riesgos
- Pruebas de interfaz automatizadas de extremo a extremo con navegador: no forman parte de la suite (las capturas se generaron con Playwright solo como evidencia visual).
- Pruebas en navegadores distintos de Chromium.
- Restauración de respaldos (RNF-16) y TLS: dependen del entorno de producción.

**CI (ejecutado):** el *workflow* de GitHub Actions corre en cada *pull request* y en cada *push* a `main`, `develop` e `integracion`. La ejecución de `main` tras el PR #3 falló; el PR #4 aisló la base de datos de `FacturaApiIT` (D-11) y la [ejecución posterior en `main`](https://github.com/PabloDV101/techsuply-erp/actions/runs/46336166959) (commit `0f12798`, 29/11/2026) terminó correctamente: 331 pruebas unitarias y 233 de integración en el backend, y 23 en el frontend, sin fallos.
