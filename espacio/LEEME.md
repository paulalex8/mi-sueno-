# Mi espacio

App de iPhone que encuentra fotos repetidas y basura. Tiene dos partes:

- **web/pagina.html**: todo lo que se ve y cómo se clasifica. Se actualiza sola en el iPhone, sin reinstalar, sin cable y con la PC apagada.
- **MiEspacio/**: la base instalada con AltStore (leer la fototeca, comparar, borrar con permiso, miniaturas, recordatorios). Casi nunca cambia.

## Cambiar algo
1. Edita `web/pagina.html` (colores, textos, categorías en `CLASES`, qué tan estricta es la búsqueda en `BUSQUEDA`).
2. Sube el cambio a la rama `espacio`. GitHub la prueba en un iPhone simulado y, si pasa, la publica en la rama `espacio-app`.
3. La app la baja sola al abrirse (o en unos minutos si está abierta) y la cambia cuando no estés a media selección.

Si una versión no arranca en 12 segundos, la app regresa sola a la anterior.

Solo si la página necesita algo nuevo del iPhone (otro permiso, otra función en `Puente.swift`) hay que subir `Puente.base` y `<meta name="base">`; esa versión sí pide actualizar en AltStore.

La página no tiene internet: solo recibe miniaturas dentro del iPhone. No agregar recursos externos.

## Cuánto pesa cada app
iOS no deja que una app vea a las demás. La PC lo mide por Wi-Fi (`Documentos\\AltServer\\medidor.py`, dentro del puente) y deja `Documents/pc.json` dentro de la app; la página lo lee con el mensaje `archivo` (base 2). Con base 1 la pantalla junta "Apps y sistema". Nada de eso pasa por internet ni por GitHub.

## Resto del iPhone
`EXTRA` en la página: lo que iOS solo deja hacer a la persona (IA de Apple, apps sin usar, chats de WhatsApp) con sus pasos y el botón que lleva ahí. iCloud Drive sí lo hace la app (base 4, mensaje `icloud`): quita la copia local de lo que ya está completo en la nube, sin borrar nada.

## Optimizar todo
`plan()` decide qué se va y qué se hace ligero; `LIGERO` son los ajustes (lado máximo, calidad, Mbps de video). `Encoger.swift` (base 5) hace la copia HEIC/HEVC, la abre para revisarla y solo entonces la mete y quita la original, en un mismo cambio de la fototeca: si dices que no, nada cambia. `revisa-ligeras.py` lo comprueba en el simulador antes de publicar.

## Sin PC (base 6)
`Telefono.swift` hace en el iPhone lo mismo que la PC: medir apps, quitar una app confirmada, vaciar Eliminados y reiniciar. WireGuard (App Store) manda lo de 10.7.0.1 a la propia app, `Eco.swift` lo regresa con las direcciones volteadas (antes lo hacía LocalDevVPN, que Apple quitó en diciembre de 2026), y una llave propia, guardada en el llavero, prueba que el iPhone está emparejado. La librería es idevice (MIT); `biblioteca.sh` la baja con su suma fija.

- La llave se hace de dos maneras: la PC la deja en `Documents/llave.plist` (`Documentos\\AltServer\\llave.py`), o el iPhone se empareja solo (`Emparejador.swift`, Ajustes › Privacidad y seguridad › Modo de desarrollador).
- La página le habla con el mensaje `solo` y recibe la respuesta en los mismos archivos que usa la PC.
- `Lector`/`Indice.c` leen la lista de Fotos por pedazos, sin copiarla. Solo se borra lo que la lista dice que está en Eliminado y que Fotos no enseña; si la lista no cuadra con los archivos, no se borra nada.
- Pruebas: `Pruebas/telefono-falso.py` hace de iPhone; `revisa-sinpc.py` comprueba que no falte ninguna foto viva.

## Cámara en la PC (base 6)
`miespacio://camara` abre `Camara.swift`: se ve en la pantalla, iOS prende su punto verde y se cierra sola si nadie mira. Manda JPEG cifrado (ChaCha20-Poly1305) con una clave nueva cada vez, que deja en `Documents/camara.json`; solo la lee la PC emparejada. El otro lado es `camara.py` de Mi Celular.
