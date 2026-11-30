-- TechSupply ERP - datos de prueba con historia operativa (≈5 meses)
--
-- Requisitos (base local o de pruebas, NUNCA producción):
--   1. Base migrada hasta V25 (arrancar el backend una vez basta).
--   2. Un usuario activo con rol ADMINISTRADOR (bootstrap del backend).
--   3. database/demo_seed.sql ya ejecutado (catálogos DEMO y configuración contable).
--
-- Uso:
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/demo_seed.sql
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/demo_datos_prueba.sql
--
-- Qué carga:
--   * Catálogos adicionales (categorías, proveedores, 13 productos, 5 clientes) y
--     mínimos por almacén; no crea ni modifica usuarios, roles ni permisos.
--   * Periodos contables mensuales que faltan desde hace 4 meses hasta ayer
--     (sin solapar ni reabrir periodos existentes).
--   * Órdenes de compra en todos los estados del flujo; las enviadas se reciben
--     con su movimiento de entrada, costo promedio y asiento contable.
--   * Cotizaciones, pedidos, reservas, despachos y facturas emitidas con su asiento
--     de costo de ventas, asiento de factura y cuenta por cobrar.
--
-- Los documentos siguen exactamente las reglas que aplica el backend (folios de las
-- secuencias, claves de operación, promedio ponderado, redondeo HALF_UP y asientos
-- equilibrados) y pasan todos los triggers de integridad de la base. No genera
-- eventos de auditoría: la auditoría registra solo acciones reales de usuarios.
--
-- Es repetible: los catálogos usan ON CONFLICT DO NOTHING y la historia operativa
-- se carga una sola vez (marca: cotización con clave DEMO-DATOS-COT-001).
-- Todo corre en una transacción: si algo falla, no queda nada a medias.

BEGIN;
SET LOCAL TIME ZONE 'America/Mexico_City';

-- ---------------------------------------------------------------------------
-- 0. Precondiciones
-- ---------------------------------------------------------------------------
CREATE TEMP TABLE _ctx ON COMMIT DROP AS
SELECT u.id AS actor_id
FROM usuarios u
JOIN usuarios_roles ur ON ur.usuario_id = u.id
JOIN roles r ON r.id = ur.rol_id
WHERE u.activo AND r.activo AND r.codigo = 'ADMINISTRADOR'
ORDER BY u.id
LIMIT 1;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM _ctx) THEN
        RAISE EXCEPTION 'Se requiere un usuario activo con rol ADMINISTRADOR.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM almacenes WHERE codigo = 'DEMO-CEDIS')
       OR (SELECT count(*) FROM configuracion_cuentas_inventario
           WHERE concepto IN ('INVENTARIO','MERCANCIA_RECIBIDA_NO_FACTURADA','COSTO_DE_VENTAS')) <> 3
       OR (SELECT count(*) FROM configuracion_cuentas_factura_venta) <> 3 THEN
        RAISE EXCEPTION 'Ejecute primero database/demo_seed.sql (catálogos y configuración contable).';
    END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- 1. Catálogos adicionales (idempotentes)
-- ---------------------------------------------------------------------------
INSERT INTO categorias_producto(codigo, nombre, descripcion) VALUES
    ('DEMO-REDES', 'Redes demo', 'Catálogo ficticio para pruebas locales'),
    ('DEMO-ENERGIA', 'Energía y respaldo demo', 'Catálogo ficticio para pruebas locales')
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO proveedores(codigo, nombre_razon_social, contacto, correo, telefono, direccion, plazo_credito_dias) VALUES
    ('DEMO-PROV-004', 'Redes y Conectividad Demo Sur', 'Contacto de prueba', 'ventas-sur@example.invalid', '5550000104', 'Domicilio ficticio para demo', 30),
    ('DEMO-PROV-005', 'Energía Confiable Demo', 'Contacto de prueba', 'contacto-energia@example.invalid', '5550000105', 'Domicilio ficticio para demo', 45)
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO productos(sku, nombre, descripcion, unidad_medida, categoria_id, proveedor_principal_id,
                      precio_lista, costo_referencia, tasa_impuesto, punto_reorden, cantidad_reorden)
