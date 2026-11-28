-- TechSupply ERP - datos de demostración
-- Ejecutar únicamente en una base local/de pruebas ya migrada hasta V25 y con
-- un usuario activo que tenga el rol ADMINISTRADOR. No contiene contraseñas.
--
-- El script carga datos base y configuración para que se pueda probar el flujo
-- desde la aplicación. No inserta órdenes, recepciones, movimientos, pedidos,
-- facturas ni asientos: esos documentos deben crearse por la API/UI para probar
-- validaciones, auditoría, inventario y contabilización reales.
-- Es repetible: inserta solo los códigos demo faltantes, no borra ni actualiza
-- datos existentes y conserva las configuraciones que ya estén guardadas.

BEGIN;
SET LOCAL TIME ZONE 'America/Mexico_City';

CREATE TEMP TABLE _demo_seed_context ON COMMIT DROP AS
SELECT u.id AS actor_id
FROM usuarios u
JOIN usuarios_roles ur ON ur.usuario_id = u.id
JOIN roles r ON r.id = ur.rol_id
WHERE u.activo = true AND r.activo = true AND r.codigo = 'ADMINISTRADOR'
ORDER BY u.id
LIMIT 1;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM _demo_seed_context) THEN
        RAISE EXCEPTION 'Se requiere un usuario activo con rol ADMINISTRADOR. Inicia sesión/bootstrap antes de cargar el seed.';
    END IF;
END;
$$;

-- Período de un día para la fecha local de hoy, únicamente si no existe otro.
-- No se reabre ni modifica ningún período existente.
DO $$
DECLARE
    estado_actual varchar(10);
BEGIN
    SELECT estado INTO estado_actual
    FROM periodos_contables
    WHERE current_date BETWEEN fecha_inicio AND fecha_fin;

    IF FOUND THEN
        IF estado_actual <> 'ABIERTO' THEN
            RAISE EXCEPTION 'El período de hoy está cerrado; el seed no lo reabre ni crea un período solapado.';
        END IF;
    ELSE
        INSERT INTO periodos_contables(fecha_inicio, fecha_fin, estado)
        VALUES (current_date, current_date, 'ABIERTO');
    END IF;
END;
$$;

-- Categorías de producto
INSERT INTO categorias_producto(codigo, nombre, descripcion)
VALUES
    ('DEMO-COMPONENTES', 'Componentes electrónicos demo', 'Catálogo ficticio para pruebas locales'),
    ('DEMO-PERIFERICOS', 'Periféricos demo', 'Catálogo ficticio para pruebas locales'),
    ('DEMO-ALMACENAMIENTO', 'Almacenamiento demo', 'Catálogo ficticio para pruebas locales')
ON CONFLICT (codigo) DO NOTHING;

-- Departamentos
INSERT INTO departamentos(codigo, nombre)
VALUES
    ('DEMO-COMPRAS', 'Compras demo'),
    ('DEMO-VENTAS', 'Ventas demo'),
    ('DEMO-ALMACEN', 'Almacén demo'),
    ('DEMO-CONTABILIDAD', 'Contabilidad demo')
ON CONFLICT (codigo) DO NOTHING;

-- Proveedores ficticios; no se asigna RFC real.
INSERT INTO proveedores(codigo, nombre_razon_social, contacto, correo, telefono, direccion, plazo_credito_dias)
VALUES
    ('DEMO-PROV-001', 'Suministros Electrónicos Demo Norte', 'Contacto de prueba', 'compras-norte@example.invalid', '5550000101', 'Domicilio ficticio para demo', 30),
    ('DEMO-PROV-002', 'Componentes y Cómputo Demo Centro', 'Contacto de prueba', 'ventas-centro@example.invalid', '5550000102', 'Domicilio ficticio para demo', 15),
    ('DEMO-PROV-003', 'Periféricos Demo Occidente', 'Contacto de prueba', 'contacto-occidente@example.invalid', '5550000103', 'Domicilio ficticio para demo', 0)
ON CONFLICT (codigo) DO NOTHING;

