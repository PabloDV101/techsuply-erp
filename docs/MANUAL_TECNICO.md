# Manual técnico — TechSupply Solutions ERP

Guía para instalar, configurar, desplegar, probar, mantener y extender el sistema. La arquitectura se describe en el [SAD](SAD_TechSupply_Solutions.md); los pasos rápidos de desarrollo también están en [Instalación y uso local](INSTALACION_Y_USO_LOCAL.md).

## 1. Requisitos

| Herramienta | Versión verificada | Uso |
|---|---|---|
| Java (JDK) | 21 (OpenJDK 21.0.13) | Backend; Maven se descarga con `./mvnw` |
| Node.js / npm | 22.x / 10.x | Frontend |
| Docker + Docker Compose | Docker con Compose v2 | PostgreSQL local y pruebas de integración (Testcontainers) |
| PostgreSQL | 17 (imagen `postgres:17-alpine`) | Base de datos |
| Navegador | Chromium/Chrome, Firefox o Edge recientes | Interfaz |

## 2. Instalación del ambiente de desarrollo

```bash
git clone https://github.com/PabloDV101/techsuply-erp.git
cd techsuply-erp
cp .env.example .env                 # edita POSTGRES_PASSWORD con una clave local
docker compose --env-file .env -f deploy/docker-compose.yml up -d
cd erp-backend && ./mvnw spring-boot:run     # aplica Flyway V1–V25 al iniciar
# en otra terminal
cd frontend && npm ci && npm run dev         # http://localhost:5173
```

El backend lee de forma **opcional** el `.env` de la raíz (ignorado por Git), por lo que no es necesario exportar la contraseña. Para crear el primer administrador y cargar datos de demostración sigue las secciones 2 y 5 de [Instalación y uso local](INSTALACION_Y_USO_LOCAL.md).

## 3. Configuración (variables de entorno)

| Variable | Valor por defecto | Descripción |
|---|---|---|
| `DB_URL` | `jdbc:postgresql://localhost:5432/${POSTGRES_DB}` | URL JDBC |
| `DB_USERNAME` | `POSTGRES_USER` del `.env`, si no `techsupply` | Usuario de BD |
| `DB_PASSWORD` | `POSTGRES_PASSWORD` del `.env`; **sin valor por defecto en el repositorio** | Contraseña de BD |
| `SERVER_PORT` | `8080` | Puerto HTTP del backend |
| `APP_SECURITY_BOOTSTRAP_ADMIN_ENABLED` | `false` | Crea el primer administrador en una base vacía |
| `APP_SECURITY_BOOTSTRAP_ADMIN_USERNAME` / `_EMAIL` / `_PASSWORD` | — | Datos del administrador inicial (contraseña de 12 a 72 bytes) |
| `POSTGRES_DB` / `POSTGRES_USER` / `POSTGRES_PASSWORD` | ver `.env.example` | Usados por Docker Compose (y como respaldo por el backend) |
| `BACKEND_PROXY_TARGET` | `http://127.0.0.1:8080` | Destino del proxy `/api` de Vite en desarrollo |
| `VITE_API_URL` | vacío (mismo origen) | URL base de la API si el frontend se sirve en otro origen |

Prioridad: variables `DB_*` > valores del `.env` > valores por defecto. Para sobreescrituras privadas de Spring se puede crear `application-local.yaml` (ignorado por Git) y activarlo con `SPRING_PROFILES_ACTIVE=local`.

## 4. Despliegue en producción

Topología recomendada ([diagrama de despliegue](diagramas-renderizados/5-fisica/01-despliegue-produccion.svg)):

```
Usuarios ──HTTPS──▶ Proxy inverso (Nginx/Caddy, TLS)
                     ├── /        → archivos estáticos de frontend/dist
                     └── /api/    → 1..N instancias de erp-backend.jar (red privada)
                                         └── PostgreSQL 17 (red privada, respaldos)
```

1. **Construir artefactos**
   ```bash
   (cd erp-backend && ./mvnw -B verify)            # pruebas + erp-backend/target/erp-backend-0.0.1-SNAPSHOT.jar
   (cd frontend && npm ci && npm test && npm run build)   # frontend/dist/
   ```
