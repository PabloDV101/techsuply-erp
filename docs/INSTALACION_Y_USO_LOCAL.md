# Instalación y uso local

Esta guía levanta PostgreSQL, API y frontend para desarrollo o demostración. No configura un entorno productivo.

## 1. PostgreSQL

Desde la raíz del repositorio, crea un `.env` privado para Compose:

```dotenv
POSTGRES_DB=techsupply_dev
POSTGRES_USER=techsupply
POSTGRES_PASSWORD=<elige-una-clave-local>
```

Inicia la base:

```bash
docker compose --env-file .env -f deploy/docker-compose.yml up -d
```

Compose conserva los datos en un volumen llamado `techsupply_postgres_data`. El backend importa de forma opcional ese mismo `.env` (desde `erp-backend/` o la raíz) y usa `POSTGRES_DB`, `POSTGRES_USER` y `POSTGRES_PASSWORD` como valores de conexión; el repositorio no contiene ninguna contraseña por defecto. Para otra base, exporta variables que tienen prioridad:

```bash
export DB_URL=jdbc:postgresql://localhost:5432/techsupply_dev
export DB_USERNAME=techsupply
export DB_PASSWORD='<la-misma-clave-local>'
```

Flyway aplica las migraciones al iniciar y Hibernate valida el esquema. Conecta solo a una base cuyo esquema y datos estés autorizado a modificar.

## 2. Cuenta administrativa inicial

El bootstrap está desactivado por defecto. Para crear el primer administrador en una base local vacía, configura:

```bash
export APP_SECURITY_BOOTSTRAP_ADMIN_ENABLED=true
export APP_SECURITY_BOOTSTRAP_ADMIN_USERNAME=admin-local
export APP_SECURITY_BOOTSTRAP_ADMIN_EMAIL=admin@example.test
export APP_SECURITY_BOOTSTRAP_ADMIN_PASSWORD='<clave-local-de-al-menos-12-caracteres>'
```

La contraseña debe tener al menos 12 caracteres y como máximo 72 bytes UTF-8. Inicia el backend una vez para crear la cuenta y luego desactiva `APP_SECURITY_BOOTSTRAP_ADMIN_ENABLED`. No guardes estas variables en Git ni uses credenciales de ejemplo fuera de tu máquina.

## 3. Backend

```bash
cd erp-backend
./mvnw spring-boot:run
```

La API queda en `http://localhost:8080/api/v1`; salud: `http://localhost:8080/actuator/health`. Spring Boot usa el puerto 8080 por defecto; puede cambiarse con `SERVER_PORT`.

Para verificar el backend:

```bash
./mvnw verify
```

Las pruebas de integración usan Testcontainers y requieren Docker.

## 4. Frontend

En otra terminal:

```bash
cd frontend
npm ci
npm run dev
```

Vite sirve la interfaz y reenvía `/api` al backend en `http://127.0.0.1:8080`. Para usar otro destino, define `BACKEND_PROXY_TARGET`. `VITE_API_URL` permite establecer una URL base distinta cuando el despliegue lo requiera.

Verificaciones disponibles:

```bash
npm run lint
npm test
npm run build
```

## 5. Datos de demostración

Después de migrar la base e iniciar sesión con un usuario activo que tenga rol `ADMINISTRADOR`, se puede cargar [`database/demo_seed.sql`](../database/demo_seed.sql) en esa base local. El script inserta catálogos y configuración de demostración; no crea operaciones históricas. Para probar el flujo, crea órdenes, recepciones, movimientos, pedidos, facturas y asientos desde la interfaz o la API. El seed está limitado a bases locales/de prueba y requiere el esquema hasta V25.

Para tener datos históricos con los que revisar dashboard, reportes y estados financieros, carga después [`database/demo_datos_prueba.sql`](../database/demo_datos_prueba.sql):

```bash
psql "postgresql://<usuario>@localhost:5432/<base>" -v ON_ERROR_STOP=1 -f database/demo_seed.sql
psql "postgresql://<usuario>@localhost:5432/<base>" -v ON_ERROR_STOP=1 -f database/demo_datos_prueba.sql
# o, con el contenedor de Docker Compose:
docker exec -i <contenedor-postgres> psql -U <usuario> -d <base> -v ON_ERROR_STOP=1 < database/demo_datos_prueba.sql
```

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
docker exec -i -e DEMO_CLAVE <contenedor-postgres> psql -U <usuario> -d <base> -v ON_ERROR_STOP=1 < database/demo_presentacion.sql
unset DEMO_CLAVE
```

Agrega los periodos contables que falten del mes en curso y del siguiente; clasificaciones de margen y flujo; seis roles y seis cuentas `*.demo` sin permisos de administración; tres juegos de artículos sin existencias (A y B para ensayar, P para presentar); compras y ventas del mes si no hay ninguna, y capital inicial, cobros, facturas de proveedor y un pago de muestra. Es repetible: no duplica datos. Al repetirlo con `DEMO_CLAVE` solo restablece la contraseña y el bloqueo de esas seis cuentas; sin la variable no crea ni modifica cuentas. Úsalo solo en bases locales o de prueba.

## Límites de ejecución

La configuración descrita es para desarrollo local. No configura TLS, CORS para dominios separados, proxy productivo, copias de seguridad, monitoreo, correo ni despliegue de alta disponibilidad.
