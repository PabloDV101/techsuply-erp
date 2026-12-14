-- TechSupply ERP - datos para la presentación final
--
-- Completa lo que dejan demo_seed.sql y demo_datos_prueba.sql para poder hacer la
-- demostración de principio a fin. SOLO para una base local o de pruebas.
--
-- Orden de carga en una base nueva:
--   1) demo_seed.sql   2) demo_datos_prueba.sql   3) demo_presentacion.sql (este)
-- Si la base ya tiene los datos DEMO, basta con ejecutar este archivo.
--
-- Uso (la contraseña de las cuentas de prueba NO está aquí: la elige el equipo):
--   read -rs DEMO_CLAVE && export DEMO_CLAVE        # 12 a 72 caracteres, sin mostrarla
--   docker exec -i -e DEMO_CLAVE techsupply-postgres \
--     psql -U techsupply -d techsupply_dev -v ON_ERROR_STOP=1 < database/demo_presentacion.sql
--
-- Qué agrega:
--   * Periodos contables ABIERTOS para los días libres del mes en curso y del siguiente.
--   * Clasificaciones de margen y de flujo de efectivo de las cuentas DEMO.
--   * Seis roles y seis cuentas de prueba por puesto (ninguna administradora).
--   * Tres juegos iguales de artículos nuevos, sin existencias: A y B para ensayar y P
--     para la presentación. Como empiezan en cero, los resultados son siempre los mismos.
--   * Si el mes en curso no tiene facturas de venta: compras y ventas de este mes.
--   * Capital inicial, cobros a clientes, facturas de proveedor y un pago, para que
--     cuentas por cobrar, por pagar, balance y flujo de efectivo tengan información.
--
-- Es repetible: no duplica ni borra nada y todo corre en una transacción. Al repetirlo con
-- DEMO_CLAVE solo cambia la contraseña y el bloqueo de las seis cuentas *.demo. Sin
-- DEMO_CLAVE carga los datos, pero no crea ni modifica cuentas. No genera auditoría,
-- porque la auditoría registra acciones reales de personas.

\set ON_ERROR_STOP on
\set clave ''
\getenv clave DEMO_CLAVE

BEGIN;
SET LOCAL TIME ZONE 'America/Mexico_City';

-- ---------------------------------------------------------------------------
-- 0. Precondiciones
-- ---------------------------------------------------------------------------
CREATE TEMP TABLE _admin ON COMMIT DROP AS
SELECT u.id FROM usuarios u
JOIN usuarios_roles ur ON ur.usuario_id = u.id
JOIN roles r ON r.id = ur.rol_id
WHERE u.activo AND r.activo AND r.codigo = 'ADMINISTRADOR'
ORDER BY u.id LIMIT 1;

SELECT set_config('expo.largo_clave', length(:'clave')::text, true) AS largo,
       set_config('expo.bytes_clave', octet_length(:'clave')::text, true) AS bytes \gset _

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM _admin) THEN
        RAISE EXCEPTION 'Se requiere un usuario activo con rol ADMINISTRADOR.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM productos WHERE sku = 'DEMO-GPU-001')
       OR NOT EXISTS (SELECT 1 FROM almacenes WHERE codigo = 'DEMO-CEDIS')
       OR (SELECT count(*) FROM cuentas_contables WHERE codigo LIKE 'DEMO-%') < 13 THEN
        RAISE EXCEPTION 'Ejecute primero demo_seed.sql y demo_datos_prueba.sql.';
    END IF;
    IF (SELECT count(*) FROM configuracion_cuentas_inventario) < 5
       OR (SELECT count(*) FROM configuracion_cuentas_factura_venta) < 3
       OR (SELECT count(*) FROM configuracion_cuentas_factura_proveedor) < 2
       OR NOT EXISTS (SELECT 1 FROM configuracion_cuenta_pago_proveedor)
       OR NOT EXISTS (SELECT 1 FROM configuracion_cuentas_cobro WHERE medio = 'TRANSFERENCIA') THEN
        RAISE EXCEPTION 'La configuración contable está incompleta: ejecute demo_seed.sql.';
    END IF;
    IF current_setting('expo.largo_clave')::int > 0
       AND (current_setting('expo.largo_clave')::int < 12 OR current_setting('expo.bytes_clave')::int > 72) THEN
        RAISE EXCEPTION 'DEMO_CLAVE debe tener al menos 12 caracteres y como máximo 72 bytes.';
    END IF;
    IF EXISTS (SELECT 1 FROM periodos_contables
               WHERE current_date BETWEEN fecha_inicio AND fecha_fin AND estado = 'CERRADO') THEN
        RAISE EXCEPTION 'El periodo contable de hoy está cerrado; un periodo cerrado no se reabre.';
    END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- 1. Periodos contables: solo los días que nadie ha cubierto (nunca solapa ni reabre)
-- ---------------------------------------------------------------------------
INSERT INTO periodos_contables(fecha_inicio, fecha_fin, estado)
SELECT lower(libre), upper(libre) - 1, 'ABIERTO'
FROM generate_series(0, 1) AS n
CROSS JOIN LATERAL (SELECT daterange((date_trunc('month', current_date) + make_interval(months => n))::date,
                                     (date_trunc('month', current_date) + make_interval(months => n + 1))::date) AS mes) m
CROSS JOIN LATERAL unnest(datemultirange(m.mes)
    - coalesce((SELECT range_agg(daterange(fecha_inicio, fecha_fin, '[]')) FROM periodos_contables), '{}'::datemultirange)) AS libre
ORDER BY 1;

-- ---------------------------------------------------------------------------
-- 2. Cuenta de capital y clasificaciones de margen y flujo (solo fechas sin clasificar)
-- ---------------------------------------------------------------------------
INSERT INTO cuentas_contables(codigo, nombre, tipo, naturaleza, nivel, acepta_movimientos)
VALUES ('DEMO-3100', 'Capital social demo', 'CAPITAL', 'ACREEDORA', 1, true)
ON CONFLICT (codigo) DO NOTHING;

CREATE TEMP TABLE _rango ON COMMIT DROP AS
SELECT daterange(min(fecha_inicio), max(fecha_fin), '[]') AS total FROM periodos_contables;

INSERT INTO clasificaciones_margen_cuenta(cuenta_contable_id, clasificacion, fecha_inicio, fecha_fin, registrado_por_usuario_id)
SELECT c.id, v.clasificacion, lower(libre), upper(libre) - 1, (SELECT id FROM _admin)
FROM (VALUES ('DEMO-4100', 'INGRESO_OPERATIVO'), ('DEMO-5100', 'COSTO_OPERATIVO'), ('DEMO-6100', 'GASTO_OPERATIVO'),
             ('DEMO-4150', 'NO_OPERATIVO'), ('DEMO-6150', 'NO_OPERATIVO')) AS v(codigo, clasificacion)
JOIN cuentas_contables c ON c.codigo = v.codigo
CROSS JOIN LATERAL unnest(datemultirange((SELECT total FROM _rango))
    - coalesce((SELECT range_agg(daterange(m.fecha_inicio, m.fecha_fin, '[]')) FROM clasificaciones_margen_cuenta m
                WHERE m.cuenta_contable_id = c.id AND m.anulada_en IS NULL), '{}'::datemultirange)) AS libre;

