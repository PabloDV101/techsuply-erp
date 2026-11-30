#!/usr/bin/env bash
# Aplica las migraciones Flyway en un PostgreSQL desechable, extrae el catálogo y regenera los
# diagramas de clases de docs/diagrams/2-logica. No toca ninguna base existente.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
WORK="${1:-$(mktemp -d)}"; mkdir -p "$WORK"
NAME="tss-diagramas-$$"
docker run -d --rm --name "$NAME" -e POSTGRES_PASSWORD=x -e POSTGRES_DB=s postgres:17-alpine >/dev/null
trap 'docker rm -f "$NAME" >/dev/null' EXIT
until docker exec "$NAME" pg_isready -U postgres -d s >/dev/null 2>&1; do sleep 1; done; sleep 1
for f in $(ls "$ROOT"/erp-backend/src/main/resources/db/migration/V*__*.sql | sort -V); do
  docker exec -i "$NAME" psql -q -v ON_ERROR_STOP=1 -U postgres -d s < "$f" >/dev/null
done
q() { docker exec "$NAME" psql -U postgres -d s -At -F'|' -c "$1"; }
q "select c.table_name,c.column_name,c.data_type,coalesce(c.character_maximum_length::text,''),coalesce(c.numeric_precision::text,''),coalesce(c.numeric_scale::text,''),c.is_nullable,coalesce(c.column_default,''),c.ordinal_position from information_schema.columns c join information_schema.tables t on t.table_name=c.table_name and t.table_schema=c.table_schema where c.table_schema='public' and t.table_type='BASE TABLE' order by c.table_name,c.ordinal_position" > "$WORK/cols.txt"
q "select cl.relname,k.contype,pg_get_constraintdef(k.oid),coalesce(f.relname,''),(select string_agg(a.attname,',' order by a.attnum) from pg_attribute a where a.attrelid=k.conrelid and a.attnum=any(k.conkey)) from pg_constraint k join pg_class cl on cl.oid=k.conrelid left join pg_class f on f.oid=k.confrelid join pg_namespace n on n.oid=cl.relnamespace where n.nspname='public' and k.contype in ('p','u','f','c')" > "$WORK/cons.txt"
q "select tablename,indexname,indexdef from pg_indexes where schemaname='public' and indexdef ilike '%unique%'" > "$WORK/uidx.txt"
q "select event_object_table,trigger_name from information_schema.triggers group by 1,2 order by 1" > "$WORK/trig.txt"
python3 "$(dirname "$0")/extraer_modelo.py" "$ROOT/erp-backend/src/main/java/com/techsupply/erp_backend" "$WORK"
python3 "$(dirname "$0")/generar_clases.py" "$WORK" "$ROOT/docs/diagrams/2-logica"
