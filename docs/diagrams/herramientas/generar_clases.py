"""Genera los diagramas de clases de la vista lógica a partir del esquema migrado y del modelo Java.

Uso: python3 generar_clases.py <carpeta-de-trabajo> <docs/diagrams/2-logica>
La carpeta de trabajo debe contener cols.txt, cons.txt, uidx.txt, trig.txt y java_model.json
(los produce extraer_modelo.sh). La configuración de cada diagrama está en cfg_clases.py.
"""
import json, re, sys, pathlib
S = pathlib.Path(sys.argv[1]); OUT = pathlib.Path(sys.argv[2])

cols = {}
for l in (S/'cols.txt').read_text().splitlines():
    t,c,dt,ln,pr,sc,nul,df,pos = l.split('|')
    cols.setdefault(t, []).append(dict(c=c,dt=dt,ln=ln,pr=pr,sc=sc,null=nul=='YES',df=df))
cons = [l.split('|',4) for l in (S/'cons.txt').read_text().splitlines()]
uidx = [l.split('|',2) for l in (S/'uidx.txt').read_text().splitlines()]
trig = {}
for l in (S/'trig.txt').read_text().splitlines():
    t,n = l.split('|'); trig.setdefault(t,[]).append(n)
java = json.loads((S/'java_model.json').read_text())

CLS = {
 'usuarios':'Usuario','roles':'Rol','permisos':'Permiso','usuarios_roles':'UsuarioRol','tokens_sesion':'TokenSesion',
 'identificadores_usuario':'IdentificadorUsuario','eventos_auditoria':'AuditEvent','notificaciones':'InternalNotification',
 'categorias_producto':'CategoriaProducto','productos':'Producto','proveedores':'Proveedor','clientes':'Cliente',
 'almacenes':'Almacen','departamentos':'Departamento',
 'ordenes_compra':'OrdenCompra','detalles_orden_compra':'DetalleOrdenCompra','recepciones_compra':'RecepcionCompra',
 'detalles_recepcion':'DetalleRecepcion','facturas_proveedor':'FacturaProveedor','detalles_factura_proveedor':'DetalleFacturaProveedor',
 'existencias':'Existencia','minimos_producto_almacen':'MinimoProductoAlmacen','movimientos_inventario':'MovimientoInventario',
 'conteos_inventario':'ConteoInventario','detalles_conteo':'DetalleConteo','ajustes_inventario':'AjusteInventario',
 'detalles_ajuste_inventario':'DetalleAjusteInventario',
 'cotizaciones':'Cotizacion','detalles_cotizacion':'DetalleCotizacion','pedidos_venta':'PedidoVenta','detalles_pedido':'DetallePedido',
 'despachos':'Despacho','detalles_despacho':'DetalleDespacho','facturas_venta':'FacturaVenta','detalles_factura_venta':'DetalleFacturaVenta',
 'cuentas_contables':'CuentaContable','periodos_contables':'PeriodoContable','asientos_contables':'AsientoContable',
 'partidas_asiento':'PartidaAsiento','historial_asientos_contables':'HistorialAsientoContable',
 'integracion_factura_venta_contabilidad':'IntegracionFacturaVenta','cuentas_por_cobrar':'CuentaPorCobrar','cobros_clientes':'CobroCliente',
 'aplicaciones_cobro':'AplicacionCobro','configuracion_cuentas_cobro':'ConfiguracionCuentaCobro',
 'configuracion_cuentas_factura_venta':'ConfiguracionCuentaFacturaVenta',
 'cuentas_por_pagar':'CuentaPorPagar','pagos_proveedor':'PagoProveedor','aplicaciones_pago_proveedor':'AplicacionPagoProveedor',
 'configuracion_cuenta_pago_proveedor':'ConfiguracionCuentaPagoProveedor','configuracion_cuentas_factura_proveedor':'ConfiguracionCuentaFacturaProveedor',
 'configuracion_cuentas_inventario':'ConfiguracionCuentaInventario','clasificaciones_flujo_cuenta':'ClasificacionFlujoCuenta',
 'clasificaciones_flujo_partida':'ClasificacionFlujoPartida','clasificaciones_margen_cuenta':'ClasificacionMargenCuenta',
 'roles_permisos':None,
}
ENTITY = {v['table']:k for k,v in java.items() if v['kind']=='entity'}
# Enumeraciones Java existentes por columna
JENUM = {('ordenes_compra','estado'):'EstadoOrdenCompra',('recepciones_compra','estado'):'EstadoRecepcionCompra',
 ('asientos_contables','estado'):'EstadoAsientoContable',('periodos_contables','estado'):'EstadoPeriodoContable',
 ('cuentas_contables','tipo'):'TipoCuenta',('cuentas_contables','naturaleza'):'NaturalezaCuenta',
 ('ajustes_inventario','estado'):'EstadoAjuste',('detalles_ajuste_inventario','tipo'):'TipoAjuste',
 ('conteos_inventario','estado'):'EstadoConteo',('conteos_inventario','clase'):'ClaseConteo',
 ('cotizaciones','estado'):'EstadoCotizacion',('pedidos_venta','estado'):'EstadoPedidoVenta',('pedidos_venta','canal'):'CanalVenta',
 ('pedidos_venta','modalidad'):'ModalidadVenta',('despachos','estado'):'EstadoDespacho',('facturas_venta','estado'):'EstadoFacturaVenta',
 ('eventos_auditoria','actor_tipo'):'AuditActorType',('eventos_auditoria','resultado'):'AuditResult',('notificaciones','estado'):'NotificationStatus'}
