# Diagramas UML — modelo 4 + 1 vistas

Fuentes PlantUML de la arquitectura de TechSupply ERP, organizadas por vista. Todos los diagramas describen **lo que está implementado** en el repositorio (los módulos no implementados, como RR. HH./nómina, no se modelan). Las imágenes publicadas están en [`../diagramas-renderizados/`](../diagramas-renderizados/README.md).

| Carpeta | Vista 4+1 | Diagramas |
|---|---|---|
| `1-escenarios/` | Escenarios (+1) | 9 diagramas de casos de uso: general y por área (seguridad, maestros, compras, inventario, ventas, contabilidad general, CxC/CxP/tesorería, reportería); cubren los 161 endpoints |
| `2-logica/` | Lógica | Paquetes del dominio, 9 diagramas de clases que cubren las 56 tablas (todas las columnas, tipos, nulabilidad, unicidad, enumeraciones, triggers y operaciones Java) y 3 diagramas con las máquinas de estado de los 14 documentos |
| `3-procesos/` | Procesos | 7 actividades con carriles por rol y 10 secuencias (autenticación, recepción, reserva concurrente, despacho, factura, cobro, cancelación de pedido, ajuste, pago a proveedor, exportación) |
| `4-desarrollo/` | Desarrollo / implementación | Capas, componentes e interfaces, dependencias reales entre paquetes Java, estructura de un módulo y patrones de diseño |
| `5-fisica/` | Física / despliegue | Despliegue de desarrollo (verificado) y de producción (propuesto) |

## Convenciones UML

- **Casos de uso:** actores a ambos lados del límite del sistema; asociación actor–caso con línea sólida sin flecha; `<<include>>` y `<<extend>>` con flecha punteada (la extensión apunta al caso base); generalización de actores con triángulo hueco.
- **Clases:** composición (rombo relleno) para cabecera–detalle; asociación dirigida con multiplicidades para referencias por clave foránea; dependencia punteada para uso. `«entidad»` = entidad JPA, `«tabla»` = tabla accedida con JdbcTemplate. Las referencias a otros módulos se muestran como atributos tipados para no saturar el diagrama.
- **Componentes:** interfaz ofrecida unida con línea sólida (círculo); interfaz requerida con dependencia punteada `«use»`.
- **Paquetes:** dependencia punteada (`«use»` / `«import»`).
- **Despliegue:** nodos `«device»` y `«executionEnvironment»`, artefactos y rutas de comunicación etiquetadas con el protocolo.
- **Secuencia:** mensaje síncrono con flecha sólida, retorno punteado, barras de activación y fragmentos `alt`, `loop` y `par`.

El estilo común (colores, tipografía y espaciado) está en `_estilo.iuml`.

## Diagramas generados desde el código

Los diagramas de clases `2-logica/01…09` se **generan** a partir del esquema real (migraciones Flyway aplicadas en un PostgreSQL desechable) y de las clases de dominio Java; no se editan a mano. Para regenerarlos tras cambiar migraciones o entidades (requiere Docker):

```bash
docs/diagrams/herramientas/extraer_modelo.sh /tmp/techsupply-modelo
```

`herramientas/cfg_clases.py` define qué tablas van en cada diagrama, las composiciones cabecera–detalle y las notas de reglas de negocio. `herramientas/maquetar_casos_uso.py docs/diagrams/1-escenarios` recalcula la disposición en columnas de los casos de uso (actores izquierdos | casos | incluidos | casos | actores derechos) tras editarlos.

## Generación y validación

Con Java, Graphviz y PlantUML disponibles:

```bash
curl --fail --location --output /tmp/techsupply-plantuml.jar \
  https://repo.maven.apache.org/maven2/net/sourceforge/plantuml/plantuml/1.2024.8/plantuml-1.2024.8.jar
python3 docs/diagrams/renderizar.py --jar /tmp/techsupply-plantuml.jar --salida /tmp/techsupply-diagramas
```

El script valida todas las fuentes y genera un SVG por diagrama. Para actualizar las imágenes publicadas:

```bash
for v in 1-escenarios 2-logica 3-procesos 4-desarrollo 5-fisica; do
  for f in svg png; do
    java -jar /tmp/techsupply-plantuml.jar -charset UTF-8 -t$f -o "$PWD/docs/diagramas-renderizados/$v" docs/diagrams/$v/*.puml
  done
done
```

## Modelo relacional

La fuente DBML es [`database/modelo.dbml`](../../database/modelo.dbml); las migraciones Flyway de `erp-backend/src/main/resources/db/migration/` son la fuente ejecutable. Para comparar ambos:

```bash
npm --prefix /tmp/techsupply-diagram-tools install --ignore-scripts --no-save @dbml/core@10.3.1
DBML_CORE_PATH=/tmp/techsupply-diagram-tools/node_modules/@dbml/core node docs/diagrams/validar-modelo.cjs
```