INSERT INTO clasificaciones_flujo_cuenta(cuenta_contable_id, clasificacion, fecha_inicio, fecha_fin, registrado_por_usuario_id)
SELECT c.id, CASE WHEN c.codigo = 'DEMO-1100' THEN 'EFECTIVO'
                  WHEN c.codigo = 'DEMO-3100' THEN 'FINANCIACION'
                  WHEN c.tipo IN ('INGRESO', 'COSTO', 'GASTO') THEN 'RESULTADO'
                  ELSE 'CAPITAL_TRABAJO' END,
       lower(libre), upper(libre) - 1, (SELECT id FROM _admin)
FROM cuentas_contables c
CROSS JOIN LATERAL unnest(datemultirange((SELECT total FROM _rango))
    - coalesce((SELECT range_agg(daterange(f.fecha_inicio, f.fecha_fin, '[]')) FROM clasificaciones_flujo_cuenta f
                WHERE f.cuenta_contable_id = c.id AND f.anulada_en IS NULL), '{}'::datemultirange)) AS libre
WHERE c.codigo LIKE 'DEMO-%' AND c.acepta_movimientos;

-- ---------------------------------------------------------------------------
-- 3. Roles por puesto y cuentas de prueba
-- ---------------------------------------------------------------------------
CREATE TEMP TABLE _puestos(rol text, nombre text, descripcion text, usuario text, permisos text[]) ON COMMIT DROP;
INSERT INTO _puestos VALUES
('EXPO_COMPRAS', 'Compras (demo)', 'Catálogos, proveedores y órdenes de compra', 'compras.demo', ARRAY[
    'MAESTROS_PROVEEDORES_LEER','MAESTROS_PROVEEDORES_ADMIN','MAESTROS_PRODUCTOS_LEER','MAESTROS_PRODUCTOS_ADMIN',
    'MAESTROS_CATEGORIAS_LEER','MAESTROS_CATEGORIAS_ADMIN','MAESTROS_DEPARTAMENTOS_LEER','MAESTROS_ALMACENES_LEER',
    'COMPRAS_ORDENES_LEER','COMPRAS_ORDENES_ADMIN','COMPRAS_RECEPCIONES_LEER','INVENTARIO_EXISTENCIAS_LEER','INVENTARIO_ALERTAS_LEER']),
('EXPO_GERENCIA', 'Gerencia (demo)', 'Aprueba compras y ajustes; consulta reportes', 'gerencia.demo', ARRAY[
    'MAESTROS_PROVEEDORES_LEER','MAESTROS_PRODUCTOS_LEER','MAESTROS_CATEGORIAS_LEER','MAESTROS_DEPARTAMENTOS_LEER',
    'MAESTROS_ALMACENES_LEER','MAESTROS_CLIENTES_LEER','COMPRAS_ORDENES_LEER','COMPRAS_ORDENES_APROBAR',
    'COMPRAS_FACTURAS_PROVEEDOR_LEER','INVENTARIO_EXISTENCIAS_LEER','INVENTARIO_MOVIMIENTOS_LEER','INVENTARIO_AJUSTES_LEER',
    'INVENTARIO_AJUSTES_APROBAR','INVENTARIO_ALERTAS_LEER','VENTAS_FACTURAS_LEER','CONTABILIDAD_REPORTES_LEER',
    'CONTABILIDAD_PERIODOS_LEER','REPORTERIA_INVENTARIO_LEER']),
('EXPO_ALMACEN', 'Almacén (demo)', 'Recibe, cuenta, ajusta y despacha', 'almacen.demo', ARRAY[
    'MAESTROS_PRODUCTOS_LEER','MAESTROS_ALMACENES_LEER','MAESTROS_PROVEEDORES_LEER','COMPRAS_ORDENES_LEER',
    'COMPRAS_RECEPCIONES_LEER','COMPRAS_RECEPCIONES_REGISTRAR','COMPRAS_RECEPCIONES_CONFIRMAR','INVENTARIO_EXISTENCIAS_LEER',
    'INVENTARIO_MOVIMIENTOS_LEER','INVENTARIO_AJUSTES_LEER','INVENTARIO_AJUSTES_REGISTRAR','INVENTARIO_AJUSTES_APLICAR',
    'INVENTARIO_CONTEOS_LEER','INVENTARIO_CONTEOS_ADMIN','INVENTARIO_ALERTAS_LEER','VENTAS_PEDIDOS_LEER',
    'VENTAS_DESPACHOS_LEER','VENTAS_DESPACHOS_REGISTRAR','VENTAS_DESPACHOS_CONFIRMAR','MAESTROS_CLIENTES_LEER']),
('EXPO_VENTAS', 'Ventas (demo)', 'Clientes, cotizaciones, pedidos y facturas', 'ventas.demo', ARRAY[
    'MAESTROS_CLIENTES_LEER','MAESTROS_CLIENTES_ADMIN','MAESTROS_PRODUCTOS_LEER','MAESTROS_ALMACENES_LEER',
    'INVENTARIO_EXISTENCIAS_LEER','VENTAS_COTIZACIONES_LEER','VENTAS_COTIZACIONES_REGISTRAR','VENTAS_COTIZACIONES_ADMIN',
    'VENTAS_PEDIDOS_LEER','VENTAS_PEDIDOS_REGISTRAR','VENTAS_PEDIDOS_CONFIRMAR','VENTAS_PEDIDOS_CANCELAR',
    'VENTAS_DESPACHOS_LEER','VENTAS_FACTURAS_LEER','VENTAS_FACTURAS_EMITIR']),
('EXPO_CONTABILIDAD', 'Contabilidad (demo)', 'Asientos, integraciones, cobros, pagos y reportes', 'contabilidad.demo',
    (SELECT array_agg(codigo::text) FROM permisos WHERE codigo LIKE 'CONTABILIDAD\_%' OR codigo LIKE 'COMPRAS\_FACTURAS\_%')
    || ARRAY['COMPRAS_ORDENES_LEER','COMPRAS_RECEPCIONES_LEER','MAESTROS_PROVEEDORES_LEER','MAESTROS_CLIENTES_LEER',
             'MAESTROS_PRODUCTOS_LEER','VENTAS_FACTURAS_LEER','REPORTERIA_INVENTARIO_LEER']),
('EXPO_AUDITORIA', 'Auditoría (demo)', 'Solo consulta la bitácora', 'auditoria.demo', ARRAY['SEGURIDAD_AUDITORIA_LEER']);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM _puestos p, unnest(p.permisos) c WHERE NOT EXISTS (SELECT 1 FROM permisos WHERE codigo = c)) THEN
        RAISE EXCEPTION 'Algún permiso no existe; revise que la base esté migrada hasta V25.';
    END IF;
END;
$$;

-- Un rol que ya exista se respeta tal como esté.
WITH nuevos AS (
    INSERT INTO roles(codigo, nombre, descripcion) SELECT rol, nombre, descripcion FROM _puestos
    ON CONFLICT (codigo) DO NOTHING RETURNING id, codigo)
INSERT INTO roles_permisos(rol_id, permiso_id)
SELECT DISTINCT n.id, pe.id FROM nuevos n JOIN _puestos p ON p.rol = n.codigo JOIN permisos pe ON pe.codigo = ANY (p.permisos);

SELECT (length(:'clave') > 0) AS con_cuentas,
       NOT EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pgcrypto') AS quitar_pgcrypto \gset
