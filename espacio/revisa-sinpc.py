"""Después de "Depurar" sin PC en el simulador: los archivos de lo que está en Eliminado ya no están, y los de las fotos vivas sí.
Uso: revisa-sinpc.py carpeta_Media bitacora.txt"""
import os, sqlite3, sys
M, B = sys.argv[1:3]
q = sqlite3.connect(f'file:{M}/PhotoData/Photos.sqlite?mode=ro', uri=True)
filas = q.execute("select ZDIRECTORY || '/' || ZFILENAME, ZTRASHEDSTATE from ZASSET where ZDIRECTORY like 'DCIM%'").fetchall()
vivas, tira = {a for a, t in filas if not t}, {a for a, t in filas if t}
hay = lambda a: os.path.exists(os.path.join(M, a))
borro = [l.split(' ', 1)[1].strip().lstrip('/') for l in open(B) if l.startswith('borra ')]; raiz = lambda a: a.rsplit('.', 1)[0].upper()
raras = [a for a in borro if raiz(a) not in {raiz(x) for x in tira}]; faltan = [a for a in vivas if not hay(a)]; quedan = [a for a in tira if hay(a)]
print(f'vivas {len(vivas)}, en Eliminado {len(tira)}, borró {len(borro)} archivos; vivas sin archivo {len(faltan)}, de Eliminado que siguen {len(quedan)}, borradas que no debía {len(raras)}')
mal = faltan or quedan or raras or not tira or not borro or any(x.startswith('ESCRIBIR') for x in open(B))
print('MAL' if mal else 'TODO BIEN', faltan[:3], quedan[:3], raras[:3]); sys.exit(bool(mal))
