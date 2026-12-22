"""Lista para AltStore: fuente.py <version> <repo> <carpeta>"""
import datetime, json, os, sys
n, repo, d = sys.argv[1:4]
b = f"https://raw.githubusercontent.com/{repo}/espacio-app/"
json.dump({"name": "Mi espacio", "identifier": "com.paulalex8.fuente.espacio", "subtitle": "Limpia tu iPhone", "iconURL": b + "icono.png", "tintColor": "1f9eff",
           "apps": [{"name": "Mi espacio", "bundleIdentifier": "com.paulalex8.miespacio", "developerName": "Paul", "subtitle": "Fuera fotos repetidas y basura",
                     "localizedDescription": "Tu almacenamiento en una barra y cuánto recuperas con cada cosa. Todo se revisa dentro del iPhone. Los cambios llegan solos, sin reinstalar.",
                     "iconURL": b + "icono.png", "tintColor": "1f9eff",
                     "versions": [{"version": "1." + n, "buildVersion": n, "date": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
                                   "downloadURL": b + f"MiEspacio-{n}.ipa", "size": os.path.getsize(f"{d}/MiEspacio-{n}.ipa"), "minOSVersion": "16.0", "localizedDescription": "Versión " + n}],
                     "appPermissions": {"entitlements": [], "privacy": {"NSPhotoLibraryUsageDescription": "Mi espacio revisa tus fotos y videos dentro de tu iPhone para encontrar repetidas y basura. Nada sale de tu teléfono y nada se borra sin tu permiso."}}}],
           "news": []}, open(d + '/altstore.json', 'w'), ensure_ascii=False, indent=1)