\if :con_cuentas
-- pgcrypto solo se usa para cifrar (BCrypt, costo 12, igual que el backend) y se retira después.
CREATE EXTENSION IF NOT EXISTS pgcrypto;
INSERT INTO usuarios(username, correo, password_hash)
SELECT usuario, usuario || '@example.invalid', crypt(:'clave', gen_salt('bf', 12)) FROM _puestos
ON CONFLICT (username) DO UPDATE
    SET password_hash = EXCLUDED.password_hash, intentos_fallidos = 0, bloqueado_hasta = NULL
    WHERE usuarios.correo = EXCLUDED.correo;
INSERT INTO usuarios_roles(usuario_id, rol_id, asignado_por_usuario_id)
SELECT u.id, r.id, (SELECT id FROM _admin)
FROM _puestos p JOIN usuarios u ON u.username = p.usuario AND u.correo = p.usuario || '@example.invalid'
JOIN roles r ON r.codigo = p.rol
ON CONFLICT DO NOTHING;
\if :quitar_pgcrypto
DROP EXTENSION pgcrypto;
\endif
\else
\echo 'AVISO: no se definió DEMO_CLAVE; no se crean ni modifican las cuentas *.demo.'
\endif

-- ---------------------------------------------------------------------------
-- 4. Juegos de artículos para la demostración: A y B (ensayo) y P (presentación)
-- ---------------------------------------------------------------------------
INSERT INTO categorias_producto(codigo, nombre, descripcion)
VALUES ('EXPO-COMPUTO', 'Equipo de cómputo', 'Artículos ficticios para la demostración')
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO proveedores(codigo, nombre_razon_social, contacto, correo, telefono, direccion, plazo_credito_dias)
SELECT 'EXPO-PROV-' || k, 'Mayorista de cómputo ' || k, 'Contacto de prueba', 'mayorista-' || lower(k) || '@example.invalid',
       '5550000300', 'Domicilio ficticio para demo', 30
FROM unnest(ARRAY['A', 'B', 'P']) AS k
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO clientes(codigo, nombre_razon_social, correo, telefono, direccion, limite_credito, plazo_credito_dias)
SELECT 'EXPO-CLI-' || k, 'Colegio demostración ' || k, 'colegio-' || lower(k) || '@example.invalid',
       '5550000400', 'Domicilio ficticio para demo', 0, 0
FROM unnest(ARRAY['A', 'B', 'P']) AS k
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO productos(sku, nombre, descripcion, unidad_medida, categoria_id, proveedor_principal_id,
                      precio_lista, costo_referencia, tasa_impuesto, punto_reorden, cantidad_reorden)
SELECT v.sku || '-' || k, v.nombre || ' ' || k, 'Artículo ficticio para la demostración', 'PIEZA', c.id, p.id,
       v.precio, v.costo, 16, v.reorden, v.lote
FROM unnest(ARRAY['A', 'B', 'P']) AS k
CROSS JOIN (VALUES ('EXPO-LAP', 'Laptop empresarial', 15000.00::numeric, 10000.00::numeric, 5.000::numeric, 10.000::numeric),
                   ('EXPO-TEC', 'Teclado inalámbrico', 900.00, 500.00, 14.000, 20.000)) AS v(sku, nombre, precio, costo, reorden, lote)
JOIN categorias_producto c ON c.codigo = 'EXPO-COMPUTO'
JOIN proveedores p ON p.codigo = 'EXPO-PROV-' || k
ON CONFLICT (sku) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 5. Funciones auxiliares (temporales). folio, periodo, asiento, compra y venta son
--    las mismas de demo_datos_prueba.sql: siguen las reglas del backend y sus triggers.
-- ---------------------------------------------------------------------------
-- Folio con el mismo formato y secuencia que GeneradorFolios/TipoFolio.
CREATE FUNCTION pg_temp.folio(prefijo text, secuencia text, digitos int) RETURNS text
LANGUAGE sql AS $$ SELECT prefijo || '-' || lpad(nextval(secuencia)::text, digitos, '0') $$;

-- Periodo ABIERTO que contiene la fecha. Si no hay ninguno, crea el mayor tramo libre
-- del mes que la contiene (nunca solapa). Devuelve NULL si el periodo está cerrado.
CREATE FUNCTION pg_temp.periodo(d date) RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE v_id bigint; v_estado text; v_ini date; v_fin date;
BEGIN
    SELECT id, estado INTO v_id, v_estado FROM periodos_contables WHERE d BETWEEN fecha_inicio AND fecha_fin;
    IF FOUND THEN RETURN CASE WHEN v_estado = 'ABIERTO' THEN v_id END; END IF;
    v_ini := greatest(date_trunc('month', d)::date,
                      coalesce((SELECT max(fecha_fin) + 1 FROM periodos_contables WHERE fecha_fin < d), '-infinity'::date));
    v_fin := least((date_trunc('month', d) + interval '1 month - 1 day')::date,
                   coalesce((SELECT min(fecha_inicio) - 1 FROM periodos_contables WHERE fecha_inicio > d), 'infinity'::date));
    INSERT INTO periodos_contables(fecha_inicio, fecha_fin, estado) VALUES (v_ini, v_fin, 'ABIERTO') RETURNING id INTO v_id;
    RETURN v_id;
END;
$$;

CREATE FUNCTION pg_temp.cuenta_inv(concepto_ text) RETURNS bigint LANGUAGE sql AS
$$ SELECT cuenta_contable_id FROM configuracion_cuentas_inventario WHERE concepto = concepto_ $$;
CREATE FUNCTION pg_temp.cuenta_fv(concepto_ text) RETURNS bigint LANGUAGE sql AS
$$ SELECT cuenta_contable_id FROM configuracion_cuentas_factura_venta WHERE concepto = concepto_ $$;

-- Asiento contabilizado con el mismo origen, clave y estructura que crea el backend.
-- Se inserta en BORRADOR, se agregan las partidas y se contabiliza (lo exige el trigger).
CREATE FUNCTION pg_temp.asiento(p_modulo text, p_tipo text, p_origen bigint, p_fecha date, p_desc text,
        p_clave text, p_actor bigint, p_cuentas bigint[], p_debe numeric[], p_haber numeric[], p_textos text[])
RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE v_id bigint; v_periodo bigint := pg_temp.periodo(p_fecha); i int;
BEGIN
    IF v_periodo IS NULL THEN RAISE EXCEPTION 'Periodo cerrado para %', p_fecha; END IF;
    INSERT INTO asientos_contables(folio, periodo_id, fecha_contable, descripcion, origen_modulo, origen_tipo,
                                   origen_id, clave_idempotencia, creado_por_usuario_id, estado)
    VALUES (pg_temp.folio('AS', 'asiento_contable_folio_seq', 10), v_periodo, p_fecha, p_desc, p_modulo, p_tipo,
            p_origen, p_clave, p_actor, 'BORRADOR')
    RETURNING id INTO v_id;
    FOR i IN 1 .. array_length(p_cuentas, 1) LOOP
        INSERT INTO partidas_asiento(asiento_id, numero_linea, cuenta_contable_id, debe, haber, descripcion)
        VALUES (v_id, i, p_cuentas[i], p_debe[i], p_haber[i], p_textos[i]);
    END LOOP;
    UPDATE asientos_contables SET estado = 'CONTABILIZADO', contabilizado_por_usuario_id = p_actor,
           contabilizado_en = (p_fecha + time '18:00') WHERE id = v_id;
    RETURN v_id;
END;
$$;