2. **Base de datos:** crea una base y un usuario dedicados sin privilegios de superusuario. Flyway migra al iniciar el backend (`clean` está deshabilitado). Configura respaldos (`pg_dump` diario + WAL/PITR si el proveedor lo ofrece) y **prueba una restauración** antes de operar.
3. **Backend:** ejecútalo como servicio (systemd, contenedor o PaaS) con las variables `DB_*` definidas por el gestor de secretos del entorno, nunca en el repositorio:
   ```bash
   java -Xms256m -Xmx768m -jar erp-backend-0.0.1-SNAPSHOT.jar
   ```
   La primera vez activa el bootstrap del administrador y desactívalo después. Salud: `GET /actuator/health` (solo `health` e `info` están expuestos).
4. **Frontend y TLS:** publica `frontend/dist` en el proxy y reenvía `/api/` al backend; con el mismo origen no se requiere CORS. Ejemplo Nginx:
   ```nginx
   server {
     listen 443 ssl; server_name erp.example.com;
     ssl_certificate /etc/ssl/erp.crt; ssl_certificate_key /etc/ssl/erp.key;
     root /srv/techsupply/dist;
     location /api/ { proxy_pass http://127.0.0.1:8080; proxy_set_header Host $host; proxy_set_header X-Forwarded-Proto https; }
     location / { try_files $uri /index.html; }
   }
   ```
5. **Escalado:** el backend no guarda sesión en memoria (tokens en BD), por lo que se pueden añadir instancias detrás del proxy. PostgreSQL sigue siendo punto único de fallo; la disponibilidad de 99,5 % requiere un servicio gestionado con réplica.

> El repositorio no incluye certificados, scripts de respaldo ni configuración de un proveedor concreto; deben definirse para el entorno de destino.

## 5. Documentación de la API REST (OpenAPI)

