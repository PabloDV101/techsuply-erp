# TechSupply Solutions ERP

[![CI](https://github.com/PabloDV101/techsuply-erp/actions/workflows/ci.yml/badge.svg)](https://github.com/PabloDV101/techsuply-erp/actions/workflows/ci.yml)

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

| Entregable | Documento |
|---|---|
| Especificación de requisitos (SRS) | [docs/SRS_TechSupply_Solutions.md](docs/SRS_TechSupply_Solutions.md) |
| Arquitectura 4+1, componentes reutilizables y patrones (SAD) | [docs/SAD_TechSupply_Solutions.md](docs/SAD_TechSupply_Solutions.md) |
| Manual técnico (instalación, configuración, despliegue, mantenimiento y extensión) | [docs/MANUAL_TECNICO.md](docs/MANUAL_TECNICO.md) |
| Manual de usuario con capturas anotadas | [docs/manual-usuario/MANUAL_USUARIO.md](docs/manual-usuario/MANUAL_USUARIO.md) |
| Plan, casos y reporte de pruebas (incluye carga) | [docs/pruebas/PLAN_Y_REPORTE_PRUEBAS.md](docs/pruebas/PLAN_Y_REPORTE_PRUEBAS.md) |
| Matriz de trazabilidad requisitos → código → pruebas | [docs/MATRIZ_TRAZABILIDAD.md](docs/MATRIZ_TRAZABILIDAD.md) |
| Presentación ejecutiva | [docs/PRESENTACION_EJECUTIVA.md](docs/PRESENTACION_EJECUTIVA.md) |
| Scripts SQL | Migraciones Flyway en `erp-backend/src/main/resources/db/migration/` · datos demo en [`database/demo_seed.sql`](database/demo_seed.sql) (catálogos y configuración) y [`database/demo_datos_prueba.sql`](database/demo_datos_prueba.sql) (historia operativa de 5 meses) · datos para la presentación [`database/demo_presentacion.sql`](database/demo_presentacion.sql) |

- [Instalación, configuración y demostración local](docs/INSTALACION_Y_USO_LOCAL.md)
- [Contratos HTTP/OpenAPI](docs/api/README.md)
- [Requisitos y reglas de negocio](docs/SRS_TechSupply_Solutions.md)
- [Modelo de datos DBML](database/modelo.dbml)
- [Fuentes UML y validación](docs/diagrams/README.md)
- [Diagramas renderizados](docs/diagramas-renderizados/README.md)

## Verificación

```bash
cd erp-backend && ./mvnw verify            # añade -Pcoverage para reportes JaCoCo
cd ../frontend && npm run lint && npm test && npm run build
```

`verify` ejecuta pruebas unitarias y de integración; estas últimas requieren Docker. GitHub Actions (`.github/workflows/ci.yml`) ejecuta lo mismo en cada *push* y *pull request*. Las metas de carga, disponibilidad y cobertura deben medirse en un entorno representativo y no se garantizan por este comando.