-- Almacenes
INSERT INTO almacenes(codigo, nombre, sede, ubicacion)
VALUES
    ('DEMO-CEDIS', 'Almacén demo principal', 'Sede central demo', 'Zona A'),
    ('DEMO-SUC-01', 'Almacén demo secundario', 'Sucursal demo', 'Zona B')
ON CONFLICT (codigo) DO NOTHING;

-- Productos. Las existencias comienzan en cero: se generan al confirmar una
-- recepción desde Compras, que también crea el kardex y su asiento contable.
INSERT INTO productos(
    sku, nombre, descripcion, unidad_medida, categoria_id, proveedor_principal_id,
    precio_lista, costo_referencia, tasa_impuesto, punto_reorden, cantidad_reorden
)
SELECT v.sku, v.nombre, v.descripcion, 'PIEZA', c.id, p.id,
       v.precio_lista, v.costo_referencia, 16, v.punto_reorden, v.cantidad_reorden
FROM (VALUES
    ('DEMO-CPU-001', 'Procesador demo 6 núcleos', 'Producto ficticio para flujo de compra y venta', 'DEMO-COMPONENTES', 'DEMO-PROV-001', 3200.00::numeric, 2450.00::numeric, 3.000::numeric, 10.000::numeric),
    ('DEMO-RAM-001', 'Memoria RAM demo 16 GB', 'Producto ficticio para flujo de compra y venta', 'DEMO-COMPONENTES', 'DEMO-PROV-001', 780.00::numeric, 510.00::numeric, 5.000::numeric, 20.000::numeric),
    ('DEMO-SSD-001', 'Unidad SSD demo 1 TB', 'Producto ficticio para flujo de compra y venta', 'DEMO-ALMACENAMIENTO', 'DEMO-PROV-002', 1250.00::numeric, 840.00::numeric, 5.000::numeric, 15.000::numeric),
    ('DEMO-MON-001', 'Monitor demo 24 pulgadas', 'Producto ficticio para flujo de compra y venta', 'DEMO-PERIFERICOS', 'DEMO-PROV-003', 2350.00::numeric, 1700.00::numeric, 2.000::numeric, 5.000::numeric),
    ('DEMO-CAB-001', 'Cable de red demo 2 m', 'Producto ficticio para flujo de compra y venta', 'DEMO-PERIFERICOS', 'DEMO-PROV-003', 85.00::numeric, 42.00::numeric, 10.000::numeric, 30.000::numeric)
) AS v(sku, nombre, descripcion, categoria_codigo, proveedor_codigo, precio_lista, costo_referencia, punto_reorden, cantidad_reorden)
JOIN categorias_producto c ON c.codigo = v.categoria_codigo
JOIN proveedores p ON p.codigo = v.proveedor_codigo
ON CONFLICT (sku) DO NOTHING;

-- Clientes ficticios. La venta disponible en el MVP es de contado; no se
-- configura crédito operativo ni se simula que una factura ya esté cobrada.
INSERT INTO clientes(codigo, nombre_razon_social, correo, telefono, direccion, limite_credito, plazo_credito_dias)
VALUES
    ('DEMO-CLI-001', 'Integrador de Redes Demo', 'contacto-redes@example.invalid', '5550000201', 'Domicilio ficticio para demo', 0, 0),
    ('DEMO-CLI-002', 'Oficina Tecnológica Demo', 'compras-oficina@example.invalid', '5550000202', 'Domicilio ficticio para demo', 0, 0),
    ('DEMO-CLI-003', 'Taller de Cómputo Demo', 'administracion-taller@example.invalid', '5550000203', 'Domicilio ficticio para demo', 0, 0)
ON CONFLICT (codigo) DO NOTHING;

