# Instalación y uso local

Complemento del [README](../README.md#arrancar-el-proyecto-desde-cero), que tiene el arranque paso a paso en una máquina nueva, incluido el primer administrador. Aquí está el detalle de la configuración y de lo que carga cada script de demostración. La referencia técnica completa está en el [manual técnico](MANUAL_TECNICO.md).

## 1. Base de datos

`deploy/docker-compose.yml` levanta PostgreSQL 17 en el contenedor `techsupply-postgres`, en el puerto 5432, con los datos en el volumen `techsupply_postgres_data`. Toma `POSTGRES_DB`, `POSTGRES_USER` y `POSTGRES_PASSWORD` del `.env` de la raíz, que no se versiona.

El backend lee de forma opcional ese mismo `.env` (desde `erp-backend/` o la raíz). Para usar otra base, exporta variables que tienen prioridad:

```bash
export DB_URL=jdbc:postgresql://localhost:5432/techsupply_dev
export DB_USERNAME=techsupply
export DB_PASSWORD='<la-clave-de-esa-base>'
```

Flyway aplica las migraciones al iniciar y Hibernate valida el esquema. Conecta solo a una base cuyo esquema y datos estés autorizado a modificar.

## 2. Cuenta administrativa inicial

La creación del primer administrador está desactivada por defecto. Se activa con cuatro variables al arrancar el backend:

| Variable | Valor |
|---|---|
| `APP_SECURITY_BOOTSTRAP_ADMIN_ENABLED` | `true` |
| `APP_SECURITY_BOOTSTRAP_ADMIN_USERNAME` | Nombre de usuario |
| `APP_SECURITY_BOOTSTRAP_ADMIN_EMAIL` | Correo |
| `APP_SECURITY_BOOTSTRAP_ADMIN_PASSWORD` | Contraseña de 12 caracteres a 72 bytes UTF-8 |

Si el usuario o el correo ya existen, no cambia nada y solo muestra un aviso. Si la contraseña no cumple la longitud, el backend no arranca. Después de crear la cuenta, arranca sin estas variables. Los comandos exactos para Linux, macOS y Windows están en el README, paso 4.

## 3. Backend y frontend

| Parte | Comando | Dirección |
|---|---|---|
| Backend | `cd erp-backend && ./mvnw spring-boot:run` | `http://localhost:8080/api/v1`; salud en `/actuator/health` |
| Frontend | `cd frontend && npm ci && npm run dev` | `http://localhost:5173` |

El puerto del backend se cambia con `SERVER_PORT`. Vite reenvía `/api` a `http://127.0.0.1:8080`; para otro destino define `BACKEND_PROXY_TARGET`. `VITE_API_URL` fija otra URL base cuando la interfaz se sirve desde otro origen.

## 4. Datos de demostración

Con la base migrada y un usuario activo con rol `ADMINISTRADOR`, se puede cargar [`database/demo_seed.sql`](../database/demo_seed.sql) en esa base local. El script inserta catálogos y configuración de demostración; no crea operaciones históricas. Para probar el flujo, crea órdenes, recepciones, movimientos, pedidos, facturas y asientos desde la interfaz o la API. El seed está limitado a bases locales/de prueba y requiere el esquema hasta V25.

Para tener datos históricos con los que revisar dashboard, reportes y estados financieros, carga después [`database/demo_datos_prueba.sql`](../database/demo_datos_prueba.sql):

```bash
docker cp database/. techsupply-postgres:/tmp/datos/
docker exec techsupply-postgres psql -U techsupply -d techsupply_dev -v ON_ERROR_STOP=1 -f /tmp/datos/demo_seed.sql
docker exec techsupply-postgres psql -U techsupply -d techsupply_dev -v ON_ERROR_STOP=1 -f /tmp/datos/demo_datos_prueba.sql
```

Si tienes `psql` instalado en tu equipo, también puedes ejecutar `psql "postgresql://techsupply@localhost:5432/techsupply_dev" -v ON_ERROR_STOP=1 -f database/demo_seed.sql`.

Qué agrega (sin tocar usuarios, roles ni permisos existentes):

| Área | Datos |
|---|---|
| Catálogos | 2 categorías, 2 proveedores, 13 productos y 5 clientes más; mínimos por almacén |
| Contabilidad | Periodos mensuales desde hace 4 meses (solo los tramos libres; no solapa ni reabre periodos) |
| Compras | ≈20 órdenes recibidas con recepción, entrada al kardex, costo promedio y asiento; más una parcialmente recibida y una en cada estado abierto (enviada, aprobada, pendiente de aprobación, borrador) |
| Ventas | ≈20 ventas completas (cotización → pedido → despacho → factura emitida, asiento de costo, asiento de factura y CxC) y documentos abiertos: 2 pedidos confirmados con reserva, 1 pedido borrador, 1 cancelado y cotizaciones aceptada, vigente y en borrador |

Los documentos se crean con las mismas reglas que el backend (folios de sus secuencias, promedio ponderado, redondeo e integración contable) y pasan todos los triggers de integridad. La historia se carga una sola vez; volver a ejecutar el script solo completa catálogos faltantes. Al terminar, el script comprueba que las existencias cuadren con el kardex y que todos los asientos estén balanceados; si algo no cuadra, revierte la transacción completa. No genera eventos de auditoría porque no son acciones reales de usuarios.

### Datos para la presentación

[`database/demo_presentacion.sql`](../database/demo_presentacion.sql) completa lo anterior para recorrer el sistema de principio a fin. Requiere los dos scripts previos y se carga igual, con la contraseña de las cuentas de prueba en una variable de entorno (el repositorio no contiene ninguna):

```bash
read -rs DEMO_CLAVE && export DEMO_CLAVE   # 12 a 72 caracteres
docker exec -e DEMO_CLAVE techsupply-postgres psql -U techsupply -d techsupply_dev -v ON_ERROR_STOP=1 -f /tmp/datos/demo_presentacion.sql
unset DEMO_CLAVE
docker exec techsupply-postgres rm -rf /tmp/datos
```

El script usa comandos propios de `psql` (`\getenv`, `\if`), por lo que no funciona desde clientes gráficos como pgAdmin o DBeaver.

Agrega los periodos contables que falten del mes en curso y del siguiente; clasificaciones de margen y flujo; seis roles y seis cuentas `*.demo` sin permisos de administración; tres juegos de artículos sin existencias (A y B para ensayar, P para presentar); compras y ventas del mes si no hay ninguna, y capital inicial, cobros, facturas de proveedor y un pago de muestra. Es repetible: no duplica datos. Al repetirlo con `DEMO_CLAVE` solo restablece la contraseña y el bloqueo de esas seis cuentas; sin la variable no crea ni modifica cuentas. Úsalo solo en bases locales o de prueba.

## Límites de ejecución

La configuración descrita es para desarrollo local. No configura TLS, CORS para dominios separados, proxy productivo, copias de seguridad, monitoreo, correo ni despliegue de alta disponibilidad.