-- Orden de compra. p_recibir: 0 = no se recibe, 1 = total, 0.5 = parcial (mitad).
-- p_estado aplica solo cuando no se recibe (BORRADOR, PENDIENTE_APROBACION, APROBADA, ENVIADA).
CREATE FUNCTION pg_temp.compra(p_proveedor text, p_fecha timestamptz, p_skus text[], p_cant numeric[],
        p_estado text, p_recibir numeric, p_creador bigint, p_aprobador bigint) RETURNS void LANGUAGE plpgsql AS $$
DECLARE
    v_oc bigint; v_rc bigint; v_det bigint; v_dr bigint; i int; v_prod record; v_alm bigint;
    v_sub numeric := 0; v_imp numeric := 0; v_base numeric; v_acep numeric; v_total_rc numeric := 0;
    v_stock record; v_prom numeric; v_fecha_rc timestamptz := p_fecha + interval '3 days';
    v_estado text := CASE WHEN p_recibir > 0 THEN 'ENVIADA' ELSE p_estado END;
BEGIN
    SELECT id INTO v_alm FROM almacenes WHERE codigo = 'DEMO-CEDIS';
    INSERT INTO ordenes_compra(folio, proveedor_id, departamento_id, creada_por_usuario_id, aprobada_por_usuario_id,
                               aprobada_en, fecha, estado, subtotal, impuestos, total, observaciones)
    SELECT pg_temp.folio('OC', 'orden_compra_folio_seq', 12), p.id, d.id, p_creador,
           CASE WHEN v_estado IN ('APROBADA', 'ENVIADA') THEN p_aprobador END,
           CASE WHEN v_estado IN ('APROBADA', 'ENVIADA') THEN p_fecha + interval '4 hours' END,
           p_fecha, v_estado, 0, 0, 0, 'Datos de prueba'
    FROM proveedores p, departamentos d WHERE p.codigo = p_proveedor AND d.codigo = 'DEMO-COMPRAS'
    RETURNING id INTO v_oc;

    FOR i IN 1 .. array_length(p_skus, 1) LOOP
        SELECT id, costo_referencia, tasa_impuesto INTO v_prod FROM productos WHERE sku = p_skus[i];
        INSERT INTO detalles_orden_compra(orden_compra_id, producto_id, cantidad, precio_unitario, descuento_pct, tasa_impuesto)
        VALUES (v_oc, v_prod.id, p_cant[i], v_prod.costo_referencia, 0, v_prod.tasa_impuesto);
        v_base := p_cant[i] * v_prod.costo_referencia;
        v_sub := v_sub + round(v_base, 2);
        v_imp := v_imp + round(v_base * v_prod.tasa_impuesto / 100, 2);
    END LOOP;
    UPDATE ordenes_compra SET subtotal = v_sub, impuestos = v_imp, total = v_sub + v_imp WHERE id = v_oc;
    IF p_recibir = 0 THEN RETURN; END IF;

    -- Recepción: misma secuencia que InventarioService.registrarEntradaRecepcion.
    INSERT INTO recepciones_compra(folio, orden_compra_id, almacen_id, registrada_por_usuario_id, clave_idempotencia,
                                   fecha, estado, referencia_externa)
    VALUES (pg_temp.folio('RC', 'recepcion_compra_folio_seq', 12), v_oc, v_alm, p_creador,
            'EXPO-RC-' || v_oc, v_fecha_rc, 'PENDIENTE', 'Remisión demo ' || v_oc)
    RETURNING id INTO v_rc;
    FOR v_prod IN SELECT * FROM detalles_orden_compra WHERE orden_compra_id = v_oc ORDER BY id LOOP
        v_det := v_prod.id;
        v_acep := CASE WHEN p_recibir >= 1 THEN v_prod.cantidad ELSE greatest(1, floor(v_prod.cantidad * p_recibir)) END;
        INSERT INTO detalles_recepcion(recepcion_id, detalle_orden_compra_id, cantidad_recibida, cantidad_aceptada,
                                       cantidad_rechazada, precio_unitario_recibido)
        VALUES (v_rc, v_det, v_acep, v_acep, 0, v_prod.precio_unitario) RETURNING id INTO v_dr;

        INSERT INTO existencias(producto_id, almacen_id) VALUES (v_prod.producto_id, v_alm) ON CONFLICT DO NOTHING;
        SELECT cantidad_fisica, costo_promedio INTO v_stock FROM existencias
        WHERE producto_id = v_prod.producto_id AND almacen_id = v_alm FOR UPDATE;
        -- ValoracionInventario.entrada: promedio ponderado a 4 decimales, HALF_UP.
        v_prom := round((v_stock.cantidad_fisica * v_stock.costo_promedio + v_acep * v_prod.precio_unitario)
                        / (v_stock.cantidad_fisica + v_acep), 4);
        UPDATE existencias SET cantidad_fisica = cantidad_fisica + v_acep, costo_promedio = v_prom, version = version + 1
        WHERE producto_id = v_prod.producto_id AND almacen_id = v_alm;
        INSERT INTO movimientos_inventario(producto_id, almacen_id, tipo, motivo, cantidad, costo_unitario, fecha,
                                           usuario_id, detalle_recepcion_id, clave_operacion)
        VALUES (v_prod.producto_id, v_alm, 'ENTRADA', 'RECEPCION_COMPRA', v_acep, v_prod.precio_unitario, v_fecha_rc,
                p_creador, v_dr, 'RECEPCION:' || v_dr);
        v_total_rc := v_total_rc + round(v_acep * v_prod.precio_unitario, 2);
    END LOOP;
    UPDATE recepciones_compra SET estado = 'CONFIRMADA', confirmada_en = v_fecha_rc WHERE id = v_rc;
    UPDATE ordenes_compra SET estado = CASE WHEN p_recibir >= 1 THEN 'RECIBIDA' ELSE 'PARCIALMENTE_RECIBIDA' END WHERE id = v_oc;
    PERFORM pg_temp.asiento('COMPRAS', 'RECEPCION_COMPRA', v_rc, v_fecha_rc::date, 'Recepción de compra ' || v_rc,
        'INVENTARIO-RECEPCION_COMPRA-' || v_rc, p_creador,
        ARRAY[pg_temp.cuenta_inv('INVENTARIO'), pg_temp.cuenta_inv('MERCANCIA_RECIBIDA_NO_FACTURADA')],
        ARRAY[v_total_rc, 0], ARRAY[0, v_total_rc],
        ARRAY['Recepción de compra ' || v_rc, 'Recepción de compra ' || v_rc]);
END;
$$;

-- Venta. p_etapa: BORRADOR | VIGENTE | ACEPTADA | PEDIDO | CONFIRMADO | CANCELADO | FACTURADO.
-- Solo incluye líneas con existencia disponible suficiente; sin líneas, no crea nada.
CREATE FUNCTION pg_temp.venta(p_n int, p_cliente text, p_almacen text, p_fecha timestamptz, p_skus text[],
        p_cant numeric[], p_desc numeric, p_etapa text, p_actor bigint) RETURNS void LANGUAGE plpgsql AS $$
DECLARE
    v_alm bigint; v_cli bigint; v_cot bigint; v_ped bigint; v_des bigint; v_fac bigint; v_asf bigint;
    i int; v_prod record; v_lin record; v_dd bigint; v_costo numeric; v_total_costo numeric := 0;
    v_sub numeric := 0; v_imp numeric := 0; v_base numeric; v_lineas int := 0;
    v_dia date := p_fecha::date; v_fecha_des timestamptz := p_fecha + interval '1 day';