-- Cuentas de demo. Si el código ya existe, se conserva sin modificarlo.
INSERT INTO cuentas_contables(codigo, nombre, tipo, naturaleza, nivel, acepta_movimientos)
VALUES
    ('DEMO-1100', 'Bancos demo', 'ACTIVO', 'DEUDORA', 1, true),
    ('DEMO-1105', 'Clientes por cobrar demo', 'ACTIVO', 'DEUDORA', 1, true),
    ('DEMO-1150', 'IVA acreditable demo', 'ACTIVO', 'DEUDORA', 1, true),
    ('DEMO-1200', 'Inventario demo', 'ACTIVO', 'DEUDORA', 1, true),
    ('DEMO-2100', 'Mercancía recibida no facturada demo', 'PASIVO', 'ACREEDORA', 1, true),
    ('DEMO-2110', 'Proveedores por pagar demo', 'PASIVO', 'ACREEDORA', 1, true),
    ('DEMO-2160', 'Anticipos de clientes demo', 'PASIVO', 'ACREEDORA', 1, true),
    ('DEMO-2200', 'Impuestos trasladados demo', 'PASIVO', 'ACREEDORA', 1, true),
    ('DEMO-4100', 'Ventas demo', 'INGRESO', 'ACREEDORA', 1, true),
    ('DEMO-4150', 'Ganancia por ajuste de inventario demo', 'INGRESO', 'ACREEDORA', 1, true),
    ('DEMO-5100', 'Costo de ventas demo', 'COSTO', 'DEUDORA', 1, true),
    ('DEMO-6100', 'Gastos operativos demo', 'GASTO', 'DEUDORA', 1, true),
    ('DEMO-6150', 'Pérdida por ajuste de inventario demo', 'GASTO', 'DEUDORA', 1, true)
ON CONFLICT (codigo) DO NOTHING;

-- Configuración contable inicial: inserta los conceptos faltantes y conserva
-- cualquier configuración que ya exista. Todos los códigos demo de arriba son
-- distintos, como requieren las configuraciones de factura de venta.
INSERT INTO configuracion_cuentas_factura_venta(concepto, cuenta_contable_id, actualizado_por_usuario_id, actualizado_en)
SELECT v.concepto, c.id, ctx.actor_id, now()
FROM (VALUES
    ('CLIENTES_POR_COBRAR', 'DEMO-1105'),
    ('VENTAS', 'DEMO-4100'),
    ('IMPUESTOS_TRASLADADOS', 'DEMO-2200')
) AS v(concepto, codigo)
JOIN cuentas_contables c ON c.codigo = v.codigo
CROSS JOIN _demo_seed_context ctx
ON CONFLICT DO NOTHING;

INSERT INTO configuracion_cuentas_inventario(concepto, cuenta_contable_id, actualizado_por_usuario_id, actualizado_en)
SELECT v.concepto, c.id, ctx.actor_id, now()
FROM (VALUES
    ('INVENTARIO', 'DEMO-1200'),
    ('MERCANCIA_RECIBIDA_NO_FACTURADA', 'DEMO-2100'),
    ('COSTO_DE_VENTAS', 'DEMO-5100'),
    ('AJUSTE_INVENTARIO_POSITIVO', 'DEMO-4150'),
    ('AJUSTE_INVENTARIO_NEGATIVO', 'DEMO-6150')
) AS v(concepto, codigo)
JOIN cuentas_contables c ON c.codigo = v.codigo
CROSS JOIN _demo_seed_context ctx
ON CONFLICT DO NOTHING;

INSERT INTO configuracion_cuentas_factura_proveedor(concepto, cuenta_contable_id, actualizado_por_usuario_id)
SELECT v.concepto, c.id, ctx.actor_id
FROM (VALUES
    ('IVA_ACREDITABLE', 'DEMO-1150'),
    ('CUENTAS_POR_PAGAR', 'DEMO-2110')
) AS v(concepto, codigo)
JOIN cuentas_contables c ON c.codigo = v.codigo
CROSS JOIN _demo_seed_context ctx
ON CONFLICT DO NOTHING;

INSERT INTO configuracion_cuenta_pago_proveedor(id, cuenta_fondos_id, actualizado_por_usuario_id, actualizado_en)
SELECT 1, c.id, ctx.actor_id, now()
FROM cuentas_contables c
CROSS JOIN _demo_seed_context ctx
WHERE c.codigo = 'DEMO-1100'
ON CONFLICT DO NOTHING;

