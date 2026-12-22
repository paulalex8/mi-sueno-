#!/bin/bash
# publica.sh pagina|base  -> actualiza la rama espacio-app sin perder lo que ya tenía. Necesita GH_TOKEN, REPO y N.
set -e
viejos() { python3 -c "
import glob, os, re, sys
l = sorted(glob.glob(f'pub/{sys.argv[1]}-*.{sys.argv[2]}'), key=lambda x: int(re.search(r'(\\d+)\\.', x).group(1)))
[os.remove(x) for x in l[:-int(sys.argv[3])]]" "$@"; }
rm -rf pub && mkdir pub
if git fetch -q --depth 1 origin espacio-app; then git archive FETCH_HEAD | tar -x -C pub; fi
if [ "$1" = pagina ]; then
  python3 espacio/ficha.py espacio/web/pagina.html "$N" pub
  viejos pagina html 2                                           # se queda la anterior por si alguien trae la ficha vieja
else
  if cmp -s /tmp/espacio/nativa.txt pub/nativa.txt; then echo 'esa base ya estaba publicada'; exit 0; fi
  cp MiEspacio.ipa "pub/MiEspacio-$N.ipa"                        # cada base con su nombre: una lista vieja de AltStore aún baja la suya
  viejos MiEspacio ipa 3
  cp /tmp/espacio/nativa.txt pub/
  cp espacio/MiEspacio/Assets.xcassets/AppIcon.appiconset/icon-1024.png pub/icono.png
  python3 espacio/fuente.py "$N" "$REPO" pub
fi
[ -n "$SECO" ] && { ls pub; exit 0; }
cd pub && git init -q -b espacio-app && git add -A && git -c user.name=mi-espacio -c user.email=noreply@github.com commit -qm "Mi espacio ${N} ($1)"
git push -qf "https://x-access-token:${GH_TOKEN}@github.com/${REPO}.git" espacio-app
