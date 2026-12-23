"""Un iPhone de mentira para probar "sin PC": archivos (AFC), lista de apps y reinicio. Solo escucha en esta máquina.
Uso: python3 telefono-falso.py carpeta puerto_afc puerto_apps puerto_reinicio"""
import json, os, plistlib, socket, struct, sys, threading
RAIZ, PA, PI, PR = sys.argv[1], *map(int, sys.argv[2:5]); APPS = os.path.join(RAIZ, 'apps.json'); BITA = open(os.path.join(RAIZ, 'bitacora.txt'), 'a', buffering=1)

def lee_n(s, n):
    b = b''
    while len(b) < n:
        x = s.recv(n - len(b))
        if not x: raise EOFError
        b += x
    return b

def afc(s):
    hs = {}
    while True:
        _, t, _, n, op = struct.unpack('<8sQQQQ', lee_n(s, 40)); d = lee_n(s, t - 40)
        def r(o, x): s.sendall(struct.pack('<8sQQQQ', b'CFA6LPAA', 40 + len(x), 40 + len(x) if o != 2 else 40, n, o) + x)
        st = lambda e: r(1, struct.pack('<Q', e))
        ruta = lambda b: os.path.join(RAIZ, 'medios', b.split(b'\0')[0].decode().lstrip('/'))
        if op == 3:
            p = ruta(d); r(2, b'\0'.join([b'.', b'..'] + [x.encode() for x in sorted(os.listdir(p))]) + b'\0') if os.path.isdir(p) else st(8)
        elif op == 10:
            p = ruta(d)
            if not os.path.exists(p): st(8); continue
            e = os.stat(p); f = {'st_size': e.st_size, 'st_blocks': e.st_blocks, 'st_nlink': 1, 'st_ifmt': 'S_IFDIR' if os.path.isdir(p) else 'S_IFREG', 'st_mtime': e.st_mtime_ns, 'st_birthtime': e.st_ctime_ns}
            r(2, b''.join(f'{k}\0{v}\0'.encode() for k, v in f.items()))
        elif op == 8:
            p = ruta(d); print('borra', d.split(b'\0')[0].decode(), file=BITA)
            if not os.path.exists(p): st(8)
            elif 'CANDADO' in p: st(10)
            else: os.remove(p); st(0)
        elif op == 13:
            m = struct.unpack('<Q', d[:8])[0]; p = ruta(d[8:])
            if m != 1: print('ESCRIBIR', p, file=BITA); st(10)
            elif not os.path.isfile(p): st(8)
            else: h = len(hs) + 1; hs[h] = open(p, 'rb'); r(14, struct.pack('<Q', h))
        elif op == 15: h, k = struct.unpack('<QQ', d[:16]); r(2, hs[h].read(k))
        elif op == 17: h, w, o = struct.unpack('<QQq', d[:24]); hs[h].seek(o, w); st(0)
        elif op == 18: r(19, struct.pack('<Q', hs[struct.unpack('<Q', d[:8])[0]].tell()))
        elif op == 20: hs.pop(struct.unpack('<Q', d[:8])[0]).close(); st(0)
        else: print('op rara', op, file=BITA); st(15)

def plano(s): return plistlib.loads(lee_n(s, struct.unpack('>I', lee_n(s, 4))[0]))
def manda(s, d): p = plistlib.dumps(d); s.sendall(struct.pack('>I', len(p)) + p)
def apps(s):
    while True:
        d = plano(s); print('apps', d.get('Command'), d.get('ApplicationIdentifier', ''), file=BITA)
        with open(APPS) as f: l = json.load(f)
        if d['Command'] == 'Browse':
            for k in range(0, len(l), 3): manda(s, {'Status': 'BrowsingApplications', 'CurrentIndex': k, 'CurrentAmount': len(l[k:k + 3]), 'CurrentList': l[k:k + 3]})
            manda(s, {'Status': 'Complete'})
        elif d['Command'] == 'Uninstall':
            with open(APPS, 'w') as f: json.dump([x for x in l if x['CFBundleIdentifier'] != d['ApplicationIdentifier']], f)
            manda(s, {'Status': 'RemovingApplication', 'PercentComplete': 50}); manda(s, {'Status': 'Complete'})
def reinicio(s):
    while True: d = plano(s); print('reinicio', d.get('Request'), file=BITA); manda(s, {'Status': 'Success'})

def sirve(p, f):
    e = socket.create_server(('127.0.0.1', p))
    def uno(s):
        with s:
            try: f(s)
            except (EOFError, ConnectionError): pass
    while True: threading.Thread(target=uno, args=(e.accept()[0],), daemon=True).start()
for p, f in ((PA, afc), (PI, apps)): threading.Thread(target=sirve, args=(p, f), daemon=True).start()
print('listo', flush=True); sirve(PR, reinicio)