SELECT v.sku, v.nombre, 'Producto ficticio para pruebas', 'PIEZA', c.id, p.id, v.precio, v.costo, 16, v.reorden, v.lote
FROM (VALUES
    ('DEMO-CPU-002', 'Procesador demo 8 núcleos',          'DEMO-COMPONENTES',    'DEMO-PROV-001', 4650.00::numeric, 3500.00::numeric, 3.000::numeric, 8.000::numeric),
    ('DEMO-RAM-002', 'Memoria RAM demo 32 GB',             'DEMO-COMPONENTES',    'DEMO-PROV-001', 1490.00, 1020.00, 4.000, 15.000),
    ('DEMO-MBO-001', 'Tarjeta madre demo ATX',             'DEMO-COMPONENTES',    'DEMO-PROV-002', 2890.00, 2050.00, 3.000, 6.000),
    ('DEMO-GPU-001', 'Tarjeta gráfica demo 8 GB',          'DEMO-COMPONENTES',    'DEMO-PROV-002', 7900.00, 6100.00, 2.000, 4.000),
    ('DEMO-SSD-002', 'Unidad SSD demo 2 TB NVMe',          'DEMO-ALMACENAMIENTO', 'DEMO-PROV-002', 2350.00, 1650.00, 4.000, 10.000),
    ('DEMO-HDD-001', 'Disco duro demo 4 TB',               'DEMO-ALMACENAMIENTO', 'DEMO-PROV-002', 1890.00, 1310.00, 3.000, 8.000),
    ('DEMO-TEC-001', 'Teclado mecánico demo',              'DEMO-PERIFERICOS',    'DEMO-PROV-003',  990.00,  610.00, 6.000, 20.000),
    ('DEMO-MOU-001', 'Mouse inalámbrico demo',             'DEMO-PERIFERICOS',    'DEMO-PROV-003',  420.00,  240.00, 10.000, 30.000),
    ('DEMO-SWI-001', 'Switch demo 24 puertos',             'DEMO-REDES',          'DEMO-PROV-004', 3950.00, 2800.00, 2.000, 4.000),
    ('DEMO-ROU-001', 'Router demo empresarial',            'DEMO-REDES',          'DEMO-PROV-004', 2650.00, 1850.00, 2.000, 5.000),
    ('DEMO-AP-001',  'Punto de acceso demo Wi-Fi 6',       'DEMO-REDES',          'DEMO-PROV-004', 1780.00, 1190.00, 3.000, 8.000),
    ('DEMO-UPS-001', 'No break demo 1500 VA',              'DEMO-ENERGIA',        'DEMO-PROV-005', 3150.00, 2250.00, 2.000, 5.000),
    ('DEMO-REG-001', 'Regulador demo 8 contactos',         'DEMO-ENERGIA',        'DEMO-PROV-005',  690.00,  430.00, 5.000, 15.000)
) AS v(sku, nombre, categoria, proveedor, precio, costo, reorden, lote)
JOIN categorias_producto c ON c.codigo = v.categoria
JOIN proveedores p ON p.codigo = v.proveedor
ON CONFLICT (sku) DO NOTHING;

INSERT INTO clientes(codigo, nombre_razon_social, correo, telefono, direccion, limite_credito, plazo_credito_dias) VALUES
    ('DEMO-CLI-004', 'Consultoría Digital Demo',      'compras-consultoria@example.invalid', '5550000204', 'Domicilio ficticio para demo', 0, 0),
    ('DEMO-CLI-005', 'Escuela Técnica Demo',          'adquisiciones-escuela@example.invalid', '5550000205', 'Domicilio ficticio para demo', 0, 0),
    ('DEMO-CLI-006', 'Hospital Regional Demo',        'sistemas-hospital@example.invalid', '5550000206', 'Domicilio ficticio para demo', 0, 0),
    ('DEMO-CLI-007', 'Despacho Contable Demo',        'oficina-despacho@example.invalid', '5550000207', 'Domicilio ficticio para demo', 0, 0),
    ('DEMO-CLI-008', 'Cadena de Tiendas Demo',        'ti-tiendas@example.invalid', '5550000208', 'Domicilio ficticio para demo', 0, 0)
