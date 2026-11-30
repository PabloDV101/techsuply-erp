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

Compose conserva los datos en un volumen llamado `techsupply_postgres_data`. `.env` no se carga automáticamente en Spring; exporta las variables de conexión para el backend:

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
npm run build
```

## 5. Datos de demostración

Después de migrar la base e iniciar sesión con un usuario activo que tenga rol `ADMINISTRADOR`, se puede cargar [`database/demo_seed.sql`](../database/demo_seed.sql) en esa base local. El script inserta catálogos y configuración de demostración; no crea operaciones históricas. Para probar el flujo, crea órdenes, recepciones, movimientos, pedidos, facturas y asientos desde la interfaz o la API. El seed está limitado a bases locales/de prueba y requiere el esquema hasta V25.

## Límites de ejecución

La configuración descrita es para desarrollo local. No configura TLS, CORS para dominios separados, proxy productivo, copias de seguridad, monitoreo, correo ni despliegue de alta disponibilidad.
