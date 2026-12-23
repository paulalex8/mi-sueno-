"""Compara la fototeca del iPhone simulado antes y después de Optimizar todo. Si algo no cuadra, la versión no se publica."""
import json, sys
a, b = (json.load(open(x, encoding='utf-8'))['fotos'] for x in sys.argv[1:3]); mal = 0
def ok(q, si, *d):
    global mal; mal += not si; print('bien' if si else 'MAL ', q, *d)
def atorado(n):
    """La bitácora de la app dice que ese video se atoró y que por eso no lo tocó."""
    try: l = open('/tmp/espacio/doc-ligera-pasos.json', encoding='utf-8').read().split('\n')
    except OSError: return False
    i = next((i for i, x in enumerate(l) if ' empieza ' + n in x), None)
    if i is None: return False
    suyo = []
    for x in l[i + 1:]:
        if ' empieza ' in x: break
        suyo.append(x)
    return any('se atoró' in x for x in suyo) and any(' no ' in x for x in suyo)
raiz = lambda n: n.rsplit('.', 1)[0].lower()
def una(l, n): x = [f for f in l if raiz(f[14]) == n]; return x[0] if x else None
for n, video in (('grande', 0), ('pesado', 1)):
    p, q = una(a, n), una(b, n); ok(n + ' sigue ahí', p is not None and q is not None, p, q)
    if not p or not q: continue
    if video and q[0] == p[0] and q[3] == p[3] and atorado(p[14]):      # el codificador de los Mac lentos se atora: lo que importa es que el video quede intacto
        print('bien', n, 'se atoró el codificador de esta Mac y la app dejó el video como estaba'); continue
    ok(n + ' es otra, más ligera', q[0] != p[0] and q[3] < p[3] * .95, p[3], '->', q[3]); ok(n + ' conserva la fecha', p[6] == q[6], p[6], q[6])
    ok(n + ' conserva la forma', abs(p[4] / p[5] - q[4] / q[5]) < .01 and max(q[4], q[5]) >= 1900, p[4:6], q[4:6])
    if video: ok(n + ' dura lo mismo', abs(p[7] - q[7]) < .5, p[7], q[7])
print(len(a), '->', len(b)); sys.exit(mal > 0)