INSERT INTO configuracion_cuentas_cobro(medio, cuenta_fondos_id, cuenta_anticipos_id, actualizado_por_usuario_id, actualizado_en)
SELECT v.medio, fondos.id, anticipos.id, ctx.actor_id, now()
FROM (VALUES ('EFECTIVO'), ('TRANSFERENCIA')) AS v(medio)
JOIN cuentas_contables fondos ON fondos.codigo = 'DEMO-1100'
JOIN cuentas_contables anticipos ON anticipos.codigo = 'DEMO-2160'
CROSS JOIN _demo_seed_context ctx
ON CONFLICT DO NOTHING;

-- Mínimos explícitos por almacén para probar Reportería; no se copian al
-- umbral global de productos.
INSERT INTO minimos_producto_almacen(producto_id, almacen_id, minimo)
SELECT p.id, a.id, v.minimo
FROM (VALUES ('DEMO-CPU-001', 3.000::numeric), ('DEMO-RAM-001', 5.000::numeric), ('DEMO-SSD-001', 5.000::numeric)) AS v(sku, minimo)
JOIN productos p ON p.sku = v.sku
JOIN almacenes a ON a.codigo = 'DEMO-CEDIS'
ON CONFLICT (producto_id, almacen_id) DO NOTHING;

-- Clasificaciones explícitas de margen para las tres cuentas demo de resultados.
INSERT INTO clasificaciones_margen_cuenta(
    cuenta_contable_id, clasificacion, fecha_inicio, fecha_fin, registrado_por_usuario_id
)
SELECT c.id, v.clasificacion, current_date, current_date, ctx.actor_id
FROM (VALUES
    ('DEMO-4100', 'INGRESO_OPERATIVO'),
    ('DEMO-5100', 'COSTO_OPERATIVO'),
    ('DEMO-6100', 'GASTO_OPERATIVO')
) AS v(codigo, clasificacion)
JOIN cuentas_contables c ON c.codigo = v.codigo
CROSS JOIN _demo_seed_context ctx
ON CONFLICT DO NOTHING;

-- Fail and roll back rather than leave a partially useful demo setup.
DO $$
DECLARE
    esperado record;
