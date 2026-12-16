# TechSupply Solutions ERP

[![CI](https://github.com/PabloDV101/techsuply-erp/actions/workflows/ci.yml/badge.svg)](https://github.com/PabloDV101/techsuply-erp/actions/workflows/ci.yml)

ERP web para una distribuidora de componentes electrónicos y suministros de TI. Es un **prototipo funcional**: compras, inventario, ventas y contabilidad operan de principio a fin sobre una base de datos real, con seguridad por permisos y auditoría.

| Parte | Tecnología | Carpeta |
|---|---|---|
| Interfaz web | React 19, TypeScript, Vite 8, Material UI | `frontend/` |
| API REST | Java 21, Spring Boot 4.1.1, Spring Security, Spring Data JPA | `erp-backend/` |
| Base de datos | PostgreSQL 17 en Docker, esquema con Flyway (V1–V25) | `deploy/`, `erp-backend/src/main/resources/db/migration/` |
| Datos de demostración | Scripts SQL | `database/` |

Módulos: seguridad y auditoría, catálogos, compras, inventario, ventas, contabilidad (con cuentas por cobrar y por pagar) y reportería. No están implementados recursos humanos, nómina, crédito operativo ni facturación fiscal (CFDI).

---

## Arrancar el proyecto desde cero

Estos pasos dejan el sistema funcionando en tu computadora con una base vacía y un primer usuario administrador. Se comprobaron el 16/12/2026 en Linux, con un clon nuevo del repositorio y una base recién creada. Los comandos de Windows (PowerShell) son equivalentes, pero no se probaron.

### Paso 0. Instala las herramientas

| Herramienta | Versión | Para comprobarla |
|---|---|---|
| Git | Cualquiera reciente | `git --version` |
| Java (JDK) | **21** | `java -version` debe decir `21` |
| Node.js y npm | Node **22** (npm 10) | `node -v` y `npm -v` |
| Docker con Docker Compose v2 | Docker Desktop o Docker Engine | `docker compose version` |

Maven no hace falta: el proyecto trae su propio `mvnw`. Docker debe estar **encendido** antes de seguir.

El puerto **5432** debe estar libre. Si ya tienes PostgreSQL instalado y encendido en tu equipo, apágalo mientras usas el proyecto.

### Paso 1. Descarga el código

```bash
git clone https://github.com/PabloDV101/techsuply-erp.git
cd techsuply-erp
```

Si ya lo tenías, actualízalo con `git switch main` y `git pull`.

### Paso 2. Crea el archivo `.env` con la contraseña de la base

```bash
cp .env.example .env              # Windows: Copy-Item .env.example .env
```

Abre `.env` y cambia `CAMBIAR_POR_UNA_CLAVE_LOCAL` por una contraseña inventada para tu base local. Deja los demás valores como están:

```dotenv
POSTGRES_DB=techsupply_dev
POSTGRES_USER=techsupply
POSTGRES_PASSWORD=una-clave-solo-para-tu-equipo
```

Git ignora este archivo: nunca se sube al repositorio. El backend lo lee solo, así que no tienes que escribir la contraseña en ningún otro lado.

### Paso 3. Enciende la base de datos

```bash
docker compose --env-file .env -f deploy/docker-compose.yml up -d
docker ps --filter name=techsupply-postgres
```

**Debe aparecer** el contenedor `techsupply-postgres` con estado `Up` y, a los pocos segundos, `(healthy)`. Los datos quedan en el volumen `techsupply_postgres_data` y sobreviven a reinicios.

### Paso 4. Arranca el backend creando el primer usuario

La base empieza **sin usuarios**. El primero se crea al arrancar el backend con cuatro variables. Elige tu usuario, tu correo y una contraseña de **12 a 72 caracteres**.

Linux o macOS (bash o zsh), en una terminal nueva:

```bash
cd erp-backend
export APP_SECURITY_BOOTSTRAP_ADMIN_ENABLED=true
export APP_SECURITY_BOOTSTRAP_ADMIN_USERNAME=admin
export APP_SECURITY_BOOTSTRAP_ADMIN_EMAIL=admin@ejemplo.com
read -rs APP_SECURITY_BOOTSTRAP_ADMIN_PASSWORD && export APP_SECURITY_BOOTSTRAP_ADMIN_PASSWORD
./mvnw spring-boot:run
```

La línea de `read` espera a que escribas la contraseña y pulses Enter; no se ve al escribirla y no queda en el historial.

Windows (PowerShell), en una terminal nueva:

```powershell
cd erp-backend
$env:APP_SECURITY_BOOTSTRAP_ADMIN_ENABLED = "true"
$env:APP_SECURITY_BOOTSTRAP_ADMIN_USERNAME = "admin"
$env:APP_SECURITY_BOOTSTRAP_ADMIN_EMAIL = "admin@ejemplo.com"
$env:APP_SECURITY_BOOTSTRAP_ADMIN_PASSWORD = Read-Host "Contraseña del administrador"
.\mvnw.cmd spring-boot:run
```

La primera vez tarda unos minutos porque descarga Maven y las dependencias. **Debe pasar:**

- En el registro aparece `Successfully applied 25 migrations` (Flyway creó las 56 tablas).
- Después, `Started ErpBackendApplication`.
- Y el aviso `Se creó la cuenta administradora inicial 'admin'`.
- `http://localhost:8080/actuator/health` responde `{"status":"UP"...}`.

**Después, apaga el backend (Ctrl+C) y vuelve a arrancarlo sin esas variables**, en una terminal nueva o tras quitarlas:

```bash
unset APP_SECURITY_BOOTSTRAP_ADMIN_ENABLED APP_SECURITY_BOOTSTRAP_ADMIN_USERNAME APP_SECURITY_BOOTSTRAP_ADMIN_EMAIL APP_SECURITY_BOOTSTRAP_ADMIN_PASSWORD
./mvnw spring-boot:run
```

En PowerShell: `Remove-Item Env:APP_SECURITY_BOOTSTRAP_ADMIN_*` y `.\mvnw.cmd spring-boot:run`.

Si las dejaras puestas no pasaría nada grave: el usuario ya existe y el backend solo muestra un aviso. Pero la contraseña seguiría en una variable de la terminal. Deja esta terminal abierta: el backend debe seguir encendido.

### Paso 5. Arranca la interfaz

En **otra** terminal:

```bash
cd frontend
npm ci
npm run dev
```

**Debe aparecer** `Local: http://localhost:5173/`. Ábrelo en el navegador y entra con el usuario y la contraseña del paso 4. Verás el Panel y, en el menú, todos los módulos, porque el administrador tiene todos los permisos.

Con esto el sistema está listo, pero vacío. Para crear más usuarios, ve a **Sistema → Seguridad** (manual de usuario, sección 10.1).

### Paso 6 (opcional). Carga los datos de demostración

Hazlo después de crear el primer administrador, con la base encendida. Los scripts se copian al contenedor y se ejecutan ahí, así funciona igual en Linux, macOS y Windows:

```bash
docker cp database/. techsupply-postgres:/tmp/datos/
docker exec techsupply-postgres psql -U techsupply -d techsupply_dev -v ON_ERROR_STOP=1 -f /tmp/datos/demo_seed.sql
docker exec techsupply-postgres psql -U techsupply -d techsupply_dev -v ON_ERROR_STOP=1 -f /tmp/datos/demo_datos_prueba.sql
```

| Script | Qué agrega |
|---|---|
| `demo_seed.sql` | Catálogos (productos, proveedores, clientes, almacenes), plan de cuentas y configuración contable |
| `demo_datos_prueba.sql` | Unos cinco meses de historia: unas 20 compras y 20 ventas completas, con existencias, asientos y cuentas por cobrar |
| `demo_presentacion.sql` | Seis cuentas por puesto, periodos del mes y tres juegos de artículos para recorrer el sistema (ver abajo) |

Para las **seis cuentas de prueba** (`compras.demo`, `gerencia.demo`, `almacen.demo`, `ventas.demo`, `contabilidad.demo` y `auditoria.demo`), primero define su contraseña en una variable y luego ejecuta el tercer script:

```bash
read -rs DEMO_CLAVE && export DEMO_CLAVE          # Windows: $env:DEMO_CLAVE = Read-Host "Contraseña"
docker exec -e DEMO_CLAVE techsupply-postgres psql -U techsupply -d techsupply_dev -v ON_ERROR_STOP=1 -f /tmp/datos/demo_presentacion.sql
unset DEMO_CLAVE                                  # Windows: Remove-Item Env:DEMO_CLAVE
docker exec techsupply-postgres rm -rf /tmp/datos
```

**Debe pasar:** cada script termina sin `ERROR` y el último muestra una tabla con las seis cuentas activas. Las seis comparten la contraseña que escribiste. Ninguna es administradora.

Los tres scripts se pueden repetir sin duplicar datos y, si algo falla, no guardan nada. Ejecutar otra vez `demo_presentacion.sql` con `DEMO_CLAVE` cambia la contraseña de las seis cuentas y las desbloquea. Úsalos solo en bases locales o de prueba. Si usas una base con otro nombre o usuario, cambia `techsupply_dev` y `techsupply` en los comandos.

### Uso diario

| Para | Haz |
|---|---|
| Encender todo | Paso 3 (`docker compose ... up -d`), después `./mvnw spring-boot:run` en `erp-backend` y `npm run dev` en `frontend` |
| Apagar | Ctrl+C en las dos terminales y `docker compose --env-file .env -f deploy/docker-compose.yml stop` |
| Respaldar la base | `docker exec techsupply-postgres pg_dump -Fc -U techsupply -d techsupply_dev > respaldo.dump` (guárdalo fuera del repositorio) |
| Empezar de cero | `docker compose --env-file .env -f deploy/docker-compose.yml down -v` **borra la base completa**; luego repite desde el paso 3 |

### Si algo falla

| Síntoma | Causa y solución |
|---|---|
| `required variable POSTGRES_PASSWORD is missing` | Falta el `.env` en la raíz o el comando no se ejecutó desde ahí (paso 2) |
| `port is already allocated` o `address already in use` en el paso 3 | Otro PostgreSQL usa el puerto 5432: apágalo |
| `password authentication failed` al arrancar el backend | Cambiaste `POSTGRES_PASSWORD` después de crear la base. Vuelve a la contraseña original o empieza de cero |
| `Connection refused` al arrancar el backend | La base no está encendida (paso 3) |
| `release version 21 not supported` | Maven usa otro Java. Define `JAVA_HOME` apuntando al JDK 21 |
| La pantalla dice "No hay conexión con el servidor" | El backend está apagado o todavía arrancando |
| "Credenciales inválidas o cuenta no disponible" | Contraseña equivocada o cuenta bloqueada por 5 intentos fallidos (espera 15 minutos) |
| Olvidé la contraseña del administrador | Arranca el backend con el paso 4 usando **otro** nombre de usuario y correo: se crea un administrador nuevo |
| No deja confirmar una recepción, un despacho o un cobro | No hay periodo contable abierto para hoy: créalo en Contabilidad → Cuentas y periodos |

Más casos en el [manual técnico](docs/MANUAL_TECNICO.md#11-solución-de-problemas).

---

## Verificar el código

```bash
cd erp-backend && ./mvnw verify                          # 331 unitarias + 234 de integración (requiere Docker)
cd frontend && npm run lint && npm test && npm run build            # 29 pruebas, lint y compilación
```

`./mvnw -Pcoverage verify` genera además los reportes de cobertura JaCoCo. GitHub Actions ejecuta todo esto en cada *push* y *pull request* (`.github/workflows/ci.yml`).

## Documentación

| Documento | Contenido |
|---|---|
| [Manual de usuario (PDF)](docs/manual-usuario/Manual-de-usuario.pdf) · [versión Markdown](docs/manual-usuario/MANUAL_USUARIO.md) | Cómo usar cada pantalla, con capturas, glosario y solución de problemas |
| [Manual técnico](docs/MANUAL_TECNICO.md) | Arquitectura, módulos, base de datos, seguridad, API, frontend, configuración, pruebas, despliegue, mantenimiento y extensión |
| [Instalación y datos de demostración](docs/INSTALACION_Y_USO_LOCAL.md) | Detalle de variables y de lo que carga cada script |
| [Arquitectura (SAD)](docs/SAD_TechSupply_Solutions.md) | Vistas 4+1, decisiones, componentes reutilizables y patrones |
| [Requisitos (SRS)](docs/SRS_TechSupply_Solutions.md) | Requisitos, reglas de negocio y alcance |
| [Matriz de trazabilidad](docs/MATRIZ_TRAZABILIDAD.md) | Requisito → código → prueba |
| [Plan y reporte de pruebas](docs/pruebas/PLAN_Y_REPORTE_PRUEBAS.md) | Casos, resultados, defectos y prueba de carga |
| [Contratos de la API (OpenAPI)](docs/api/README.md) | Rutas, permisos, formatos y errores |
| [Diagramas renderizados](docs/diagramas-renderizados/README.md) · [fuentes PlantUML](docs/diagrams/README.md) | 46 diagramas de las vistas 4+1 |
| [Modelo de datos (DBML)](database/modelo.dbml) | Tablas y relaciones |
| [Presentación ejecutiva](docs/PRESENTACION_EJECUTIVA.md) | Resumen del proyecto en cifras |