BEGIN
    SELECT id INTO v_alm FROM almacenes WHERE codigo = p_almacen;
    SELECT id INTO v_cli FROM clientes WHERE codigo = p_cliente;
    INSERT INTO cotizaciones(folio, cliente_id, vendedor_usuario_id, fecha, vigencia_hasta, estado, subtotal, impuestos,
                             total, clave_idempotencia)
    VALUES (pg_temp.folio('COT', 'cotizacion_folio_seq', 12), v_cli, p_actor, p_fecha,
            CASE WHEN p_etapa IN ('BORRADOR', 'VIGENTE') THEN current_date + 15 ELSE v_dia + 15 END,
            'BORRADOR', 0, 0, 0, 'EXPO-COT-' || lpad(p_n::text, 3, '0'))
    RETURNING id INTO v_cot;

    FOR i IN 1 .. array_length(p_skus, 1) LOOP
        SELECT p.id, p.precio_lista, p.tasa_impuesto,
               coalesce(e.cantidad_fisica - e.cantidad_reservada, 0) AS disponible
        INTO v_prod FROM productos p
        LEFT JOIN existencias e ON e.producto_id = p.id AND e.almacen_id = v_alm
        WHERE p.sku = p_skus[i];
        CONTINUE WHEN p_etapa IN ('CONFIRMADO', 'FACTURADO') AND v_prod.disponible < p_cant[i];
        INSERT INTO detalles_cotizacion(cotizacion_id, producto_id, cantidad, precio_unitario, descuento_pct, tasa_impuesto)
        VALUES (v_cot, v_prod.id, p_cant[i], v_prod.precio_lista, p_desc, v_prod.tasa_impuesto);
        -- CalculoImportes: base con descuento; subtotal e impuesto redondeados por línea (HALF_UP).
        v_base := p_cant[i] * v_prod.precio_lista * (1 - p_desc / 100);
        v_sub := v_sub + round(v_base, 2);
        v_imp := v_imp + round(v_base * v_prod.tasa_impuesto / 100, 2);
        v_lineas := v_lineas + 1;
    END LOOP;
    IF v_lineas = 0 THEN DELETE FROM cotizaciones WHERE id = v_cot; RETURN; END IF;
    UPDATE cotizaciones SET subtotal = v_sub, impuestos = v_imp, total = v_sub + v_imp,
           estado = CASE p_etapa WHEN 'BORRADOR' THEN 'BORRADOR' WHEN 'VIGENTE' THEN 'VIGENTE' ELSE 'ACEPTADA' END
    WHERE id = v_cot;
    IF p_etapa IN ('BORRADOR', 'VIGENTE', 'ACEPTADA') THEN RETURN; END IF;

    INSERT INTO pedidos_venta(folio, cliente_id, vendedor_usuario_id, cotizacion_id, almacen_id, creado_por_usuario_id,
                              canal, modalidad, fecha, estado, subtotal, impuestos, total, clave_idempotencia)
    VALUES (pg_temp.folio('PED', 'pedido_venta_folio_seq', 12), v_cli, p_actor, v_cot, v_alm, p_actor,
            'INTERNO', 'CONTADO', p_fecha + interval '2 hours', 'BORRADOR', v_sub, v_imp, v_sub + v_imp,
            'EXPO-PED-' || lpad(p_n::text, 3, '0'))
    RETURNING id INTO v_ped;
    INSERT INTO detalles_pedido(pedido_id, producto_id, cantidad, cantidad_reservada, cantidad_despachada,
                                precio_unitario, descuento_pct, tasa_impuesto)
    SELECT v_ped, producto_id, cantidad, 0, 0, precio_unitario, descuento_pct, tasa_impuesto
    FROM detalles_cotizacion WHERE cotizacion_id = v_cot ORDER BY id;
    IF p_etapa = 'PEDIDO' THEN RETURN; END IF;
    IF p_etapa = 'CANCELADO' THEN
        UPDATE pedidos_venta SET estado = 'CANCELADO', motivo_cancelacion = 'El cliente pospuso la compra',
               cancelado_por_usuario_id = p_actor, cancelado_en = p_fecha + interval '1 day' WHERE id = v_ped;
        RETURN;
    END IF;

    -- Confirmación: reserva toda la cantidad pedida.
    UPDATE pedidos_venta SET estado = 'CONFIRMADO' WHERE id = v_ped;
    FOR v_lin IN SELECT * FROM detalles_pedido WHERE pedido_id = v_ped ORDER BY id LOOP
        UPDATE existencias SET cantidad_reservada = cantidad_reservada + v_lin.cantidad, version = version + 1
        WHERE producto_id = v_lin.producto_id AND almacen_id = v_alm;
        UPDATE detalles_pedido SET cantidad_reservada = cantidad WHERE id = v_lin.id;
    END LOOP;
    IF p_etapa = 'CONFIRMADO' THEN RETURN; END IF;

    -- Despacho total: misma secuencia que InventarioService.registrarSalidaDespacho.
    INSERT INTO despachos(folio, pedido_id, almacen_id, registrado_por_usuario_id, fecha, estado, clave_idempotencia)
    VALUES (pg_temp.folio('DES', 'despacho_folio_seq', 12), v_ped, v_alm, p_actor, v_fecha_des, 'BORRADOR',
            'EXPO-DES-' || lpad(p_n::text, 3, '0'))
    RETURNING id INTO v_des;
    FOR v_lin IN SELECT * FROM detalles_pedido WHERE pedido_id = v_ped ORDER BY id LOOP
        INSERT INTO detalles_despacho(despacho_id, detalle_pedido_id, cantidad) VALUES (v_des, v_lin.id, v_lin.cantidad)
        RETURNING id INTO v_dd;
        SELECT costo_promedio INTO v_costo FROM existencias
        WHERE producto_id = v_lin.producto_id AND almacen_id = v_alm FOR UPDATE;
        UPDATE detalles_despacho SET costo_unitario = v_costo WHERE id = v_dd;
        UPDATE existencias SET cantidad_fisica = cantidad_fisica - v_lin.cantidad,
               cantidad_reservada = cantidad_reservada - v_lin.cantidad, version = version + 1
        WHERE producto_id = v_lin.producto_id AND almacen_id = v_alm;
        UPDATE detalles_pedido SET cantidad_reservada = cantidad_reservada - v_lin.cantidad,
               cantidad_despachada = cantidad_despachada + v_lin.cantidad WHERE id = v_lin.id;
        INSERT INTO movimientos_inventario(producto_id, almacen_id, tipo, motivo, cantidad, costo_unitario, fecha,
                                           usuario_id, detalle_despacho_id, clave_operacion)
        VALUES (v_lin.producto_id, v_alm, 'SALIDA', 'DESPACHO_VENTA', v_lin.cantidad, v_costo, v_fecha_des,
                p_actor, v_dd, 'DESPACHO:' || v_dd);
        v_total_costo := v_total_costo + round(v_lin.cantidad * v_costo, 2);
    END LOOP;
    UPDATE despachos SET estado = 'CONFIRMADO' WHERE id = v_des;
    UPDATE pedidos_venta SET estado = 'DESPACHADO' WHERE id = v_ped;
    PERFORM pg_temp.asiento('VENTAS', 'DESPACHO_VENTA', v_des, v_fecha_des::date, 'Costo de despacho ' || v_des,
        'INVENTARIO-DESPACHO_VENTA-' || v_des, p_actor,
        ARRAY[pg_temp.cuenta_inv('COSTO_DE_VENTAS'), pg_temp.cuenta_inv('INVENTARIO')],
        ARRAY[v_total_costo, 0], ARRAY[0, v_total_costo],
        ARRAY['Costo de despacho ' || v_des, 'Costo de despacho ' || v_des]);

    -- Factura emitida (contado: vence el mismo día), integración contable y CxC.
    INSERT INTO facturas_venta(folio, pedido_id, cliente_id, emitida_por_usuario_id, fecha_emision, fecha_vencimiento,
                               subtotal, impuestos, total, estado, clave_idempotencia)
    VALUES (pg_temp.folio('FAC', 'factura_venta_folio_seq', 12), v_ped, v_cli, p_actor, v_fecha_des::date,
            v_fecha_des::date, v_sub, v_imp, v_sub + v_imp, 'BORRADOR', 'EXPO-FAC-' || lpad(p_n::text, 3, '0'))
    RETURNING id INTO v_fac;
    INSERT INTO detalles_factura_venta(factura_venta_id, detalle_pedido_id, producto_id, cantidad, precio_unitario,
                                       descuento_pct, tasa_impuesto, subtotal, impuestos, total)
    SELECT v_fac, l.id, l.producto_id, l.cantidad, l.precio_unitario, l.descuento_pct, l.tasa_impuesto, x.sub, x.imp, x.sub + x.imp
    FROM detalles_pedido l
    CROSS JOIN LATERAL (SELECT round(l.cantidad * l.precio_unitario * (1 - l.descuento_pct / 100), 2) AS sub,
                               round(l.cantidad * l.precio_unitario * (1 - l.descuento_pct / 100) * l.tasa_impuesto / 100, 2) AS imp) x
    WHERE l.pedido_id = v_ped ORDER BY l.id;
    UPDATE facturas_venta SET estado = 'EMITIDA' WHERE id = v_fac;
    INSERT INTO integracion_factura_venta_contabilidad(factura_venta_id, emitida_en) VALUES (v_fac, v_fecha_des);
    v_asf := pg_temp.asiento('VENTAS', 'FACTURA_VENTA', v_fac, v_fecha_des::date,
        'Factura de venta ' || (SELECT folio FROM facturas_venta WHERE id = v_fac), 'VENTAS-FACTURA-' || v_fac, p_actor,
        ARRAY[pg_temp.cuenta_fv('CLIENTES_POR_COBRAR'), pg_temp.cuenta_fv('VENTAS'), pg_temp.cuenta_fv('IMPUESTOS_TRASLADADOS')],
        ARRAY[v_sub + v_imp, 0, 0], ARRAY[0, v_sub, v_imp],
        ARRAY['Saldo de factura', 'Venta neta', 'Impuestos trasladados']);
    UPDATE integracion_factura_venta_contabilidad
    SET estado = 'CONTABILIZADA', asiento_contable_id = v_asf, fecha_contable = v_fecha_des::date, intentos = intentos + 1,
        ultima_fecha_intentada = v_fecha_des::date, ultimo_intento_por_usuario_id = p_actor, contabilizada_en = v_fecha_des
    WHERE factura_venta_id = v_fac;
    INSERT INTO cuentas_por_cobrar(factura_venta_id, cliente_id, monto_original, fecha_emision, fecha_vencimiento)
    SELECT id, cliente_id, total, fecha_emision, fecha_vencimiento FROM facturas_venta WHERE id = v_fac;
