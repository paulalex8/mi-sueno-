"""Prueba de la cámara como lo haría la PC: ve-camara.py camara.json ip carpeta_de_camara.py salida.jpg"""
import asyncio, json, sys, time
sys.path.insert(0, sys.argv[3]); import camara as C
async def main():
    f = json.load(open(sys.argv[1])); ip = sys.argv[2]
    # sin la clave no entra nadie
    m = C.Camara(await C.Red.abre(ip, f['puerto']), b'x' * 32); await m.saluda()
    try: await m.siguiente(8); print('MAL: entró sin la clave'); return 1
    except C.Cerrada: print('bien: sin la clave no entra')
    c = await C.Camara(await C.Red.abre(ip, f['puerto']), f['k']).saluda(); t = time.time(); n = 0; ult = b''; volteada = False; b = 0
    while time.time() - t < 8:
        q, d = await c.siguiente()
        if q == b'J': n += 1; b += len(d); ult = d; await c.ya_vi()
        else: volteada = json.loads(d).get('frente'); print('estado', d.decode())
        if q == b'J' and n == 40: await c.manda({'a': 'voltear'})
    assert ult[:2] == b'\xff\xd8' and volteada is True, 'cuadro o volteo'
    open(sys.argv[4], 'wb').write(ult); print(f'bien: {n / (time.time() - t):.1f} cuadros por segundo, {b / n / 1000:.0f} KB cada uno')
    # otra ventana la toma: la primera se suelta
    d = await C.Camara(await C.Red.abre(ip, f['puerto']), f['k']).saluda(); await d.siguiente()
    try:
        for _ in range(30): await c.siguiente(3)
        print('MAL: siguen las dos'); return 1
    except C.Cerrada: print('bien: solo una a la vez')
    await d.manda({'a': 'parar'}); await asyncio.sleep(2)
    try: await C.Red.abre(ip, f['puerto']); print('MAL: sigue abierta'); return 1
    except OSError: print('bien: se cerró')
sys.exit(asyncio.run(main()) or 0)