- Base: `/api/v1`; autenticación `Authorization: Bearer <token>` obtenido en `POST /api/v1/auth/login`.
- Contratos OpenAPI 3 por módulo en [`docs/api/`](api/README.md) (`openapi-*.yaml`); se pueden abrir en <https://editor.swagger.io> o en cualquier visor Swagger.
- Formato de error uniforme: `{"status":409,"code":"CONFLICT","message":"La cotización debe estar aceptada y vigente"}`. Los 4xx devuelven el motivo de negocio; los 5xx y 403 usan mensajes genéricos.
- Ejemplos ejecutables: [`docs/api/ejemplos.http`](api/ejemplos.http).
- Validación de contratos: ver [docs/api/README.md](api/README.md#validación-de-contratos).

## 6. Pruebas y calidad

| Comando | Qué ejecuta |
|---|---|
| `cd erp-backend && ./mvnw verify` | 118 pruebas unitarias (Surefire) + 232 de integración con PostgreSQL en Testcontainers (Failsafe) |
| `cd erp-backend && ./mvnw -Pcoverage verify` | Lo anterior + reportes JaCoCo en `target/site/jacoco-{unit,integration,combined}/index.html` |
| `cd frontend && npm test` | Pruebas Vitest de funciones puras |
| `cd frontend && npm run lint && npm run build` | oxlint + typecheck + build de producción |
| `python3 tools/performance/medir_backend.py --rounds 8 --output /tmp/r.json` | Prueba de carga 1/50/200 usuarios ([README](../tools/performance/README.md)) |

La integración continua (`.github/workflows/ci.yml`) ejecuta el backend con cobertura y el frontend (lint, pruebas, build) en cada *push* y *pull request*. Resultados: [Plan y reporte de pruebas](pruebas/PLAN_Y_REPORTE_PRUEBAS.md).

## 7. Guía de mantenimiento

**Base de datos.** Cada cambio de esquema es una migración nueva `V26__descripcion.sql` en `erp-backend/src/main/resources/db/migration/`. Nunca edites una migración aplicada. Actualiza `database/modelo.dbml` y ejecuta `docs/diagrams/validar-modelo.cjs`. Las entidades JPA deben coincidir (Hibernate valida al arrancar).

**Dependencias.** Actualiza versiones con un PR propio y ejecuta `./mvnw verify` y `npm test && npm run build`. No cambies versiones mayores (Spring Boot, React) sin plan de migración.

**Auditoría y registros.** Consulta eventos en la pantalla *Auditoría* o `GET /api/v1/audit/events`. Los logs no contienen contraseñas ni tokens. Los eventos de auditoría son de solo inserción (trigger).

**Usuarios bloqueados.** Tras 5 contraseñas fallidas la cuenta se bloquea 15 minutos; un administrador puede desactivar/reactivar la cuenta desde *Seguridad*.

**Diagramas.** Las fuentes están en `docs/diagrams/<vista>/*.puml`, organizadas por vista 4+1; al cambiar el código, actualiza el diagrama afectado y regenera las imágenes con los comandos de [docs/diagrams/README.md](diagrams/README.md).

## 8. Guía de extensión

### 8.1 Agregar un módulo (p. ej. RR. HH.)
1. Crea `erp-backend/src/main/java/com/techsupply/erp_backend/<modulo>/{api,application/dto,domain/model,infrastructure/persistence}` siguiendo la [estructura de módulo](diagramas-renderizados/4-desarrollo/03-estructura-modulo.svg).
2. Migración `V26__<modulo>_schema.sql` con tablas, FK, `CHECK` e índices, y los permisos nuevos en `permisos` (lectura y escritura separadas).
3. Entidades con invariantes en métodos (`aprobar()`, `cancelar()`), repositorios Spring Data, servicios con `@Transactional` y `@PreAuthorize("hasAuthority('<PERMISO>')")`, DTO `record` con Bean Validation y controlador delgado.
4. Reutiliza: `PageRequests`/`PageResponse` (búsqueda), `AuditTrail` (agrega acciones a `AuditAction`), `GeneradorFolios` (agrega un valor a `TipoFolio` y su secuencia), `AvisosAprobacion` (avisos), `CalculoImportes` (importes).
5. Contrato `docs/api/openapi-<modulo>.yaml`, prueba `*OpenApiContractTest`, pruebas `*IT` con `PostgresIntegrationSupport` (positivas, negativas, 401/403, concurrencia si aplica).
6. Frontend: `features/<modulo>/` con páginas cargadas por `React.lazy` en `App.tsx`, permisos en `config/contract.ts`, y `CrudPage` para catálogos simples.

### 8.2 Agregar un formato de exportación
Implementa `ReportRenderer` (`formato()`, `contentType()`, `render(filas)`) como `@Component` en `reporteria/application/export/`. `ReportRendererFactory` lo registra automáticamente; no se modifica `ReportExportService`.

### 8.3 Agregar un reporte exportable
Agrega una entrada al mapa de `ReportExportService.registrarFuentes()` que llame al servicio que ya expone el reporte (sus permisos se aplican automáticamente) y documenta el valor de `report` en `openapi-reporteria.yaml`.

### 8.4 Agregar un tipo de documento con folio
Crea la secuencia en una migración (`CREATE SEQUENCE <doc>_folio_seq`) y añade el valor a `TipoFolio` con su prefijo y dígitos; `TipoFolioTest` valida que no se repita la secuencia y que el folio quepa en `varchar(30)`.

## 9. Solución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| `FATAL: password authentication failed` al iniciar | `DB_PASSWORD`/`.env` no coincide con la base | Revisa `POSTGRES_PASSWORD` del `.env` o exporta `DB_PASSWORD` |
| `Schema-validation: missing table` | Base apuntando a otro esquema o migraciones no aplicadas | Verifica `DB_URL`; revisa `flyway_schema_history` |
| Las pruebas `*IT` fallan con error de Docker | Docker no está activo | Inicia Docker; Testcontainers lo requiere |
| La interfaz muestra "No hay conexión con el servidor" | Backend apagado o proxy con otro puerto | Inicia el backend o define `BACKEND_PROXY_TARGET` |
| 401 después de un tiempo | Sesión vencida (2 h) o revocada | Volver a iniciar sesión |
| 403 "Permiso insuficiente" | El rol no tiene el permiso de la acción | Asignar el permiso en *Seguridad → Roles* |
| 409 con mensaje de negocio | Regla de estado (p. ej. orden ya aprobada, existencias insuficientes) | Leer el mensaje: indica la condición que falta |