END;
$$;

-- Factura de proveedor validada contra una orden totalmente recibida, con su cuenta por pagar.
CREATE FUNCTION pg_temp.factura_proveedor(p_oc bigint, p_fecha date, p_actor bigint) RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE v_oc ordenes_compra%ROWTYPE; v_fac bigint; v_as bigint; v_plazo int;
BEGIN
    SELECT * INTO STRICT v_oc FROM ordenes_compra WHERE id = p_oc AND estado = 'RECIBIDA';
    SELECT plazo_credito_dias INTO v_plazo FROM proveedores WHERE id = v_oc.proveedor_id;
    INSERT INTO facturas_proveedor(folio_interno, proveedor_id, orden_compra_id, numero_factura_proveedor, fecha_emision,
                                   fecha_vencimiento, subtotal, impuestos, total, registrada_por_usuario_id)
    VALUES (pg_temp.folio('FP', 'factura_proveedor_folio_seq', 12), v_oc.proveedor_id, p_oc, 'EXPO-' || p_oc, p_fecha,
            p_fecha + v_plazo, v_oc.subtotal, v_oc.impuestos, v_oc.total, p_actor)
    RETURNING id INTO v_fac;
    INSERT INTO detalles_factura_proveedor(factura_proveedor_id, detalle_orden_compra_id, cantidad_facturada, precio_unitario,
                                           descuento_pct, tasa_impuesto, subtotal, impuestos, total)
    SELECT v_fac, d.id, d.cantidad, d.precio_unitario, d.descuento_pct, d.tasa_impuesto, x.sub, x.imp, x.sub + x.imp
    FROM detalles_orden_compra d
    CROSS JOIN LATERAL (SELECT round(d.cantidad * d.precio_unitario * (1 - d.descuento_pct / 100), 2) AS sub,
                               round(d.cantidad * d.precio_unitario * (1 - d.descuento_pct / 100) * d.tasa_impuesto / 100, 2) AS imp) x
    WHERE d.orden_compra_id = p_oc ORDER BY d.id;
    v_as := pg_temp.asiento('COMPRAS', 'FACTURA_PROVEEDOR', v_fac, p_fecha, 'Factura de proveedor ' || v_fac,
        'PROVEEDOR-FACTURA-' || v_fac, p_actor,
        ARRAY[pg_temp.cuenta_inv('MERCANCIA_RECIBIDA_NO_FACTURADA'),
              (SELECT cuenta_contable_id FROM configuracion_cuentas_factura_proveedor WHERE concepto = 'IVA_ACREDITABLE'),
              (SELECT cuenta_contable_id FROM configuracion_cuentas_factura_proveedor WHERE concepto = 'CUENTAS_POR_PAGAR')],
        ARRAY[v_oc.subtotal, v_oc.impuestos, 0], ARRAY[0, 0, v_oc.total],
        ARRAY['Liberar mercancía recibida no facturada', 'Impuesto acreditable', 'Obligación con proveedor']);
    UPDATE facturas_proveedor SET estado = 'VALIDADA', validada_por_usuario_id = p_actor, validada_en = p_fecha + time '17:00',
           asiento_contable_id = v_as WHERE id = v_fac;
    INSERT INTO cuentas_por_pagar(factura_proveedor_id, proveedor_id, asiento_contable_id, monto_original, fecha_emision, fecha_vencimiento)
    SELECT id, proveedor_id, v_as, total, fecha_emision, fecha_vencimiento FROM facturas_proveedor WHERE id = v_fac;
    RETURN v_fac;
END;
$$;