ON CONFLICT (codigo) DO NOTHING;

-- Mínimos por almacén (solo los que faltan); algunos quedan por encima del stock
-- final a propósito para que la pantalla de alertas tenga casos que mostrar.
INSERT INTO minimos_producto_almacen(producto_id, almacen_id, minimo)
SELECT p.id, a.id, v.minimo
FROM (VALUES
    ('DEMO-CPU-001', 'DEMO-CEDIS', 6.000::numeric), ('DEMO-RAM-001', 'DEMO-CEDIS', 10.000),
    ('DEMO-SSD-001', 'DEMO-CEDIS', 8.000),          ('DEMO-MON-001', 'DEMO-CEDIS', 12.000),
    ('DEMO-GPU-001', 'DEMO-CEDIS', 5.000),          ('DEMO-SWI-001', 'DEMO-CEDIS', 6.000),
    ('DEMO-UPS-001', 'DEMO-CEDIS', 4.000),          ('DEMO-MOU-001', 'DEMO-CEDIS', 15.000),
    ('DEMO-CAB-001', 'DEMO-SUC-01', 25.000),        ('DEMO-TEC-001', 'DEMO-SUC-01', 8.000)
) AS v(sku, almacen, minimo)
JOIN productos p ON p.sku = v.sku
JOIN almacenes a ON a.codigo = v.almacen
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------------------
-- 2. Funciones auxiliares (temporales, desaparecen al cerrar la sesión)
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
            'DEMO-DATOS-RC-' || v_oc, v_fecha_rc, 'PENDIENTE', 'Remisión demo ' || v_oc)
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
            'BORRADOR', 0, 0, 0, 'DEMO-DATOS-COT-' || lpad(p_n::text, 3, '0'))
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
            'DEMO-DATOS-PED-' || lpad(p_n::text, 3, '0'))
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
            'DEMO-DATOS-DES-' || lpad(p_n::text, 3, '0'))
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
            v_fecha_des::date, v_sub, v_imp, v_sub + v_imp, 'BORRADOR', 'DEMO-DATOS-FAC-' || lpad(p_n::text, 3, '0'))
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

-- ---------------------------------------------------------------------------
-- 3. Historia operativa (una sola vez)
-- ---------------------------------------------------------------------------
DO $$
DECLARE
    v_actor bigint := (SELECT actor_id FROM _ctx);
    v_creador bigint;
    v_inicio date := (date_trunc('month', current_date) - interval '4 months')::date;
    v_mes date; m int; n int := 0; k int;
    v_clientes text[] := ARRAY['DEMO-CLI-001','DEMO-CLI-002','DEMO-CLI-003','DEMO-CLI-004',
                               'DEMO-CLI-005','DEMO-CLI-006','DEMO-CLI-007','DEMO-CLI-008'];
    v_canastas text[] := ARRAY[
        'DEMO-CPU-001,DEMO-RAM-001,DEMO-SSD-001', 'DEMO-MON-001,DEMO-TEC-001,DEMO-MOU-001',
        'DEMO-SWI-001,DEMO-AP-001,DEMO-CAB-001',  'DEMO-UPS-001,DEMO-REG-001,DEMO-CAB-001',
        'DEMO-CPU-002,DEMO-MBO-001,DEMO-RAM-002', 'DEMO-GPU-001,DEMO-SSD-002,DEMO-HDD-001',
        'DEMO-ROU-001,DEMO-AP-001,DEMO-SWI-001',  'DEMO-MON-001,DEMO-MOU-001,DEMO-REG-001'];