BEGIN
    FOR esperado IN
        SELECT * FROM (VALUES
            ('VENTA', 'CLIENTES_POR_COBRAR', 'DEMO-1105', 'ACTIVO', 'DEUDORA'),
            ('VENTA', 'VENTAS', 'DEMO-4100', 'INGRESO', 'ACREEDORA'),
            ('VENTA', 'IMPUESTOS_TRASLADADOS', 'DEMO-2200', 'PASIVO', 'ACREEDORA'),
            ('INVENTARIO', 'INVENTARIO', 'DEMO-1200', 'ACTIVO', 'DEUDORA'),
            ('INVENTARIO', 'MERCANCIA_RECIBIDA_NO_FACTURADA', 'DEMO-2100', 'PASIVO', 'ACREEDORA'),
            ('INVENTARIO', 'COSTO_DE_VENTAS', 'DEMO-5100', 'COSTO', 'DEUDORA'),
            ('INVENTARIO', 'AJUSTE_INVENTARIO_POSITIVO', 'DEMO-4150', 'INGRESO', 'ACREEDORA'),
            ('INVENTARIO', 'AJUSTE_INVENTARIO_NEGATIVO', 'DEMO-6150', 'GASTO', 'DEUDORA'),
            ('PROVEEDOR', 'IVA_ACREDITABLE', 'DEMO-1150', 'ACTIVO', 'DEUDORA'),
            ('PROVEEDOR', 'CUENTAS_POR_PAGAR', 'DEMO-2110', 'PASIVO', 'ACREEDORA')
        ) AS e(grupo, concepto, codigo, tipo, naturaleza)
    LOOP
        IF esperado.grupo = 'VENTA' AND NOT EXISTS (
            SELECT 1 FROM configuracion_cuentas_factura_venta cfg
            JOIN cuentas_contables c ON c.id = cfg.cuenta_contable_id
            WHERE cfg.concepto = esperado.concepto AND c.codigo = esperado.codigo
              AND c.tipo = esperado.tipo AND c.naturaleza = esperado.naturaleza AND c.acepta_movimientos
        ) THEN
            RAISE EXCEPTION 'Mapeo de factura de venta incompatible: %', esperado.concepto;
        ELSIF esperado.grupo = 'INVENTARIO' AND NOT EXISTS (
            SELECT 1 FROM configuracion_cuentas_inventario cfg
            JOIN cuentas_contables c ON c.id = cfg.cuenta_contable_id
            WHERE cfg.concepto = esperado.concepto AND c.codigo = esperado.codigo
              AND c.tipo = esperado.tipo AND c.naturaleza = esperado.naturaleza AND c.acepta_movimientos
        ) THEN
            RAISE EXCEPTION 'Mapeo contable de inventario incompatible: %', esperado.concepto;
        ELSIF esperado.grupo = 'PROVEEDOR' AND NOT EXISTS (
            SELECT 1 FROM configuracion_cuentas_factura_proveedor cfg
            JOIN cuentas_contables c ON c.id = cfg.cuenta_contable_id
            WHERE cfg.concepto = esperado.concepto AND c.codigo = esperado.codigo
              AND c.tipo = esperado.tipo AND c.naturaleza = esperado.naturaleza AND c.acepta_movimientos
        ) THEN
            RAISE EXCEPTION 'Mapeo de factura de proveedor incompatible: %', esperado.concepto;
        END IF;
    END LOOP;

    IF (SELECT count(DISTINCT cuenta_contable_id) FROM configuracion_cuentas_factura_venta
        WHERE concepto IN ('CLIENTES_POR_COBRAR','VENTAS','IMPUESTOS_TRASLADADOS')) <> 3 THEN
        RAISE EXCEPTION 'Los tres conceptos de factura de venta requieren cuentas distintas.';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM configuracion_cuenta_pago_proveedor cfg
        JOIN cuentas_contables c ON c.id = cfg.cuenta_fondos_id
        WHERE cfg.id = 1 AND c.tipo = 'ACTIVO' AND c.naturaleza = 'DEUDORA' AND c.acepta_movimientos
    ) THEN
        RAISE EXCEPTION 'Falta una cuenta de fondos válida para pagos a proveedores.';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM configuracion_cuentas_cobro cfg
        JOIN cuentas_contables fondos ON fondos.id = cfg.cuenta_fondos_id
        JOIN cuentas_contables anticipos ON anticipos.id = cfg.cuenta_anticipos_id
        WHERE cfg.medio = 'TRANSFERENCIA'
          AND fondos.tipo = 'ACTIVO' AND fondos.naturaleza = 'DEUDORA' AND fondos.acepta_movimientos
          AND anticipos.tipo = 'PASIVO' AND anticipos.naturaleza = 'ACREEDORA' AND anticipos.acepta_movimientos
          AND fondos.id <> anticipos.id
    ) THEN
        RAISE EXCEPTION 'Falta una configuración válida de cobros por transferencia.';
    END IF;
END;
$$;

COMMIT;

-- Flujo sugerido en la aplicación:
-- 1) Compras: orden demo para DEMO-PROV-001 con DEMO-CPU-001/RAM-001;
--    aprobar/enviar y recibir en DEMO-CEDIS. Usa los mismos precios en la
--    recepción y luego en la factura de proveedor para que concilie.
-- 2) Compras: registrar y validar factura del proveedor contra esa orden y
--    recepción; después registrar/confirmar un pago parcial si se desea probar CxP.
-- 3) Ventas: cotizar DEMO-CPU-001 o DEMO-SSD-001 a DEMO-CLI-001, aceptar,
--    convertir a pedido, confirmar/reservar, despachar y emitir factura interna.
-- 4) Contabilidad: reintentar la integración pendiente de la factura emitida;
--    registrar y confirmar un cobro por transferencia, y aplicarlo a CxC.
-- 5) Inventario/Reportería: revisar stock, kardex, mínimos por almacén, rotación,
--    dashboard, estados financieros y exportaciones.
-- No se simula pago/cobro por el hecho de emitir una factura.