-- Pago total por transferencia de la cuenta por pagar de una factura.
CREATE FUNCTION pg_temp.pago(p_factura bigint, p_fecha date, p_actor bigint) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_cxp cuentas_por_pagar%ROWTYPE; v_pago bigint; v_as bigint; v_clave text;
BEGIN
    SELECT * INTO STRICT v_cxp FROM cuentas_por_pagar WHERE factura_proveedor_id = p_factura;
    INSERT INTO pagos_proveedor(folio, proveedor_id, fecha_pago, monto, medio, referencia, clave_idempotencia, estado, registrado_por_usuario_id)
    VALUES (pg_temp.folio('PP', 'pago_proveedor_folio_seq', 10), v_cxp.proveedor_id, p_fecha + time '12:00', v_cxp.monto_original,
            'TRANSFERENCIA', 'Transferencia demo', 'EXPO-PAGO-' || p_factura, 'REGISTRADO', p_actor)
    RETURNING id INTO v_pago;
    v_clave := 'PAGO-' || v_pago || '-' || v_cxp.id;
    INSERT INTO aplicaciones_pago_proveedor(pago_proveedor_id, cuenta_por_pagar_id, monto_aplicado, aplicado_por_usuario_id,
                                            clave_idempotencia, huella_solicitud)
    VALUES (v_pago, v_cxp.id, v_cxp.monto_original, p_actor, v_clave,
            encode(sha256(convert_to(v_clave || '|' || trim_scale(v_cxp.monto_original), 'UTF8')), 'hex'));
    v_as := pg_temp.asiento('CONTABILIDAD', 'PAGO_PROVEEDOR', v_pago, p_fecha, 'Pago a proveedor ' || v_pago,
        'PAGO-PROVEEDOR-' || v_pago, p_actor,
        ARRAY[(SELECT cuenta_contable_id FROM partidas_asiento WHERE asiento_id = v_cxp.asiento_contable_id AND haber = v_cxp.monto_original),
              (SELECT cuenta_fondos_id FROM configuracion_cuenta_pago_proveedor WHERE id = 1)],
        ARRAY[v_cxp.monto_original, 0], ARRAY[0, v_cxp.monto_original], ARRAY['Pago a proveedor', 'Salida de fondos']);
    UPDATE pagos_proveedor SET estado = 'CONFIRMADO', asiento_contable_id = v_as, fecha_contable = p_fecha,
           confirmado_por_usuario_id = p_actor, confirmado_en = p_fecha + time '12:30' WHERE id = v_pago;
END;
$$;

-- Cobro por transferencia: registrar, confirmar (fondos/anticipo) y aplicar (anticipo/cuenta por cobrar).
CREATE FUNCTION pg_temp.cobro(p_cxc bigint, p_monto numeric, p_fecha date, p_actor bigint) RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_cxc cuentas_por_cobrar%ROWTYPE; v_cfg configuracion_cuentas_cobro%ROWTYPE; v_cobro bigint; v_folio text; v_ap bigint; v_as bigint; v_clave text;
BEGIN
    SELECT * INTO STRICT v_cxc FROM cuentas_por_cobrar WHERE id = p_cxc;
    SELECT * INTO STRICT v_cfg FROM configuracion_cuentas_cobro WHERE medio = 'TRANSFERENCIA';
    v_clave := 'EXPO-COBRO-' || p_cxc;
    INSERT INTO cobros_clientes(folio, cliente_id, fecha, monto, medio, referencia, registrado_por_usuario_id, clave_idempotencia, estado)
    VALUES (pg_temp.folio('CB', 'cobro_cliente_folio_seq', 10), v_cxc.cliente_id, p_fecha + time '11:00', p_monto, 'TRANSFERENCIA',
            'Transferencia demo', p_actor, v_clave, 'REGISTRADO')
    RETURNING id, folio INTO v_cobro, v_folio;
    v_as := pg_temp.asiento('CONTABILIDAD', 'COBRO_CLIENTE', v_cobro, p_fecha, 'Confirmación de cobro ' || v_folio,
        'COBRO-CONFIRMAR-' || v_cobro, p_actor, ARRAY[v_cfg.cuenta_fondos_id, v_cfg.cuenta_anticipos_id],
        ARRAY[p_monto, 0], ARRAY[0, p_monto], ARRAY['Fondos recibidos ' || v_folio, 'Anticipo de cliente ' || v_folio]);
    UPDATE cobros_clientes SET estado = 'CONFIRMADO', asiento_contable_id = v_as, fecha_contable = p_fecha,
           confirmado_por_usuario_id = p_actor, confirmado_en = p_fecha + time '11:10' WHERE id = v_cobro;
    INSERT INTO aplicaciones_cobro(cobro_id, cuenta_por_cobrar_id, monto_aplicado, fecha_aplicacion, aplicado_por_usuario_id,
                                   clave_idempotencia, huella_solicitud)
    VALUES (v_cobro, p_cxc, p_monto, p_fecha + time '11:20', p_actor, v_clave,
            encode(sha256(convert_to(v_cobro || '|' || p_cxc || '|' || trim_scale(p_monto) || '|' || p_fecha, 'UTF8')), 'hex'))
    RETURNING id INTO v_ap;
    v_as := pg_temp.asiento('CONTABILIDAD', 'APLICACION_COBRO', v_ap, p_fecha, 'Aplicación de cobro ' || v_folio,
        'COBRO-APLICACION-' || v_clave, p_actor, ARRAY[v_cfg.cuenta_anticipos_id, pg_temp.cuenta_fv('CLIENTES_POR_COBRAR')],
        ARRAY[p_monto, 0], ARRAY[0, p_monto], ARRAY['Aplicación de anticipo ' || v_folio, 'Aplicación a cuenta por cobrar ' || p_cxc]);
    UPDATE aplicaciones_cobro SET asiento_contable_id = v_as WHERE id = v_ap;
END;
$$;

-- ---------------------------------------------------------------------------
-- 6. Operaciones del mes en curso, capital, cobros, facturas de proveedor y pago (una sola vez)
-- ---------------------------------------------------------------------------
DO $$
DECLARE
    v_admin bigint := (SELECT id FROM _admin);
    v_compras bigint; v_gerencia bigint; v_ventas bigint; v_conta bigint;
    v_mes date := date_trunc('month', current_date)::date;
    v_ref record; v_f bigint; r record; i int := 0;
