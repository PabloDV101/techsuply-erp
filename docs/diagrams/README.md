# Arquitectura y modelo de datos

Este directorio contiene las fuentes editables de arquitectura del ERP. Los diagramas describen el sistema y sus procesos; la implementación ejecutable y las migraciones determinan el comportamiento real.

## Contenido

| Carpeta | Vistas |
|---|---|
| `arquitectura/` | Contexto, componentes, paquetes, despliegue y secuencias de flujos clave |
| `casos-uso/` | Actores y capacidades funcionales por área |
| `clases/` | Módulos y modelos de dominio |
| `despliegue/` | Topología local y alternativas de despliegue |
| `implementacion/` | Componentes, paquetes y estructura modular |
| `procesos/` | Procesos de negocio y sus interacciones |

Las fuentes `.puml` se generan con PlantUML. El [índice de imágenes](../diagramas-renderizados/README.md) enlaza los SVG publicados. `_estilo.iuml` mantiene el estilo compartido.

## Modelo relacional

La fuente DBML única es [`database/modelo.dbml`](../../database/modelo.dbml). Describe el modelo objetivo y puede incluir campos de evolución todavía no presentes en la base. Las migraciones Flyway de `erp-backend/src/main/resources/db/migration/` son la fuente ejecutable para cada versión del esquema; no apliques el DBML sobre una base.

## Generación de diagramas

Con Java, Graphviz y PlantUML disponibles, valida las fuentes y genera SVG fuera del repositorio:

```bash
curl --fail --location --output /tmp/techsupply-plantuml.jar \
  https://repo.maven.apache.org/maven2/net/sourceforge/plantuml/plantuml/1.2024.8/plantuml-1.2024.8.jar
python3 docs/diagrams/renderizar.py \
  --jar /tmp/techsupply-plantuml.jar \
  --salida /tmp/techsupply-diagramas
```

El renderizador procesa todas las fuentes `.puml`. Revisa el resultado visual y actualiza los SVG del índice solo cuando corresponda.

## Validación DBML

Instala el parser en una carpeta temporal y compara el modelo con las migraciones que cubre el validador:

```bash
npm --cache /tmp/techsupply-diagram-npm-cache \
  --prefix /tmp/techsupply-diagram-tools install \
  --ignore-scripts --no-save @dbml/core@10.3.1
DBML_CORE_PATH=/tmp/techsupply-diagram-tools/node_modules/@dbml/core \
  node docs/diagrams/validar-modelo.cjs
```

El validador cubre un subconjunto versionado del esquema; no reemplaza pruebas de PostgreSQL, revisión del modelo completo ni las migraciones Flyway.
