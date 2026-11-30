"""Extrae las operaciones públicas de las clases de dominio Java a java_model.json.

Uso: python3 extraer_modelo.py <erp-backend/src/main/java/com/techsupply/erp_backend> <carpeta-de-trabajo>
"""
import json, pathlib, re, sys
src, out_dir = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
out = {}
for f in sorted(src.glob('*/domain/model/*.java')):
    s = re.sub(r'//.*', '', f.read_text()); name = f.stem
    tbl = re.search(r'@Table\(name\s*=\s*"([^"]+)"', s)
    kind = 'enum' if re.search(r'\benum\s+' + name, s) else ('entity' if '@Entity' in s else 'class')
    meths = []
    for m in re.finditer(r'public\s+(static\s+)?([\w<>\[\]\.,? ]+?)\s+(\w+)\s*\(([^)]*)\)\s*(throws [\w, ]+)?\s*\{', s):
        st, ret, n, params, _ = m.groups()
        if n == name or re.match(r'(get|is|set|equals|hashCode|toString)([A-Z]|$)', n): continue
        ps = []
        for p in [x.strip() for x in re.split(r',(?![^<]*>)', params) if x.strip()]:
            parts = re.sub(r'@\w+(\([^)]*\))?\s*', '', p).replace('final ', '').split()
            if len(parts) >= 2: ps.append(f"{parts[-1]}: {re.sub(r'\\b\\w+\\.(\\w+)', r'\\1', ' '.join(parts[:-1]))}")
        ret = re.sub(r'\b\w+\.(\w+)', r'\1', ret.strip())
        meths.append(("{static} " if st else "") + f"{n}({', '.join(ps)})" + ("" if ret == 'void' else f": {ret}"))
    out[name] = {'module': f.parts[-4], 'kind': kind, 'table': tbl.group(1) if tbl else None,
                 'methods': meths, 'records': re.findall(r'public\s+record\s+(\w+)\(([^)]*)\)', s)}
(out_dir / 'java_model.json').write_text(json.dumps(out, indent=1, ensure_ascii=False))
print(len(out), 'clases de dominio')
