# TechSupply Solutions ERP

ERP web para una distribuidora de componentes electrónicos y suministros de TI. El repositorio contiene una interfaz React/TypeScript, una API REST modular en Java 21 y Spring Boot, y persistencia PostgreSQL administrada con Flyway.

## Requisitos

- Java 21 y Docker (para PostgreSQL local y pruebas de integración).
- Node.js y npm compatibles con la versión indicada en `frontend/package.json`.
- Docker Compose.

## Inicio local

1. Configura PostgreSQL y las credenciales. La [guía local](docs/INSTALACION_Y_USO_LOCAL.md) contiene los pasos, variables y bootstrap opcional de administrador.
2. Inicia el backend desde `erp-backend/` con `./mvnw spring-boot:run`.
3. Inicia el frontend desde `frontend/` con `npm ci && npm run dev`.

La interfaz usa el proxy de Vite hacia `http://127.0.0.1:8080` por defecto. La API tiene base `/api/v1` y el estado de salud está en `/actuator/health`.

## Módulos disponibles

Seguridad, catálogos, compras, inventario, ventas, contabilidad y reportería. El alcance y sus límites se describen en la [especificación funcional](docs/SRS_TechSupply_Solutions.md). No se presentan como disponibles nómina, crédito operativo ni timbrado CFDI.

## Documentación del producto

- [Instalación, configuración y demostración local](docs/INSTALACION_Y_USO_LOCAL.md)
- [Contratos HTTP/OpenAPI](docs/api/README.md)
- [Requisitos y reglas de negocio](docs/SRS_TechSupply_Solutions.md)
- [Modelo de datos DBML](database/modelo.dbml)
- [Fuentes UML y validación](docs/diagrams/README.md)
- [Diagramas renderizados](docs/diagramas-renderizados/README.md)

## Verificación

```bash
cd erp-backend && ./mvnw verify
cd ../frontend && npm run lint && npm run build
```

`verify` ejecuta pruebas unitarias y de integración; estas últimas requieren Docker. Las metas de carga, disponibilidad y cobertura deben medirse en un entorno representativo y no se garantizan por este comando.