SHARED_ENUM = {('cobros_clientes','medio'):'MedioPago',('pagos_proveedor','medio'):'MedioPago',('configuracion_cuentas_cobro','medio'):'MedioPago'}

def camel(n):
    p=n.split('_'); return p[0]+''.join(x[:1].upper()+x[1:] for x in p[1:])
def pascal(n): return ''.join(x[:1].upper()+x[1:] for x in n.split('_'))

# CHECK IN-lists per column
checks = {}
for t,ct,d,f,cl in cons:
    if ct!='c': continue
    for m in re.finditer(r"\((\w+)\)::text = ANY \(\(?ARRAY\[([^\]]+)\]",d):
        vals=re.findall(r"'([^']+)'",m.group(2)); checks.setdefault((t,m.group(1)),vals)
    for m in re.finditer(r"\((\w+)\)::text = ANY \(ARRAY\[([^\]]+)\]",d):
        vals=re.findall(r"'([^']+)'",m.group(2)); checks.setdefault((t,m.group(1)),vals)
fks = {}; pk = {}; uniq = {}
for t,ct,d,f,cl in cons:
    if ct=='f': fks.setdefault(t,[]).append((cl.split(','),f,d))
    if ct=='p': pk[t]=cl.split(',')
    if ct=='u': uniq.setdefault(t,[]).append(cl.split(','))
for t,n,d in uidx:
    m=re.search(r'\((.*)\)',d)
    if m and ' WHERE ' not in d:
        cs=[x.strip() for x in m.group(1).split(',')]
        if all(re.fullmatch(r'\w+',c) for c in cs): uniq.setdefault(t,[]).append(cs)
    elif m: uniq.setdefault(t+'#partial',[]).append(d)

def jtype(c):
    dt=c['dt']
    if dt in('character varying','text','character'): return 'String'
    if dt=='bigint': return 'Long'
    if dt in('integer',): return 'Integer'
    if dt=='smallint': return 'Short'
    if dt=='numeric': return f"Decimal({c['pr']},{c['sc']})" if c['pr'] else 'Decimal'
    if dt=='boolean': return 'Boolean'
    if dt=='date': return 'LocalDate'
    if dt.startswith('timestamp'): return 'Instant'
    if dt=='jsonb': return 'JSON'
    if dt=='uuid': return 'UUID'
    return dt