BEGIN
    IF EXISTS (SELECT 1 FROM asientos_contables WHERE clave_idempotencia = 'EXPO-CAPITAL') THEN
        RAISE NOTICE 'Las operaciones de presentación ya estaban cargadas; no se repiten.';
        RETURN;
    END IF;
    v_compras  := coalesce((SELECT id FROM usuarios WHERE username = 'compras.demo'), v_admin);
    v_gerencia := coalesce((SELECT id FROM usuarios WHERE username = 'gerencia.demo'), v_admin);
    v_ventas   := coalesce((SELECT id FROM usuarios WHERE username = 'ventas.demo'), v_admin);
    v_conta    := coalesce((SELECT id FROM usuarios WHERE username = 'contabilidad.demo'), v_admin);

    -- Capital inicial, para que la cuenta de bancos no quede en negativo al pagar.
    PERFORM pg_temp.asiento('MANUAL', 'MANUAL', NULL,
        (SELECT min(fecha_inicio) FROM periodos_contables WHERE estado = 'ABIERTO'), 'Aportación de capital inicial',
        'EXPO-CAPITAL', v_conta,
        ARRAY[(SELECT id FROM cuentas_contables WHERE codigo = 'DEMO-1100'), (SELECT id FROM cuentas_contables WHERE codigo = 'DEMO-3100')],
        ARRAY[500000, 0], ARRAY[0, 500000], ARRAY['Depósito en bancos', 'Aportación de socios']);

    -- Compras y ventas del mes, solo si todavía no hay ninguna factura en él.
    IF NOT EXISTS (SELECT 1 FROM facturas_venta WHERE fecha_emision >= v_mes) THEN
        IF v_mes + 4 < current_date THEN
            PERFORM pg_temp.compra('DEMO-PROV-001', v_mes + time '10:00', ARRAY['DEMO-CPU-001', 'DEMO-RAM-001'],
                ARRAY[10, 20]::numeric[], NULL, 1, v_compras, v_gerencia);
            PERFORM pg_temp.compra('DEMO-PROV-004', v_mes + time '12:00', ARRAY['DEMO-SWI-001', 'DEMO-ROU-001'],
                ARRAY[4, 4]::numeric[], NULL, 1, v_compras, v_gerencia);
            SELECT max(id) INTO v_f FROM ordenes_compra WHERE estado = 'RECIBIDA';
            PERFORM pg_temp.factura_proveedor(v_f, v_mes + 4, v_conta);
        END IF;
        FOR r IN SELECT * FROM (VALUES
            (901, 'DEMO-CLI-003', 4, 'DEMO-CPU-001,DEMO-RAM-001,DEMO-SSD-001', ARRAY[3, 6, 3]::numeric[]),
            (902, 'DEMO-CLI-005', 6, 'DEMO-MON-001,DEMO-TEC-001,DEMO-MOU-001', ARRAY[4, 4, 6]::numeric[]),
            (903, 'DEMO-CLI-006', 8, 'DEMO-GPU-001,DEMO-SSD-002', ARRAY[2, 3]::numeric[]),
            (904, 'DEMO-CLI-008', 10, 'DEMO-SWI-001,DEMO-AP-001,DEMO-CAB-001', ARRAY[2, 3, 10]::numeric[])
            ) AS x(n, cliente, dia, skus, cant) LOOP
            CONTINUE WHEN v_mes + r.dia + 1 >= current_date;
            PERFORM pg_temp.venta(r.n, r.cliente, 'DEMO-CEDIS', v_mes + r.dia + time '11:00',
                string_to_array(r.skus, ','), r.cant, 0, 'FACTURADO', v_ventas);
        END LOOP;
    END IF;

    -- Mes completo, abierto y anterior al actual: en él se registran cobros, facturas de
    -- proveedor y un pago, y se clasifican sus partidas para mostrar el flujo de efectivo.
    SELECT * INTO v_ref FROM periodos_contables
    WHERE estado = 'ABIERTO' AND fecha_fin < v_mes AND fecha_inicio = date_trunc('month', fecha_inicio)::date
      AND fecha_fin = (date_trunc('month', fecha_inicio) + interval '1 month - 1 day')::date
    ORDER BY fecha_inicio DESC LIMIT 1;
    IF NOT FOUND THEN
        RAISE NOTICE 'No hay un mes completo abierto antes del actual; se omiten cobros y pagos de muestra.';
        RETURN;
    END IF;
    FOR r IN SELECT c.* FROM cuentas_por_cobrar c
             WHERE c.fecha_emision < v_ref.fecha_inicio AND NOT EXISTS (SELECT 1 FROM aplicaciones_cobro a WHERE a.cuenta_por_cobrar_id = c.id)
             ORDER BY c.fecha_emision, c.id LIMIT 4 LOOP
        i := i + 1;
        PERFORM pg_temp.cobro(r.id, CASE WHEN i = 4 THEN round(r.monto_original / 2, 2) ELSE r.monto_original END,
                              v_ref.fecha_inicio + 5 * i, v_conta);
    END LOOP;
    i := 0;
    FOR r IN SELECT o.id FROM ordenes_compra o
             WHERE o.estado = 'RECIBIDA' AND NOT EXISTS (SELECT 1 FROM facturas_proveedor f WHERE f.orden_compra_id = o.id)
               AND (SELECT max(rc.fecha) FROM recepciones_compra rc WHERE rc.orden_compra_id = o.id) < v_ref.fecha_inicio
             ORDER BY o.id LIMIT 2 LOOP
        i := i + 1;
        v_f := pg_temp.factura_proveedor(r.id, v_ref.fecha_inicio + 2 + i, v_conta);
        IF i = 1 THEN PERFORM pg_temp.pago(v_f, v_ref.fecha_inicio + 20, v_conta); END IF;
    END LOOP;
    INSERT INTO clasificaciones_flujo_partida(partida_asiento_id, clasificacion, registrado_por_usuario_id)
    SELECT p.id, CASE WHEN a.origen_tipo IN ('COBRO_CLIENTE', 'PAGO_PROVEEDOR') THEN 'OPERACION' ELSE 'NO_MONETARIO' END, v_conta
    FROM partidas_asiento p
    JOIN asientos_contables a ON a.id = p.asiento_id
    JOIN cuentas_contables c ON c.id = p.cuenta_contable_id
    WHERE a.periodo_id = v_ref.id AND a.estado = 'CONTABILIZADO' AND a.origen_modulo <> 'MANUAL' AND c.codigo <> 'DEMO-1100'
      AND NOT EXISTS (SELECT 1 FROM clasificaciones_flujo_partida f WHERE f.partida_asiento_id = p.id AND f.anulada_en IS NULL);
    RAISE NOTICE 'Cobros, facturas de proveedor, pago y flujo de efectivo cargados en el periodo % a %.', v_ref.fecha_inicio, v_ref.fecha_fin;
END;
$$;

-- ---------------------------------------------------------------------------
-- 7. Verificación: si algo no cuadra, falla y no se guarda nada
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM periodos_contables WHERE estado = 'ABIERTO' AND current_date BETWEEN fecha_inicio AND fecha_fin) THEN
        RAISE EXCEPTION 'No quedó un periodo abierto para hoy.';
    END IF;
    IF EXISTS (SELECT 1 FROM existencias e WHERE e.cantidad_fisica <> coalesce((
            SELECT sum(CASE WHEN m.tipo = 'ENTRADA' THEN m.cantidad ELSE -m.cantidad END)
            FROM movimientos_inventario m WHERE m.producto_id = e.producto_id AND m.almacen_id = e.almacen_id), 0)) THEN
        RAISE EXCEPTION 'Existencias no cuadran con el kardex';
    END IF;
    IF EXISTS (SELECT 1 FROM asientos_contables a JOIN partidas_asiento p ON p.asiento_id = a.id
               WHERE a.estado = 'CONTABILIZADO' GROUP BY a.id HAVING sum(p.debe) <> sum(p.haber)) THEN
        RAISE EXCEPTION 'Hay asientos desbalanceados';
    END IF;
END;
$$;

COMMIT;

-- Resumen: lo que se puede usar en la demostración.
-- id_cliente es el número que pide el filtro de Contabilidad > CxC y cobros.
SELECT right(c.codigo, 1) AS juego, c.id AS id_cliente, c.nombre_razon_social AS cliente,
       string_agg(p.sku || ' (id ' || p.id || ')', ', ' ORDER BY p.sku) AS articulos,
       CASE WHEN EXISTS (SELECT 1 FROM ordenes_compra o JOIN proveedores v ON v.id = o.proveedor_id
                         WHERE v.codigo = 'EXPO-PROV-' || right(c.codigo, 1)) THEN 'YA USADO' ELSE 'sin usar' END AS estado
FROM clientes c JOIN productos p ON p.sku LIKE 'EXPO-%-' || right(c.codigo, 1)
WHERE c.codigo LIKE 'EXPO-CLI-%' GROUP BY c.id ORDER BY 1;
SELECT fecha_inicio, fecha_fin, estado FROM periodos_contables ORDER BY fecha_inicio;
SELECT u.username AS cuenta, r.nombre AS rol, u.activo FROM usuarios u
JOIN usuarios_roles ur ON ur.usuario_id = u.id JOIN roles r ON r.id = ur.rol_id
WHERE u.username LIKE '%.demo' ORDER BY 1;
