"""Maqueta casos de uso en 5 columnas: actores izq | casos izq | incluidos/extensiones | casos der | actores der."""
import re, pathlib, sys
for f in sorted(pathlib.Path(sys.argv[1]).glob('*.puml')):
    s = f.read_text()
    s = re.sub(r"\n' Maquetación:.*?(?=\nlegend)", "", s, flags=re.S)
    actors = re.findall(r'^actor "[^"]*" as (\w+)', s, re.M)
    left, right = [], []
    for a, b in re.findall(r'^(\w+) -- (\w+)\s*$', s, re.M):
        if a in actors and b not in actors: left.append(b)
        elif b in actors and a not in actors: right.append(a)
    left = list(dict.fromkeys(left)); right = [u for u in dict.fromkeys(right) if u not in left]
    if not left: continue
    mids, rmid = [], {}
    def rel(m):
        a, arrow, b, lab = m.group(1), m.group(2), m.group(3), m.group(4)
        inc = 'include' in lab
        # base y "otro" según tipo: include: base ..> otro ; extend: base <.. otro (o otro ..> base)
        if inc:
            base, other = (a, b) if arrow == '..>' else (b, a)
        else:
            base, other = (a, b) if arrow == '<..' else (b, a)
        if base in right:
            rmid.setdefault(base, []).append(other)
            return f"{other} <.. {base} :{lab}" if inc else f"{other} ..> {base} :{lab}"
        mids.append(other)
        return f"{base} ..> {other} :{lab}" if inc else f"{base} <.. {other} :{lab}"
    s = re.sub(r'^(\w+) (\.\.>|<\.\.) (\w+) :(.*)$', rel, s, flags=re.M)
    anchor = left[len(left) // 2]
    h = ["", "' Maquetación: 5 columnas (actores izq | casos izq | incluidos | casos der | actores der)."]
    others = [o for v in rmid.values() for o in v]
    for o in dict.fromkeys(others): h.append(f"{anchor} -[hidden]- {o}")
    pivot = (mids or others or [None])[0]
    for r in right:
        if r in rmid: continue
        h.append(f"{pivot} -[hidden]- {r}" if pivot else f"{anchor} -[hidden]- {r}")
    s = s.replace('\nlegend', '\n'.join(h) + '\n\nlegend', 1)
    f.write_text(s)
    print(f.name, 'izq', len(left), 'der', len(right), 'medios', len(set(mids)), 'rel-der', len(others))
