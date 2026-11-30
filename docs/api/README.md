# API REST

La API se publica bajo `/api/v1`. Los contratos OpenAPI de este directorio son la referencia de rutas, parámetros, permisos, formatos y respuestas. `x-implementation-status` señala el estado por operación cuando el contrato tiene alcance parcial.

## Contratos

| Archivo | Área |
|---|---|
| [`openapi-auth.yaml`](openapi-auth.yaml) | Inicio/cierre de sesión y cambio de contraseña |
| [`openapi-maestros-compras.yaml`](openapi-maestros-compras.yaml) | Catálogos, órdenes y recepciones de compra |
| [`openapi-inventario.yaml`](openapi-inventario.yaml) | Existencias, movimientos, conteos, ajustes y alertas |
| [`openapi-ventas.yaml`](openapi-ventas.yaml) | Clientes, cotizaciones, pedidos, despachos y facturas internas |
| [`openapi-contabilidad.yaml`](openapi-contabilidad.yaml) | Contabilidad, CxC/CxP e integraciones financieras |
| [`openapi-reporteria.yaml`](openapi-reporteria.yaml) | Dashboard, informes, analíticas y exportaciones |
| [`openapi-crud-categorias.yaml`](openapi-crud-categorias.yaml) | Categorías de producto |
| [`openapi-audit.yaml`](openapi-audit.yaml) | Consulta de auditoría |
| [`openapi-notifications.yaml`](openapi-notifications.yaml) | Bandeja de notificaciones |

Las áreas no equivalen al alcance total previsto en la especificación: nómina, crédito operativo y CFDI no están implementados. Consulta los límites por operación en el contrato y el [alcance funcional](../SRS_TechSupply_Solutions.md).

## Seguridad y errores

Las rutas protegidas usan token Bearer. Autenticación y permisos se validan en el backend; permisos de lectura y escritura son independientes. Las respuestas de error usan `status`, `code` y `message`. En los errores 4xx (salvo 403) `message` contiene el motivo de negocio, p. ej. `La cotización debe estar aceptada y vigente`; los 403 y 5xx usan textos genéricos para no exponer detalles internos. Un `401` de autenticación incluye `WWW-Authenticate: Bearer`.

## Validación de contratos

Instala el validador fuera del repositorio y revisa referencias y ejemplos:

```bash
npm install --prefix /tmp/techsupply-openapi-tools --no-save --ignore-scripts @apidevtools/swagger-parser@10.1.1
SWAGGER_PARSER_PATH=/tmp/techsupply-openapi-tools/node_modules/@apidevtools/swagger-parser node docs/api/validar-openapi.cjs
SWAGGER_PARSER_PATH=/tmp/techsupply-openapi-tools/node_modules/@apidevtools/swagger-parser node docs/api/validar-ejemplos-ventas.cjs
```

Esto valida la estructura y ejemplos descritos, no sustituye las pruebas HTTP ni demuestra rendimiento o cobertura completa de todos los flujos. [`ejemplos.http`](ejemplos.http) contiene llamadas manuales; úsalo contra una base de prueba y reemplaza las credenciales en una copia privada.