def build(diagram):
    tables=diagram['tables']; inset=set(tables); lines=[]; rels=[]; enums={}
    comp={}; compcol={}
    for x in diagram.get('compositions',[]):
        comp[(x[0],x[1])]=x[2]
        if len(x)>3: compcol[(x[0],x[1])]=x[3]
    assoc=diagram.get('assoc_class',{})
    for t in tables:
        cname=ENTITY.get(t) or CLS[t]; stereo='entidad' if t in ENTITY else 'tabla'
        attrs=[]; fk_cols={}
        for cs,f,d in fks.get(t,[]):
            if len(cs)==1: fk_cols[cs[0]]=f
        single_unique={u[0] for u in uniq.get(t,[]) if len(u)==1}
        for c in cols[t]:
            n=c['c']
            if n=='id' and pk.get(t)==['id']: continue
            mult=' [0..1]' if c['null'] else ''
            if n in assoc.get(t,()): continue
            if n in fk_cols:
                target=fk_cols[n]; tcls=ENTITY.get(target) or CLS.get(target) or pascal(target)
                is_comp=(target,t) in comp and compcol.get((target,t),n)==n
                if target in inset and t!=target and not t in assoc:
                    continue  # se dibuja como asociación o composición
                if target==t: continue
                role=camel(re.sub(r'(_usuario)?_id$','',n))
                attrs.append(f"{role}: {tcls}{mult}"+(' {único}' if n in single_unique else '')); continue
            typ=jtype(c)
            key=(t,n)
            if key in JENUM: typ=JENUM[key]; enums[typ]=checks.get(key) or enums.get(typ)
            elif key in SHARED_ENUM: typ=SHARED_ENUM[key]; enums[typ]=checks.get(key)
            elif key in checks:
                vals=checks[key]
                if len(vals)<=3: typ=' | '.join(vals)
                else:
                    typ=diagram.get('enum_names',{}).get(key, pascal(n)+cname)
                    enums[typ]=vals
            u=' {único}' if n in single_unique and not (pk.get(t)==[n]) else ''
            if pk.get(t)==[n]: u=' {PK}'
            attrs.append(f"{camel(n)}: {typ}{mult}{u}")
        cons_lines=[]
        seenu=set()
        for u in uniq.get(t,[]):
            if frozenset(u) in seenu or (pk.get(t) and set(u)==set(pk[t])): continue
            seenu.add(frozenset(u))
            if len(u)>1: cons_lines.append('{único: '+', '.join(camel(re.sub(r'_id$','',x)) for x in u)+'}')
        if pk.get(t) and len(pk[t])>1: cons_lines.append('{PK: '+', '.join(camel(re.sub(r'_id$','',x)) for x in pk[t])+'}')
        for tg in trig.get(t,[]): cons_lines.append('«trigger» '+tg)
        meths=java.get(cname,{}).get('methods',[]) if t in ENTITY else []
        meths=[m for m in meths if not re.match(r'^\w+\(.*\): record$',m)]
        body='\n'.join('  '+a for a in attrs)
        if cons_lines: body+='\n  ..\n'+'\n'.join('  '+x for x in dict.fromkeys(cons_lines))
        if meths: body+='\n  --\n'+'\n'.join('  '+m for m in meths)
        lines.append(f'class {cname} <<{stereo}>> {{\n{body}\n}}')
        # relaciones
        for cs,f,d in fks.get(t,[]):
            if len(cs)!=1 or f not in inset: continue
            n=cs[0]
            if t in assoc: continue
            nullable=next(c['null'] for c in cols[t] if c['c']==n)
            src=ENTITY.get(t) or CLS[t]; dst=ENTITY.get(f) or CLS[f]
            if (f,t) in comp and compcol.get((f,t),n)==n:
                rels.append(f'{dst} "1" *-- "{comp[(f,t)]}" {src}'); continue
            role=camel(re.sub(r'_id$','',n)); default=camel(re.sub(r'(s|es)$','',f.split('_')[0]))
            label='' if role.lower() in (dst.lower(), default.lower()) else f' : {role}'
            srcm='0..1' if n in single_unique else '*'
            dstm='0..1' if nullable else '1'
            rels.append(f'{src} "{srcm}" --> "{dstm}" {dst}{label}')
    ev=[(e,v) for e,v in enums.items() if v]
    if ev:
        lines.append('package "Enumeraciones" <<Frame>> {')
        for e,vals in ev: lines.append(f'  enum {e} {{\n'+'\n'.join('    '+v for v in vals)+'\n  }')
        lines.append('}')
    if diagram.get('utilities'):
        lines.append('package "Funciones de dominio" <<Frame>> {')
        for u in diagram['utilities']:
            m=[x for x in java[u]['methods'] if '{static}' in x or not x.endswith(': record')]
            body='\n'.join('    '+x for x in m)
            lines.append(f'  class {u} <<función pura>> {{\n{body}\n  }}')
        lines.append('}')
    return lines, rels

HEADER='@startuml {name}\n!include ../_estilo.iuml\ntitle {title}\n{extra}\n'
def write(name,diagram):
    lines,rels=build(diagram)
    extra=diagram.get('extra','')
    txt=HEADER.format(name=name,title=diagram['title'],extra=extra)+'\n'.join(lines)+'\n\n'+'\n'.join(rels+diagram.get('more_rels',[]))+'\n'
    txt+='\n'+diagram.get('tail','')
    txt+='''
legend bottom
  «entidad» = entidad JPA · «tabla» = tabla accedida con JdbcTemplate · «función pura» = cálculo de dominio sin estado.
  Las tablas tienen id bigint autogenerado (omitido) salvo las marcadas con {PK}. [0..1] = columna opcional. Las referencias a clases de otros módulos
  se muestran como atributos tipados. Bajo ".." se listan restricciones de unicidad y triggers de integridad.
endlegend
@enduml
'''
    (OUT/f'{name}.puml').write_text(txt)
    return [t for t in diagram['tables']]

import importlib.util
spec=importlib.util.spec_from_file_location('cfg',pathlib.Path(__file__).with_name('cfg_clases.py')); cfg=importlib.util.module_from_spec(spec); spec.loader.exec_module(cfg)
seen=[]
for name,d in cfg.DIAGRAMS.items(): seen+=write(name,d)
missing=set(cols)-set(seen); dup={t for t in seen if seen.count(t)>1}
print('tablas cubiertas',len(set(seen)),'faltantes',missing,'duplicadas',dup)
