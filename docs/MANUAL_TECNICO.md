# Manual técnico — TechSupply Solutions ERP

Referencia técnica completa del sistema: cómo está construido, cómo se configura, cómo se prueba, cómo se despliega y cómo se extiende. El arranque paso a paso en una máquina nueva está en el [README](../README.md#arrancar-el-proyecto-desde-cero). Las razones de cada decisión de arquitectura y los diagramas 4+1 están en el [SAD](SAD_TechSupply_Solutions.md).

Las cifras de este documento se midieron el 16/12/2026 sobre la rama `main`: el código, con conteos en el repositorio; la base, en una base recién migrada.

## Contenido

1. [Visión general y tecnologías](#1-visión-general-y-tecnologías)
2. [Estructura del repositorio](#2-estructura-del-repositorio)
3. [Arquitectura](#3-arquitectura)
4. [Backend](#4-backend)
5. [Seguridad](#5-seguridad)
6. [Base de datos](#6-base-de-datos)
7. [Frontend](#7-frontend)
8. [Instalación y configuración](#8-instalación-y-configuración)
9. [Datos de demostración](#9-datos-de-demostración)
10. [Pruebas e integración continua](#10-pruebas-e-integración-continua)
11. [Solución de problemas](#11-solución-de-problemas)
12. [Despliegue en producción](#12-despliegue-en-producción)
13. [Mantenimiento](#13-mantenimiento)
14. [Extensión](#14-extensión)
15. [Limitaciones conocidas](#15-limitaciones-conocidas)

## 1. Visión general y tecnologías

Aplicación web de tres partes: una interfaz React que se ejecuta en el navegador, una API REST en Java y una base PostgreSQL. La interfaz solo habla con la API; la API es la única que toca la base.

```
Navegador (React)  ──HTTP /api/v1──▶  erp-backend (Spring Boot)  ──JDBC──▶  PostgreSQL 17
 localhost:5173      proxy de Vite      localhost:8080                       localhost:5432 (Docker)
```

| Capa | Tecnología | Versión |
|---|---|---|
| Lenguaje del backend | Java (OpenJDK) | 21 |
| Framework | Spring Boot (Web MVC, Data JPA, Security, Validation, Actuator) | 4.1.1 |
| Persistencia | Hibernate (incluido en Spring Data JPA), `ddl-auto: validate` | — |
| Migraciones | Flyway, con soporte PostgreSQL | El que gestiona Spring Boot |
| Base de datos | PostgreSQL (imagen `postgres:17-alpine`) | 17 |
| Exportación de reportes | Apache PDFBox (PDF), Apache POI (XLSX) y CSV propio | PDFBox 3.0.8 |
| Pruebas del backend | JUnit 5, Spring Boot Test, Testcontainers (PostgreSQL), JaCoCo | — |
| Lenguaje del frontend | TypeScript | 6.0 |
| Interfaz | React · React Router | 19.2 · 7.18 |
| Componentes visuales | Material UI · MUI X Date Pickers · Day.js | 9.5 · 9.19 · 1.11 |
| Datos del servidor | TanStack Query | 5 |
| Formularios | React Hook Form · Zod | 7 · 4 |
| Herramientas del frontend | Vite · Vitest · oxlint | 8.3 · 5.1 · 1.81 |
| Contenedores | Docker con Compose v2 | — |
| Integración continua | GitHub Actions | — |

El backend usa el *wrapper* de Maven (`mvnw`, `mvnw.cmd`): no hace falta instalar Maven. El frontend se instala con `npm ci` a partir de `package-lock.json`. Node 22 es la versión usada en la integración continua.

## 2. Estructura del repositorio

```
techsuply-erp/
├── README.md                     Arranque desde cero y mapa de la documentación
├── AGENTS.md                     Reglas de trabajo para asistentes de código
├── .env.example                  Plantilla del .env local (el .env real no se versiona)
├── .github/workflows/ci.yml      Integración continua: backend y frontend
├── deploy/docker-compose.yml     PostgreSQL 17 para desarrollo
├── erp-backend/                  API REST (Maven)
│   ├── pom.xml
│   └── src/
│       ├── main/java/com/techsupply/erp_backend/   Un paquete por módulo (sección 4)
│       ├── main/resources/application.yaml         Configuración (sin secretos)
│       ├── main/resources/db/migration/            Migraciones Flyway V1–V25
│       └── test/java/...                           Pruebas unitarias (*Test) y de integración (*IT)
├── frontend/                     Interfaz web (npm + Vite)
│   ├── package.json · vite.config.ts · index.html
│   └── src/
│       ├── api/          Cliente HTTP único
│       ├── config/       Rutas de la API y permisos
│       ├── features/     Una carpeta por módulo de negocio
│       ├── layout/       Menú lateral y barra superior
│       └── shared/       Componentes y funciones reutilizables
├── database/
│   ├── demo_seed.sql · demo_datos_prueba.sql · demo_presentacion.sql   Datos de demostración
│   └── modelo.dbml · modelo.dbdiagram                                  Modelo de datos
├── docs/
│   ├── MANUAL_TECNICO.md (este) · SAD · SRS · MATRIZ_TRAZABILIDAD · INSTALACION_Y_USO_LOCAL · PRESENTACION_EJECUTIVA
│   ├── manual-usuario/   MANUAL_USUARIO.md, Manual-de-usuario.pdf y capturas
│   ├── api/              Contratos OpenAPI por módulo, ejemplos y validadores
│   ├── diagrams/         Fuentes PlantUML de las vistas 4+1
│   ├── diagramas-renderizados/   Los 46 diagramas en SVG y PNG
│   ├── pruebas/          Plan y reporte de pruebas, evidencia de carga
│   └── rubrica/          Enunciado y rúbrica del curso
└── tools/performance/    Script de la prueba de carga
```

## 3. Arquitectura

**Monolito modular en capas.** Se despliega un solo programa, dividido por dentro en módulos de negocio que no comparten clases internas. Una operación que toca varios módulos (por ejemplo, recibir mercancía cambia inventario y contabilidad) se guarda en una sola transacción de base de datos. La justificación y las alternativas descartadas están en el SAD, sección de decisiones.

Cada módulo del backend repite la misma estructura de paquetes:

| Paquete | Capa | Contenido | Regla |
|---|---|---|---|
| `api` | Servicios (MVC: controlador) | Controladores REST y manejo de errores propio | Delgados: validan formato y delegan. No contienen reglas de negocio |
| `application` | Aplicación | Servicios con `@Transactional` y `@PreAuthorize`; DTO `record` en `application/dto` | Coordinan el caso de uso; comprueban permisos; nunca exponen entidades JPA |
| `domain` | Dominio | Entidades con invariantes (`aprobar()`, `confirmar()`), enumeraciones de estado y cálculos puros | Las transiciones de estado inválidas se rechazan aquí |
| `infrastructure` | Acceso a datos | Repositorios Spring Data, especificaciones de búsqueda, consultas SQL nativas | Único punto que habla con la base |

El frontend sigue la misma división por módulos (`features/<modulo>`). El diagrama de capas está en `docs/diagramas-renderizados/4-desarrollo/00-capas.svg` y la plantilla de módulo en `4-desarrollo/03-estructura-modulo.svg`.

## 4. Backend

Paquete raíz `com.techsupply.erp_backend`: 331 archivos Java de producción (unas 12 300 líneas), 41 controladores REST y 161 *endpoints*, todos bajo `/api/v1`.

### 4.1 Módulos

| Paquete | Responsabilidad | Ruta base | Clases | Endpoints |
|---|---|---|---|---|
| `security` | Inicio y cierre de sesión, usuarios, roles, permisos, bloqueo por intentos | `/auth`, `/admin` | 38 | 12 |
| `maestros` | Productos, categorías, proveedores, clientes, almacenes y departamentos | `/products`, `/categories`, `/suppliers`, `/customers`, `/warehouses`, `/departments` | 47 | 30 |
| `compras` | Órdenes de compra, aprobación, recepciones y facturas de proveedor | `/purchase-orders`, `/purchase-receipts` | 27 | 20 |
| `inventario` | Existencias, kardex, conteos físicos, ajustes, mínimos y alertas | `/inventory/...` | 40 | 16 |
| `ventas` | Cotizaciones, pedidos con reserva, despachos y facturas comerciales | `/sales/...` | 45 | 20 |
| `contabilidad` | Plan de cuentas, periodos, asientos, CxC, cobros, CxP, pagos, integraciones y estados financieros | `/accounting/...` | 77 | 46 |
| `reporteria` | Panel, informes analíticos y exportación CSV, XLSX y PDF | `/reports/...` | 19 | 14 |
| `audit` | Registro y consulta de auditoría | `/audit/events` | 15 | 1 |
| `notifications` | Avisos internos (aprobaciones pendientes) | `/notifications` | 12 | 2 |
| `common` | Piezas compartidas: errores, paginación, folios, cálculo de importes, fechas | — | 10 | — |

La lista completa de rutas, parámetros, permisos y respuestas está en los contratos OpenAPI de [`docs/api/`](api/README.md).

### 4.2 Componentes compartidos

| Componente | Dónde | Qué ofrece |
|---|---|---|
| `ApiError` y `GlobalApiExceptionHandler` | `common/api` | Formato único de error (sección 4.4) |
| `PageRequests` y `PageResponse` | `common/api` | Paginación y ordenamiento validados; respuesta `content`, `page`, `size`, `totalElements`, `totalPages` |
| `GeneradorFolios` y `TipoFolio` | `common` | Folios de 12 tipos de documento a partir de secuencias de PostgreSQL |
| `CalculoImportes` | `common/domain` | Subtotal, descuento, impuesto y total por renglón; función pura usada por órdenes, cotizaciones, pedidos y facturas |
| `FechaNegocio` | `common/domain` | Fecha de negocio en la zona horaria de la empresa |
| `AuditTrail` | `audit/application` | Interfaz para registrar acciones; los módulos no conocen su implementación |
| `NotificationPublisher` y `AvisosAprobacion` | `notifications`, `security` | Avisos a quienes tienen el permiso de aprobar |
| `AuthenticatedUserProvider` | `security/application` | Quién hace la operación, sin depender de Spring Security |
| `ReportRenderer` y `ReportRendererFactory` | `reporteria/application/export` | Un generador por formato de exportación (Factory + Strategy) |

### 4.3 Reglas transversales

- **Transacciones.** Cada operación que cambia datos es un método `@Transactional` de un servicio. Por ejemplo, confirmar una recepción sube existencias, escribe el kardex, recalcula el costo promedio, crea el asiento, cambia el estado de la orden y audita, todo en una transacción. Si algo falla, no queda nada a medias.
- **Concurrencia.** Las operaciones que tocan existencias bloquean las filas con `SELECT ... FOR UPDATE` y recorren los productos ordenados por su identificador, para evitar interbloqueos. Así dos pedidos simultáneos no reservan la misma pieza.
- **Idempotencia.** Las altas de recepciones, cotizaciones, pedidos, despachos, facturas, ajustes, asientos y cobros llevan `claveIdempotencia`. Si la misma clave llega dos veces, se devuelve el documento original en lugar de crear otro.
- **Estados.** Las transiciones (borrador → pendiente → aprobada → enviada…) se validan en la entidad. Una transición inválida responde 409 con el motivo.
- **Segregación de funciones.** Quien crea una orden de compra o un ajuste no puede aprobarlo.
- **Contabilidad automática.** Recepciones, despachos, ajustes, cobros y pagos generan su asiento en la misma transacción. Las cuentas se toman de la configuración contable por concepto.
- **Factura de venta con bandeja de salida (*outbox*).** La factura se emite aunque contabilidad no esté lista y queda pendiente. *Contabilidad → Integraciones* la procesa y crea el asiento y la cuenta por cobrar. Un fallo se puede reintentar sin duplicar.
- **Folios.** Se obtienen de secuencias de PostgreSQL. Si una transacción falla, su número se pierde: puede haber huecos, pero nunca duplicados.

### 4.4 Errores

Todas las respuestas de error tienen el mismo formato:

```json
{"status":409,"code":"CONFLICT","message":"La cotización debe estar aceptada y vigente"}
```

| Código | Cuándo | Mensaje |
|---|---|---|
| 400 | Formato o validación de campos | Indica el campo |
| 401 | Sin sesión, sesión vencida o revocada | Genérico, con `WWW-Authenticate: Bearer` |
| 403 | Falta el permiso | Genérico; el intento queda en la auditoría |
| 404 | No existe el recurso | — |
| 409 | Regla de negocio o restricción de la base | El motivo de negocio |
| 5xx | Error interno | Genérico, sin detalles internos |

## 5. Seguridad

| Medida | Implementación |
|---|---|
| Contraseñas | BCrypt con costo 12 (`SecurityConfig`). Deben tener de 12 a 72 bytes UTF-8 |
| Sesión | Pase opaco aleatorio de 32 bytes (`OpaqueTokenService`). En la base se guarda solo su SHA-256. Dura 2 horas y se envía como `Authorization: Bearer <token>` |
| Revocación | Cerrar sesión, desactivar al usuario o cambiar sus roles invalida sus sesiones al instante |
| Bloqueo | 5 intentos fallidos bloquean la cuenta 15 minutos. El mensaje es el mismo con contraseña errónea o con cuenta bloqueada, para no revelar cuál ocurrió |
| Autorización | 77 permisos de módulo y acción, agrupados en roles. Se comprueban en cada servicio con `@PreAuthorize`, no solo en la pantalla |
| Rutas públicas | Solo `POST /api/v1/auth/login` y `GET /actuator/health`. Actuator expone únicamente `health` e `info` |
| Sin estado en el servidor | No hay sesión HTTP ni CSRF: cada petición trae su pase. Por eso se pueden levantar varias instancias del backend |
| Auditoría | Inicios de sesión (exitosos y negados), cambios de usuarios y roles, operaciones de negocio y accesos denegados. La tabla solo admite inserciones |
| Primer administrador | `AdminBootstrapRunner`, activado solo con `APP_SECURITY_BOOTSTRAP_ADMIN_ENABLED=true`. Crea el usuario si no existe ese nombre ni ese correo, con el rol `ADMINISTRADOR` |
| Secretos | El repositorio no contiene contraseñas: la base usa el `.env` local (ignorado por Git) y el administrador se crea con variables de entorno |

El navegador guarda el pase en `localStorage`. Por eso las pestañas de un mismo navegador comparten sesión. Para producción, una cookie `HttpOnly` reduciría el riesgo de que un script malicioso lo lea.

## 6. Base de datos

### 6.1 Cifras

| Elemento | Cantidad |
|---|---|
| Tablas de negocio | 56 (más `flyway_schema_history`) |
| Claves foráneas | 129 |
| Restricciones `CHECK` | 219 |
| Índices secundarios (sin contar claves primarias ni únicas) | 58 |
| Disparadores (*triggers*) | 47 |
| Migraciones | 25 (V1–V25) |

### 6.2 Migraciones

Están en `erp-backend/src/main/resources/db/migration/`. Flyway las aplica al arrancar el backend y Hibernate valida que las entidades coincidan con el esquema; si no coinciden, el backend no arranca. `clean` está deshabilitado.

| Versión | Contenido |
|---|---|
| V1–V2 | Seguridad: usuarios, roles, permisos, sesiones y catálogo de permisos |
| V3 | Categorías de producto |
| V4 | Eventos de auditoría (solo inserción) |
| V5 | Notificaciones internas |
| V6 | Catálogos maestros y órdenes de compra |
| V7–V8 | Recepciones, existencias y kardex; precisión del costo |
| V9–V10 | Conteos y ajustes; protección del historial de inventario |
| V11–V13 | Ventas: cotizaciones, pedidos, despachos, cancelaciones y facturas comerciales |
| V14–V16 | Contabilidad: cuentas, periodos, asientos, ciclo de borrador y permiso del mayor |
| V17–V19 | Integración de facturas de venta, CxC, cobros y aplicaciones |
| V20 | Integración contable de inventario |
| V21–V23 | Facturas de proveedor, CxP, pagos y sus controles |
| V24 | Clasificación del flujo de efectivo |
| V25 | Políticas de reportería |

### 6.3 Diseño

- **Tercera forma normal**, con una excepción deliberada: los totales de los documentos se guardan, porque una factura debe conservar el importe con el que se emitió.
- **Cabecera y detalle** en todos los documentos (orden y renglones, pedido y renglones…).
- **Dinero** en `numeric` con decimales exactos, nunca en coma flotante.
- **Nada se borra.** Los catálogos se desactivan y los documentos se cancelan, con motivo.

### 6.4 Reglas que vigila la propia base

Además de las validaciones del backend, la base rechaza por sí misma:

- Editar o borrar movimientos de inventario y eventos de auditoría (solo inserción).
- Modificar un asiento contabilizado o registrar en un periodo cerrado.
- Confirmar una recepción, un despacho o un ajuste sin su asiento contable.
- Aplicar a una factura más dinero del que se debe.
- Periodos contables que se encimen (restricción de exclusión con `btree_gist`).

El modelo completo está en [`database/modelo.dbml`](../database/modelo.dbml) y los diagramas de clases por módulo en `docs/diagramas-renderizados/2-logica/`.

## 7. Frontend

Aplicación de una sola página (SPA) en `frontend/`. Las pantallas de cada módulo se cargan cuando se abren (`React.lazy`, 24 rutas), lo que redujo la descarga inicial de 1,095 a 471 kB.

| Carpeta o archivo | Contenido |
|---|---|
| `src/main.tsx`, `src/App.tsx` | Arranque, proveedores (tema, datos, sesión, fechas en español) y rutas |
| `src/api/http.ts` | Único cliente HTTP (Axios): agrega el pase de sesión y, ante un 401, cierra la sesión y regresa al acceso |
| `src/config/contract.ts` | Rutas de la API y nombres de permisos en un solo lugar |
| `src/features/auth/` | Inicio de sesión, contexto de sesión, rutas protegidas y `PermissionGate` |
| `src/layout/AppLayout.tsx` | Menú lateral armado según los permisos del usuario |
| `src/features/<modulo>/` | Pantallas de cada módulo |
| `src/shared/` | Piezas reutilizables (tabla siguiente) |

| Pieza | Para qué |
|---|---|
| `CrudPage` | Pantalla completa de catálogo (listar, buscar, crear, editar, desactivar) a partir de una descripción de campos y columnas. La usan los seis catálogos |
| `DataTable` | Tabla con paginación del servidor, carga y mensaje de vacío |
| `LineasForm` y `lineas.ts` | Renglones de productos con cálculo de importes (órdenes y cotizaciones) |
| `CampoFecha` y `fechas.ts` | Fechas siempre en dd/mm/aaaa en pantalla y en ISO hacia la API |
| `EstadoChip` y `estados.ts` | Etiqueta de color por estado de documento |
| `ConfirmDialog` | Confirmación antes de una acción importante |
| `Notify` | Avisos de éxito y error |
| `useDebounced` | Espera 300 ms tras la última tecla antes de buscar |
| `format.ts`, `api.ts`, `selects.tsx`, `useStock.ts` | Formato de números y fechas, normalización de páginas, listas desplegables y existencias |

En desarrollo, Vite reenvía `/api` al backend (`vite.config.ts`). En producción, la interfaz se compila a archivos estáticos (`npm run build` → `frontend/dist/`) y se sirve desde el mismo dominio que la API.

## 8. Instalación y configuración

Los pasos para una máquina nueva, incluido el primer administrador, están en el [README](../README.md#arrancar-el-proyecto-desde-cero). Resumen:

```bash
cp .env.example .env                                              # cambia POSTGRES_PASSWORD
docker compose --env-file .env -f deploy/docker-compose.yml up -d
cd erp-backend && ./mvnw spring-boot:run                          # con las variables de bootstrap la primera vez
cd frontend && npm ci && npm run dev                              # http://localhost:5173
```

### 8.1 Variables

| Variable | Por defecto | Descripción |
|---|---|---|
| `POSTGRES_DB` / `POSTGRES_USER` / `POSTGRES_PASSWORD` | Ver `.env.example`; la contraseña no tiene valor por defecto | Las usa Docker Compose para crear la base y el backend para conectarse |
| `DB_URL` | `jdbc:postgresql://localhost:5432/${POSTGRES_DB}` | URL JDBC; tiene prioridad sobre el `.env` |
| `DB_USERNAME` / `DB_PASSWORD` | Los del `.env` | Credenciales de la base; tienen prioridad sobre el `.env` |
| `SERVER_PORT` | `8080` | Puerto del backend |
| `APP_SECURITY_BOOTSTRAP_ADMIN_ENABLED` | `false` | `true` crea el primer administrador al arrancar |
| `APP_SECURITY_BOOTSTRAP_ADMIN_USERNAME` / `_EMAIL` / `_PASSWORD` | — | Datos de ese administrador; contraseña de 12 a 72 bytes |
| `BACKEND_PROXY_TARGET` | `http://127.0.0.1:8080` | A dónde reenvía Vite las peticiones `/api` en desarrollo |
| `VITE_API_URL` | Vacío (mismo origen) | URL base de la API si la interfaz se sirve desde otro origen |

El backend lee el `.env` de `erp-backend/` o de la raíz (`spring.config.import` en `application.yaml`), así que no hace falta exportar la contraseña. Prioridad: variables `DB_*` > `.env` > valores por defecto. Para ajustes privados de Spring se puede crear `application-local.yaml` (ignorado por Git) y activarlo con `SPRING_PROFILES_ACTIVE=local`.

`POSTGRES_PORT` aparece en `.env.example`, pero `deploy/docker-compose.yml` publica siempre el puerto 5432.

## 9. Datos de demostración

Tres scripts en `database/`, que deben ejecutarse en este orden y después de crear el primer administrador:

| Script | Requiere | Carga | Repetible |
|---|---|---|---|
| `demo_seed.sql` | Esquema V25 y un administrador activo | Catálogos `DEMO`, plan de cuentas, configuración contable y un periodo para hoy si no hay ninguno | Sí: solo agrega lo que falta |
| `demo_datos_prueba.sql` | El anterior | Unos cinco meses de compras y ventas completas, periodos mensuales, mínimos y documentos en todos los estados. Al final comprueba que el kardex y los asientos cuadren | Sí: la historia se carga una sola vez |
| `demo_presentacion.sql` | Los dos anteriores | Periodos del mes y del siguiente, seis roles y seis cuentas `*.demo`, tres juegos de artículos sin existencias (A, B y P), datos de cobros, pagos y flujo de efectivo | Sí |

`demo_presentacion.sql` toma la contraseña de las cuentas de la variable `DEMO_CLAVE` (`\getenv` de psql). Sin ella carga los datos, pero no crea ni cambia cuentas. Usa `pgcrypto` solo durante el script y lo retira si no estaba instalado. Por usar comandos propios de psql, se ejecuta con `psql` y no desde clientes gráficos como pgAdmin o DBeaver. Los comandos exactos están en el README, paso 6, y el detalle de cada script en [Instalación y uso local](INSTALACION_Y_USO_LOCAL.md).

Ninguno genera eventos de auditoría: la auditoría registra solo acciones reales de usuarios.

## 10. Pruebas e integración continua

| Comando | Qué ejecuta | Resultado del 14/12/2026 |
|---|---|---|
| `cd erp-backend && ./mvnw verify` | 331 pruebas unitarias (Surefire, `*Test`) y 234 de integración (Failsafe, `*IT`) con PostgreSQL real en Testcontainers | 565 aprobadas, 0 fallos |
| `cd erp-backend && ./mvnw -Pcoverage verify` | Lo anterior y los reportes JaCoCo en `target/site/jacoco-{unit,integration,combined}/` | 96.7 % de líneas con todas las pruebas; 45.9 % solo con unitarias |
| `cd frontend && npm test` | 29 pruebas Vitest de funciones (fechas, importes, permisos, estados, cliente HTTP, despachos) | 29 aprobadas |
| `cd frontend && npm run lint && npm run build` | oxlint, revisión de tipos y compilación de producción | Sin errores |
| Validadores de `docs/api/` ([instrucciones](api/README.md#validación-de-contratos)) | Estructura y ejemplos de los contratos OpenAPI | 9 contratos válidos |
| `python3 tools/performance/medir_backend.py` | Prueba de carga con 1, 50 y 200 usuarios ([README](../tools/performance/README.md)) | 200 usuarios: 0 errores, p95 < 1.6 s |

Las pruebas de integración requieren Docker encendido. Cada una crea su propia base desechable; ninguna toca la base de desarrollo. 31 clases de prueba comparan los controladores con los contratos OpenAPI.

**Integración continua.** `.github/workflows/ci.yml` corre en cada *push* y *pull request*: el backend con `./mvnw -B -Pcoverage verify` (Java 21) y publica los reportes; el frontend con `npm ci`, `npm run lint`, `npm test` y `npm run build` (Node 22). El detalle de casos, defectos encontrados y prueba de carga está en el [plan y reporte de pruebas](pruebas/PLAN_Y_REPORTE_PRUEBAS.md).

## 11. Solución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| `required variable POSTGRES_PASSWORD is missing` | No hay `.env` en la raíz o el comando se ejecutó desde otra carpeta | Crea el `.env` (README, paso 2) y ejecuta Compose desde la raíz |
| `port is already allocated` al levantar la base | Otro PostgreSQL usa el puerto 5432 | Apágalo |
| `FATAL: password authentication failed` | La contraseña del `.env` no es la que tenía la base al crearse | Restablece la original o recrea la base con `down -v` |
| `Connection refused` al arrancar el backend | La base está apagada | `docker compose ... up -d` |
| `Schema-validation: missing table` | El backend apunta a otra base o las migraciones no se aplicaron | Revisa `DB_URL` y la tabla `flyway_schema_history` |
| `release version 21 not supported` | Maven usa un JDK distinto de 21 | Define `JAVA_HOME` con el JDK 21 |
| Las pruebas `*IT` fallan con error de Docker | Docker apagado | Enciéndelo: Testcontainers lo necesita |
| "No hay conexión con el servidor" en la interfaz | Backend apagado o en otro puerto | Arráncalo o define `BACKEND_PROXY_TARGET` |
| "Credenciales inválidas o cuenta no disponible" con la contraseña correcta | Cuenta bloqueada por 5 intentos | Espera 15 minutos; las `*.demo` se desbloquean repitiendo `demo_presentacion.sql` con `DEMO_CLAVE` |
| No hay ningún administrador o se perdió su contraseña | — | Arranca con las variables de bootstrap y un usuario y correo nuevos |
| Se vuelve a la pantalla de acceso | Sesión vencida (2 h), revocada, o se entró con otro usuario en el mismo navegador | Volver a entrar; usar otro navegador o perfil para otra cuenta |
| 403 "Permiso insuficiente" | El rol no tiene ese permiso | Asignarlo en *Seguridad → Roles* |
| 409 al recibir, despachar, cobrar o pagar | No hay periodo contable abierto para la fecha o falta configuración contable | Crear el periodo o completar *Contabilidad → Configuración* |
| `demo_presentacion.sql` falla en pgAdmin o DBeaver | Usa comandos propios de psql | Ejecútalo con `psql` (README, paso 6) |

## 12. Despliegue en producción

No forma parte del alcance del prototipo: está diseñado, no instalado. Topología recomendada ([diagrama](diagramas-renderizados/5-fisica/01-despliegue-produccion.svg)):

```
Usuarios ──HTTPS──▶ Proxy inverso (Nginx o Caddy, TLS)
                     ├── /        → archivos estáticos de frontend/dist
                     └── /api/    → 1..N instancias de erp-backend.jar (red privada)
                                         └── PostgreSQL 17 (red privada, respaldos)
```

1. **Construir:**
   ```bash
   (cd erp-backend && ./mvnw -B verify)                    # genera target/erp-backend-0.0.1-SNAPSHOT.jar
   (cd frontend && npm ci && npm test && npm run build)    # genera frontend/dist/
   ```
2. **Base de datos:** base y usuario dedicados, sin privilegios de superusuario. Respaldos diarios (`pg_dump` y, si el proveedor lo ofrece, recuperación a un punto en el tiempo). Prueben una restauración antes de operar.
3. **Backend:** como servicio (systemd, contenedor o plataforma administrada), con las variables `DB_*` desde el gestor de secretos del entorno:
   ```bash
   java -Xms256m -Xmx768m -jar erp-backend-0.0.1-SNAPSHOT.jar
   ```
   La primera vez, con las variables de bootstrap; después, sin ellas. Salud: `GET /actuator/health`.
4. **Interfaz y TLS:** publicar `frontend/dist` en el proxy y reenviar `/api/` al backend. Con el mismo dominio no hace falta CORS:
   ```nginx
   server {
     listen 443 ssl; server_name erp.example.com;
     ssl_certificate /etc/ssl/erp.crt; ssl_certificate_key /etc/ssl/erp.key;
     root /srv/techsupply/dist;
     location /api/ { proxy_pass http://127.0.0.1:8080; proxy_set_header Host $host; proxy_set_header X-Forwarded-Proto https; }
     location / { try_files $uri /index.html; }
   }
   ```
5. **Escalado:** el backend no guarda sesión en memoria, así que admite varias instancias detrás del proxy. PostgreSQL sigue siendo punto único de falla: la meta de 99.5 % de disponibilidad requiere un servicio administrado con réplica.

El repositorio no incluye certificados, scripts de respaldo ni configuración de un proveedor concreto.

## 13. Mantenimiento

- **Esquema:** cada cambio es una migración nueva (`V26__descripcion.sql`). Nunca se edita una migración ya aplicada. Actualicen también las entidades JPA, `database/modelo.dbml` (validación: `node docs/diagrams/validar-modelo.cjs`) y el diagrama afectado.
- **Dependencias:** cada actualización en un *pull request* propio, con `./mvnw verify` y `npm test && npm run build`. No cambien versiones mayores (Spring Boot, React) sin un plan de migración.
- **Respaldos locales:** `docker exec techsupply-postgres pg_dump -Fc -U techsupply -d techsupply_dev > respaldo.dump`. Para restaurar, con el backend apagado: `docker exec -i techsupply-postgres pg_restore --clean --if-exists --single-transaction --no-owner -U techsupply -d techsupply_dev < respaldo.dump` (reemplaza todo el contenido).
- **Auditoría:** pantalla *Auditoría* o `GET /api/v1/audit/events`. Los registros no contienen contraseñas ni pases.
- **Usuarios:** un administrador crea, desactiva y cambia roles desde *Seguridad*. Cambiar roles o desactivar revoca las sesiones activas.
- **Periodos contables:** créenlos antes de que empiece el mes; sin periodo abierto no se puede recibir, despachar, cobrar ni pagar. Cerrar un periodo es definitivo.
- **Diagramas:** fuentes en `docs/diagrams/<vista>/*.puml`; se regeneran con los comandos de [docs/diagrams/README.md](diagrams/README.md).

## 14. Extensión

### 14.1 Agregar un módulo (por ejemplo, recursos humanos)

1. Crear `erp-backend/src/main/java/com/techsupply/erp_backend/<modulo>/{api,application/dto,domain/model,infrastructure/persistence}`, como los demás módulos.
2. Migración `V26__<modulo>_schema.sql` con tablas, claves foráneas, `CHECK` e índices, y los permisos nuevos en `permisos` (lectura y escritura separados).
3. Entidades con sus invariantes, repositorios Spring Data, servicios con `@Transactional` y `@PreAuthorize("hasAuthority('<PERMISO>')")`, DTO `record` con Bean Validation y un controlador delgado.
4. Reutilizar `PageRequests`/`PageResponse`, `AuditTrail` (agregar acciones a `AuditAction`), `GeneradorFolios` (agregar un valor a `TipoFolio` y su secuencia), `AvisosAprobacion` y `CalculoImportes`.
5. Contrato `docs/api/openapi-<modulo>.yaml`, su `*OpenApiContractTest` y pruebas `*IT` con `PostgresIntegrationSupport`: casos válidos, inválidos, 401, 403 y concurrencia si aplica.
6. Frontend: `src/features/<modulo>/`, rutas con `React.lazy` en `App.tsx`, permisos y rutas en `config/contract.ts`, entrada en el menú y `CrudPage` para catálogos simples.

### 14.2 Agregar un formato de exportación

Implementar `ReportRenderer` (`formato()`, `contentType()`, `render(filas)`) como `@Component` en `reporteria/application/export/`. `ReportRendererFactory` lo registra solo; `ReportExportService` no se modifica.

### 14.3 Agregar un reporte exportable

Agregar una entrada al mapa de `ReportExportService.registrarFuentes()` que llame al servicio que ya calcula el reporte (sus permisos se aplican igual) y documentar el valor de `report` en `openapi-reporteria.yaml`.

### 14.4 Agregar un tipo de documento con folio

Crear la secuencia en una migración (`CREATE SEQUENCE <doc>_folio_seq`) y agregar el valor a `TipoFolio` con su prefijo y número de dígitos. `TipoFolioTest` comprueba que no se repita la secuencia y que el folio quepa en la columna.

### 14.5 Reemplazar una pieza por la de otro proyecto

Los módulos dependen de interfaces (`AuditTrail`, `NotificationPublisher`, `ReportRenderer`, `AuthenticatedUserProvider`). Se escribe un adaptador que implemente la interfaz y llame a la pieza nueva, se registra como `@Component` en lugar del anterior y se ejecutan las pruebas. Un servicio externo no participa en la transacción de la base: si falla después de guardar, hay que reintentar, como hace la bandeja de facturas.

## 15. Limitaciones conocidas

- **No implementado:** recursos humanos y nómina, requisiciones de compra, devoluciones a proveedor, validación del crédito del cliente al vender, portal de clientes, factura fiscal (CFDI), avisos por correo y códigos de barras.
- **Interfaz:** no hay pantalla para cambiar la propia contraseña; las órdenes de compra no se editan ni se cancelan desde la pantalla; un cobro interrumpido entre registrar y aplicar no se retoma desde la pantalla; el botón *Exportar* del libro mayor descarga el balance de prueba; algunos informes muestran encabezados en inglés e identificadores numéricos.
- **Operación:** TLS, respaldos automáticos, monitoreo y alta disponibilidad están descritos (sección 12), no configurados.
- **Pruebas:** la cobertura solo con pruebas unitarias es 45.9 %, por debajo del 70 % de la rúbrica; la lógica transaccional se prueba con integración sobre PostgreSQL real. La prueba de carga midió consultas, no escrituras masivas simultáneas.
