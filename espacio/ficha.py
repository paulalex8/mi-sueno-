"""Arma la página para publicarla: ficha.py <pagina.html> <version> <carpeta> [nombre]"""
import hashlib, json, os, re, sys
src, v, dir_ = sys.argv[1], int(sys.argv[2]), sys.argv[3]
nombre = sys.argv[4] if len(sys.argv) > 4 else f'pagina-{v}.html'
d = open(src, 'rb').read()
base = int(re.search(rb'<meta name="base" content="(\d+)">', d).group(1))
os.makedirs(dir_, exist_ok=True)
open(os.path.join(dir_, nombre), 'wb').write(d)
json.dump({'version': v, 'base': base, 'sha256': hashlib.sha256(d).hexdigest(), 'archivo': nombre}, open(os.path.join(dir_, 'pagina.json'), 'w'))