BEGIN
    IF EXISTS (SELECT 1 FROM cotizaciones WHERE clave_idempotencia = 'DEMO-DATOS-COT-001') THEN
        RAISE NOTICE 'La historia de prueba ya estaba cargada; solo se completaron catálogos.';
        RETURN;
    END IF;
    -- Segregación de funciones: si existe otro usuario activo, él crea las órdenes y el
    -- administrador las aprueba; con un solo usuario, ambos papeles recaen en él.
    SELECT coalesce((SELECT id FROM usuarios WHERE activo AND id <> v_actor ORDER BY id LIMIT 1), v_actor) INTO v_creador;

    -- Compras: dos órdenes recibidas por mes (abasto de ambos grupos de productos).
    FOR m IN 0 .. 4 LOOP
        v_mes := (v_inicio + make_interval(months => m))::date;
        IF v_mes + 1 < current_date THEN
            PERFORM pg_temp.compra('DEMO-PROV-001', v_mes + time '10:00',
                ARRAY['DEMO-CPU-001','DEMO-RAM-001','DEMO-CPU-002','DEMO-RAM-002','DEMO-MBO-001'],
                ARRAY[12, 30, 6, 16, 6]::numeric[], NULL, 1, v_creador, v_actor);
            PERFORM pg_temp.compra('DEMO-PROV-003', v_mes + time '12:00',
                ARRAY['DEMO-MON-001','DEMO-TEC-001','DEMO-MOU-001','DEMO-CAB-001'],
                ARRAY[8, 14, 24, 40]::numeric[], NULL, 1, v_creador, v_actor);
        END IF;
        IF v_mes + 9 < current_date THEN
            PERFORM pg_temp.compra('DEMO-PROV-002', v_mes + 8 + time '09:30',
                ARRAY['DEMO-SSD-001','DEMO-SSD-002','DEMO-HDD-001','DEMO-GPU-001'],
                ARRAY[14, 8, 8, 4]::numeric[], NULL, 1, v_creador, v_actor);
            PERFORM pg_temp.compra(CASE WHEN m % 2 = 0 THEN 'DEMO-PROV-004' ELSE 'DEMO-PROV-005' END, v_mes + 8 + time '11:00',
                CASE WHEN m % 2 = 0 THEN ARRAY['DEMO-SWI-001','DEMO-ROU-001','DEMO-AP-001']
                                    ELSE ARRAY['DEMO-UPS-001','DEMO-REG-001','DEMO-AP-001'] END,
                ARRAY[4, 5, 8]::numeric[], NULL, 1, v_creador, v_actor);
        END IF;
    END LOOP;

    -- Órdenes abiertas para revisar el flujo de aprobación y recepción en la demo.
    PERFORM pg_temp.compra('DEMO-PROV-004', current_date - 6 + time '10:00', ARRAY['DEMO-SWI-001','DEMO-CAB-001'],
        ARRAY[6, 50]::numeric[], NULL, 0.5, v_creador, v_actor);                        -- PARCIALMENTE_RECIBIDA
    PERFORM pg_temp.compra('DEMO-PROV-005', current_date - 3 + time '10:00', ARRAY['DEMO-UPS-001'],
        ARRAY[6]::numeric[], 'ENVIADA', 0, v_creador, v_actor);
    PERFORM pg_temp.compra('DEMO-PROV-002', current_date - 2 + time '10:00', ARRAY['DEMO-GPU-001','DEMO-SSD-002'],
        ARRAY[3, 6]::numeric[], 'APROBADA', 0, v_creador, v_actor);
    PERFORM pg_temp.compra('DEMO-PROV-001', current_date - 1 + time '10:00', ARRAY['DEMO-CPU-001','DEMO-RAM-001'],
        ARRAY[10, 20]::numeric[], 'PENDIENTE_APROBACION', 0, v_creador, v_actor);
    PERFORM pg_temp.compra('DEMO-PROV-003', current_date - 1 + time '16:00', ARRAY['DEMO-MON-001'],
        ARRAY[10]::numeric[], 'BORRADOR', 0, v_creador, v_actor);

    -- Ventas cerradas: cuatro por mes, cliente y canasta rotan para dar variedad a
    -- ABC, rotación, márgenes, antigüedad de saldos y dashboard.
    FOR m IN 0 .. 4 LOOP
        v_mes := (v_inicio + make_interval(months => m))::date;
        FOREACH k IN ARRAY ARRAY[5, 12, 19, 25] LOOP
            CONTINUE WHEN v_mes + k + 1 >= current_date;
            n := n + 1;
            PERFORM pg_temp.venta(n, v_clientes[1 + (n % 8)], 'DEMO-CEDIS', v_mes + k + time '11:00',
                string_to_array(v_canastas[1 + (n % 8)], ','),
                ARRAY[1 + (n % 3), 2 + (n % 4), 1 + (n % 2)]::numeric[],
                CASE WHEN n % 5 = 0 THEN 5 ELSE 0 END, 'FACTURADO', v_actor);
        END LOOP;
    END LOOP;

    -- Documentos abiertos en cada estado del ciclo comercial.
    PERFORM pg_temp.venta(n + 1, 'DEMO-CLI-002', 'DEMO-CEDIS', current_date - 2 + time '10:00',
        ARRAY['DEMO-CPU-001','DEMO-SSD-001'], ARRAY[2, 2]::numeric[], 0, 'CONFIRMADO', v_actor);   -- reserva activa
    PERFORM pg_temp.venta(n + 2, 'DEMO-CLI-006', 'DEMO-CEDIS', current_date - 2 + time '12:00',
        ARRAY['DEMO-UPS-001','DEMO-REG-001'], ARRAY[1, 3]::numeric[], 0, 'CONFIRMADO', v_actor);
    PERFORM pg_temp.venta(n + 3, 'DEMO-CLI-004', 'DEMO-CEDIS', current_date - 1 + time '09:00',
        ARRAY['DEMO-MON-001','DEMO-TEC-001'], ARRAY[2, 2]::numeric[], 0, 'PEDIDO', v_actor);       -- pedido en borrador
    PERFORM pg_temp.venta(n + 4, 'DEMO-CLI-007', 'DEMO-CEDIS', current_date - 5 + time '13:00',
        ARRAY['DEMO-GPU-001'], ARRAY[1]::numeric[], 0, 'CANCELADO', v_actor);
    PERFORM pg_temp.venta(n + 5, 'DEMO-CLI-005', 'DEMO-CEDIS', current_date - 1 + time '15:00',
        ARRAY['DEMO-SWI-001','DEMO-AP-001'], ARRAY[1, 4]::numeric[], 0, 'ACEPTADA', v_actor);     -- lista para pedido
    PERFORM pg_temp.venta(n + 6, 'DEMO-CLI-008', 'DEMO-CEDIS', current_date - 1 + time '17:00',
        ARRAY['DEMO-MOU-001','DEMO-TEC-001','DEMO-MON-001'], ARRAY[10, 5, 3]::numeric[], 10, 'VIGENTE', v_actor);
    PERFORM pg_temp.venta(n + 7, 'DEMO-CLI-001', 'DEMO-CEDIS', current_date + time '09:00',
        ARRAY['DEMO-ROU-001'], ARRAY[2]::numeric[], 0, 'BORRADOR', v_actor);

    RAISE NOTICE 'Historia de prueba cargada: % ventas facturadas.', n;
END;
$$;

-- ---------------------------------------------------------------------------
-- 4. Verificación: falla y revierte todo si algo quedó inconsistente
-- ---------------------------------------------------------------------------
DO $$
BEGIN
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

-- Resumen de lo que hay ahora en la base.
SELECT 'Órdenes de compra' AS documento, estado, count(*) FROM ordenes_compra GROUP BY estado
UNION ALL SELECT 'Cotizaciones', estado, count(*) FROM cotizaciones GROUP BY estado
UNION ALL SELECT 'Pedidos', estado, count(*) FROM pedidos_venta GROUP BY estado
UNION ALL SELECT 'Facturas de venta', estado, count(*) FROM facturas_venta GROUP BY estado
UNION ALL SELECT 'Asientos', estado, count(*) FROM asientos_contables GROUP BY estado
ORDER BY 1, 2;
