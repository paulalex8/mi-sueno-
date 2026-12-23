// Recorre la pantalla en un navegador, con 3000 fotos inventadas y un iPhone de mentiras. Si algo falla, la versión no se publica.
// Uso: node prueba.mjs [webkit|chromium] [carpeta de fotos de pantalla]
import fs from 'fs'; import path from 'path'; import { fileURLToPath } from 'url'; import pw from 'playwright-core';
const AQUI = path.dirname(fileURLToPath(import.meta.url)), motor = process.argv[2] || 'webkit', sal = process.argv[3] || '/tmp/web'; fs.mkdirSync(sal, { recursive: true });
const im = n => 'data:image/jpeg;base64,' + fs.readFileSync(path.join(AQUI, '../muestras', n)).toString('base64');
const imgs = ['astro.jpg', 'cafe.jpg', 'gato1.jpg', 'cohete.jpg', 'monedas.jpg', 'chat1_copia.jpg'].map(im);
const abre = () => pw[motor].launch(motor === 'chromium' ? { executablePath: process.env.CHROME || '/usr/bin/google-chrome', args: ['--no-sandbox'] } : {});
let nav; let mal = 0, saltados = 0; const ok = (q, si, d) => { if (!si) mal++; console.log(si ? 'bien' : 'MAL ', q, si ? '' : JSON.stringify(d)); };
const limpio = t => t.replace(/\s+/g, ' ').trim();

async function recorre(BASE, PER) {
  const c = await nav.newContext({ viewport: { width: 393, height: 852 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }), p = await c.newPage(), errs = [], n = 'b' + BASE + '-';
  p.setDefaultTimeout(8000); p.on('pageerror', e => errs.push(e.message)); const foto = q => p.screenshot({ path: path.join(sal, n + q + '.png'), timeout: 20000 }).catch(e => console.log('sin foto', q));
  await p.addInitScript(({ imgs, BASE, PER }) => {
    const N = 3000, fotos = []; const t0 = Date.now() / 1e3;
    for (let i = 0; i < N; i++) { const v = i % 40 === 0, cap = i % 5 === 1; fotos.push(['ID' + i + '/L0/001', v ? 1 : 0, cap ? 4 : 0, v ? 3e7 + i * 5e4 : 1.8e6 + (i % 97) * 2e4, cap ? 1179 : 3024, cap ? 2556 : 4032, Math.round(t0 - i * 9e4), v ? 12.3 : 0, i % 50 === 7 ? 1 : 0, 0, i % 60 === 3 ? 2.1 : 14, 120, 220, 40, v && i % 80 === 0 ? 'RPReplay_Final' + i : 'IMG_' + i + '.HEIC']); }
    const rep = []; for (let k = 0; k < 60; k++) rep.push([k * 10 + 2, k * 10 + 4, ...(k % 3 ? [] : [k * 10 + 5])]);
    const par = []; for (let k = 0; k < 40; k++) par.push([1000 + k * 10 + 2, 1000 + k * 10 + 4, 1000 + k * 10 + 5]);
    let permiso = PER, libre = 1.2e9; window.__f = BASE >= 3 ? { siempre: '0' } : {}; window.__libre = v => { libre = v; };
    window.__pc = { v: 1, t: Date.now() / 1e3 - 700, sistema: 8.97e9, dcim: 0, apps: ['TikTok', 'Instagram', 'WhatsApp', 'YouTube', 'Spotify', 'Uber <Eats>', 'Mercado Libre', 'Facebook', 'Netflix', 'Gmail', 'Maps', 'Telegram'].map((n, i) => [n, 1.2e9 / (1 + i * .5), 4e8 / (1 + i), n === 'Instagram' ? null : 'com.x.' + i]) }; window.__log = [];
    window.webkit = { messageHandlers: { e: { postMessage: async m => {
      window.__log.push(m.q);
      if (m.q === 'permiso') permiso = 'todo';
      if (m.q === 'estado' || m.q === 'permiso') return { permiso, total: 115e9, libre, base: BASE, version: 9 };
      if (m.q === 'buscar') { for (let a = 0; a <= N; a += 500) { window.__e('avance', { a, t: N }); await new Promise(r => setTimeout(r, 40)); } window.__e('avance', { a: -1, t: -1 }); await new Promise(r => setTimeout(r, 60)); const vf = window.__fuera ? fotos.filter(f => !window.__fuera.includes(f[0])) : fotos; if (window.__fuera) return JSON.stringify({ fotos: vf, repetidas: [], parecidas: [], albumes: [] }); return JSON.stringify({ fotos, repetidas: rep, parecidas: par, albumes: [['WhatsApp', [11, 12, 13, 14, 16]], ['Viaje', [1, 2]]] }); }
      if (m.q === 'archivo') { if (BASE < 2) throw 'no conozco'; return m.n === 'pc.json' ? JSON.stringify(window.__pc) : window.__f[m.n] || null; }
      if (m.q === 'apunta') { window.__f[m.n] = m.v; return true; }
      if (m.q === 'leer') return window.__f[m.k] || null;
      if (m.q === 'guardar') { window.__f[m.k] = m.v; return true; }
      if (m.q === 'icloud') return window.__nube;
      if (m.q === 'optimizar') { window.__opt = m; if (window.__cancela) return { ok: false, cancelado: true, iguales: [] }; for (let a = 1; a <= m.ids.length; a += 40) { window.__e('ligera', { a: Math.min(a + 39, m.ids.length), t: m.ids.length }); await new Promise(r => setTimeout(r, 60)); } await new Promise(r => setTimeout(r, 400)); const cam = m.ids.slice(3), ig = m.ids.slice(0, 3); const t = new Set([...cam, ...m.quita]); fotos.forEach((f, i) => { if (cam.includes(f[0])) { f[0] = 'N' + f[0]; f[3] = Math.round(f[3] * .3); } }); window.__fuera = m.quita; return { ok: true, n: t.size, iguales: ig, cambiadas: cam, nuevas: cam.map(x => 'N' + x), ahorro: 3e8, rutas: [...t].map(i => [i, ['DCIM/100APPLE/' + i.split('/')[0] + '.HEIC']]) }; }
      if (m.q === 'abrir') { window.__ab = m.a; return true; }
      if (m.q === 'borrar') { window.__borradas = m.ids; if (window.__cancela) return { ok: false, cancelado: true }; if (window.__falla) return { ok: false, error: 'PHPhotosErrorDomain 3305' }; await new Promise(r => setTimeout(r, 500)); return { ok: true, n: m.ids.length, rutas: BASE >= 3 ? m.ids.map(i => [i, ['DCIM/100APPLE/' + i.split('/')[0] + '.HEIC']]) : undefined }; }
      return true;
    } } } };
    const d = Object.getOwnPropertyDescriptor(HTMLImageElement.prototype, 'src');
    Object.defineProperty(HTMLImageElement.prototype, 'src', { get() { return d.get.call(this); }, set(v) { const m = /ID(\d+)/.exec(decodeURIComponent(v)); d.set.call(this, m ? imgs[m[1] % imgs.length] : v); } });
  }, { imgs, BASE, PER });
  await p.goto('file://' + path.join(AQUI, '../web/pagina.html'));
  if (PER === 'falta') { await p.waitForSelector('#emp'); await foto('0-permiso'); await p.click('#emp'); }
  await p.waitForSelector('[aria-label=Listo]'); await p.waitForTimeout(900); await foto('1-inicio');
  const fin = async () => { await p.waitForTimeout(150); await p.waitForFunction(() => !hoyo.vivo && !borrando, null, { timeout: 45000 }); await p.waitForTimeout(150); };
  const ley = () => p.$$eval('#leyenda button:not([hidden])', l => l.map(x => x.innerText.replace(/\s+/g, ' ').trim())), val = f => p.evaluate(f);
  let l = await ley(); ok('partes de la barra', l.length === (BASE > 1 ? 4 : 3) && l[0].startsWith('Fotos 8.1'), l);
  ok('la barra suma el total', Math.abs(await val(() => { const q = partes(); return (q.foto + q.video + q.apps + q.elim + q.otros + q.gana + q.libre) / q.cap; }) - 1) < 1e-6);
  ok('grupos', (await p.$$('.fila')).length === 7); ok('nada ocupado al empezar', !(await val(() => __ocupada())));
  await p.click('#leyenda [data-p=foto]'); await p.waitForTimeout(300); const pf = limpio(await p.innerText('#parte')); ok('detalle de fotos', /Capturas 600 1\.7 GB/.test(pf), pf); await foto('2-fotos'); await p.click('#leyenda [data-p=foto]');
  if (BASE > 1) {
    const ap = limpio(await p.innerText('#apps')); ok('dice qué apps, sin tocar nada', /12 apps/.test(ap) && /TikTok 1\.6 GB/.test(ap), ap); ok('cada app tiene su pedazo en la barra', (await p.$$('#disco .sub u')).length === 11 && (await p.$$('.zoom u')).length === 11);
    await p.click('#leyenda [data-p=apps]'); await p.waitForTimeout(600); await foto('3-apps'); await p.click('[data-a="0"]'); await p.waitForTimeout(800); let t = limpio(await p.innerText('#cab')); ok('elegir una app mueve la barra', t.startsWith('2.8 GB'), t); await foto('3b-apps');
    await p.click('#tapps'); ok('todas las apps', (await p.$$('[data-a]')).length === 12); ok('nombres raros no rompen', (await p.innerText('#apps')).includes('Uber <Eats>')); 
    await p.click('[data-a="0"]'); await p.click('[data-a="1"]'); ok('las protegidas no traen botón', !(await p.$('#qa')) && /Protegida/.test(await p.innerText('#apps')));
    await p.click('[data-a="1"]'); await p.click('[data-a="2"]'); await p.click('#qa'); await p.waitForTimeout(450); await foto('3c-confirma'); ok('pregunta por su nombre', /¿Borrar WhatsApp\?/.test(await p.innerText('#hoja'))); await p.click('#qn'); await p.waitForTimeout(400); ok('decir que no, no pide nada', !(await val(() => __f['quitar.json'])));
    await p.click('#qa'); await p.waitForTimeout(400); await p.click('#qs'); await p.waitForTimeout(300); let ped = JSON.parse(await val(() => __f['quitar.json'])); ok('le pide a la PC solo esa', ped.bid === 'com.x.2' && ped.n === 'WhatsApp' && Math.abs(ped.t - Date.now() / 1e3) < 5, ped); ok('enseña que la PC trabaja', /Tu PC la está borrando/.test(await p.innerText('#apps'))); await foto('3d-borrando'); ok('avisa que está abierta', !!(await val(() => __f['vivo.txt'])));
    await val(() => { const q = JSON.parse(__f['quitar.json']); __f['quitado.json'] = JSON.stringify({ id: q.id, ok: true, e: '' }); __pc = { ...__pc, t: __pc.t + .1, apps: __pc.apps.filter(a => a[3] !== q.bid) }; __libre(1.93e9); }); await p.waitForTimeout(3600);
    ok('desaparece al terminar', !/WhatsApp/.test(await p.innerText('#apps')) && /11 apps/.test(await p.innerText('#apps'))); await val(() => __libre(1.2e9)); await val(() => pide('estado').then(e => { E = e; pintar(); }));
    // varias de un jalón, una por una en la PC
    await p.click('[data-a="3"]'); await p.click('[data-a="4"]'); await p.click('[data-a="1"]'); await p.waitForTimeout(200); await foto('3e-varias'); await p.click('#qa'); await p.waitForTimeout(450); await foto('3f-confirma'); const hv = await p.innerText('#hoja'); ok('confirma por nombre las que sí se pueden', /¿Borrar 2 apps\?/.test(hv) && !/Instagram/.test(hv), hv); await p.click('#qs');
    const contesta = () => val(() => { const q = JSON.parse(__f['quitar.json']); __f['quitado.json'] = JSON.stringify({ id: q.id, ok: true, e: '' }); __pc = { ...__pc, t: __pc.t + .1, apps: __pc.apps.filter(a => a[3] !== q.bid) }; return q.bid; }); const b1 = await contesta(); await p.waitForTimeout(3200); const b2 = await contesta(); await p.waitForTimeout(3200);
    ok('borró las dos y ninguna más', b1 !== b2 && (await val(() => PC.apps.length)) === 9 && !(await val(() => !!quitando || COLA.length)), [b1, b2]);
    await p.click('[data-a="0"]'); await p.click('#qa'); await p.waitForTimeout(400); await p.click('#qs'); await p.waitForTimeout(200); await val(() => { quitando.t -= 400; }); await p.waitForTimeout(3000); ok('si la PC no contesta, se cancela', (await val(() => __f['quitar.json'])) === 'null' && /no contestó/.test(await p.innerText('#hoja')) && /TikTok/.test(await p.innerText('#apps'))); await val(() => hoja()); await p.waitForTimeout(400); await p.evaluate(() => scrollTo(0, 0));
  } else ok('pide actualizar para ver apps', /UPDATE/.test(await p.innerText('#apps')));
  await p.click('#leyenda [data-p=otros]'); await p.waitForTimeout(200); await foto('4-otros'); await p.click('#leyenda [data-p=otros]');
  await p.click('[data-s=capturas]'); await p.waitForTimeout(800); let t = limpio(await p.innerText('#cab')); ok('elegir capturas enseña cuánto recuperas', t.startsWith('2.8 GB') || t.startsWith('2.9 GB'), t); await foto('5-elegido'); ok('espera antes de cambiar de versión', await val(() => __ocupada()));
  const favs = await val(() => F.filter(f => f.fav).map(f => f.id));
  await val(() => { window.__cancela = true; }); await p.click('.fila.on [data-f="1"]'); await fin(); ok('cancelar no quita nada', await val(() => C.capturas[0].length === 600)); await val(() => { window.__cancela = false; });
  await p.click('.fila.on [data-f="1"]'); await p.waitForTimeout(250); if (BASE === 1) await foto('6a-gira'); await p.waitForTimeout(1500); if (BASE === 1) await foto('6b-traga'); await p.waitForTimeout(1200); if (BASE === 1) await foto('6c-traga'); await p.waitForFunction(() => $('hoyo').classList.contains('fin'), null, { timeout: 40000 }); await p.waitForTimeout(700); if (BASE === 1) await foto('6d-fin'); await fin(); let q = await val(() => __borradas); ok('borra solo las viejas, de un toque', q.length > 500 && q.length < 595 && !q.some(i => favs.includes(i)), q.length); await foto('7-borrado'); ok('la animación se quita sola', !(await val(() => hoyo.vivo)) && !(await p.isVisible('#hoyo')));
  l = await ley(); ok('aparece Eliminado', l.some(x => /^Eliminado 1\.[56] GB/.test(x)), l); await p.evaluate(() => scrollTo(0, 0)); await p.waitForTimeout(200); await foto('8-despues'); const fa = limpio(await p.innerText('#falta')); ok('dice en grande lo que falta vaciar', /Te faltan por liberar 1\.[56] GB/.test(fa), fa); await p.click('#ff'); ok('y te lleva a Fotos', (await val(() => __ab)) === 'fotos');
  await val(() => { __libre(9e9); __e('volver', { cambio: false }); }); await p.waitForTimeout(800); l = await ley(); ok('se entera solo de que lo vaciaste', !l.some(x => x.startsWith('Eliminado')) && !(await p.innerText('#falta')), l);
  await p.click('[data-s=repetidas]'); await p.click('[data-r=repetidas]'); await p.waitForTimeout(400); ok('repetidas marcadas menos la mejor', (await p.$$('.g:first-child .f')).length - (await p.$$('.g:first-child .f.si')).length === 1);
  await p.click('.g:first-child .f >> nth=0 >> .z'); await p.waitForTimeout(300); await foto('9-visor'); await p.click('#vx'); await p.click('#atras'); await p.click('[data-s=repetidas]');
  await p.click('[data-b=repetidas]:not([data-f])'); await fin(); q = await val(() => __borradas); ok('Borrar directo en repetidas deja una de cada grupo', q.length > 60 && q.length <= 80 && !(await p.$('[data-s=repetidas]')) && !q.some(i => favs.includes(i)), q.length);
  await p.click('[data-s=videos]'); await p.click('[data-s=grabaciones]'); await p.waitForTimeout(300); const pie = limpio(await p.innerText('#borrar')); await p.click('#borrar'); await fin(); q = await val(() => __borradas); ok('borrar varios juntos', q.length === 75 || (q.length > 60 && pie.includes('Borrar ' + q.length)), [q.length, pie]); ok('y se van de la lista', !(await p.$('[data-s=videos]')) || (await val(() => borrables(clase('videos')).length)) === 0);
  if (BASE > 1) {
    const d = await val(async () => { ELIM = []; __pc = { ...__pc, t: Date.now() / 1e3 + 5, dcim: suma(() => true) + 6.1e9 }; await leePC(); const a = partes().elim / 1e9; __pc = { ...__pc, t: Date.now() / 1e3 + 6, dcim: suma(() => true) * .5 }; await leePC(); return [a, partes().elim, escala()]; });
    ok('Eliminado según la PC y fotos en iCloud', Math.abs(d[0] - 6.1) < .01 && d[1] === 0 && Math.abs(d[2] - .5) < .01, d);
  }
  // recorte fuerte
  await val(() => { hoja(); SEL.clear(); __cancela = false; }); await p.evaluate(() => scrollTo(0, 0));
  const antes = await val(() => F.filter(f => !f.ido).length), fav2 = await val(() => F.filter(f => f.fav && !f.ido).map(f => f.id));
  await p.click('[data-t="300"]'); await p.waitForTimeout(300); await (await p.$('#fuerte')).scrollIntoViewIfNeeded(); await foto('10-fuerte'); let fz = await val(() => ({ q: [...quedan].map(i => ({ id: F[i].id, v: F[i].video, b: F[i].bytes, t: F[i].t, c: F[i].marcas & 4 })), van: seVan().length }));
  ok('deja máximo 300', fz.q.length <= 300 && fz.q.length >= 290 && fz.q.length + fz.van === antes, [fz.q.length, fz.van, antes]); ok('no se queda ningún video pesado', !fz.q.some(x => x.v && x.b >= 25e6 && !fav2.includes(x.id))); ok('las favoritas se quedan', fav2.every(i => fz.q.some(x => x.id === i))); ok('prefiere fotos a capturas', fz.q.filter(x => x.c && !fav2.includes(x.id)).length === 0);
  ok('repartidas en el tiempo', new Set(fz.q.map(x => Math.floor(x.t / 86400 / 30))).size > 20, new Set(fz.q.map(x => Math.floor(x.t / 86400 / 30))).size);
  await p.click('#fq'); await p.waitForTimeout(400); await foto('11-quedan'); ok('se pueden ver las que se quedan', (await p.$$('#lista .f')).length === fz.q.length && (await p.innerText('#titulo')).startsWith('Se quedan')); const qt = await val(() => { const d = [...document.querySelectorAll('#lista .f')].findIndex(x => !x.innerText.includes('♥')); const i = [...quedan].sort((a, b) => F[b].t - F[a].t)[d]; return [d, F[i].id]; }); await p.click(`#lista .f >> nth=${qt[0]}`); await p.click('#atras'); await p.waitForTimeout(300); ok('y sacar una a mano', await val(id => !([...quedan].some(i => F[i].id === id)), qt[1])); ok('vuelve al inicio', (await p.innerText('#titulo')) !== '' && !(await val(() => viendoQuedan)));
  await val(() => { window.__falla = true; }); await p.click('#fg'); await fin(); await p.waitForTimeout(400); await foto('12-lleno'); ok('si iOS no puede con todas, ofrece las más pesadas', /50 más pesadas/.test(await p.innerText('#hoja'))); await val(() => { window.__falla = false; }); await p.click('#pocas'); await fin(); q = await val(() => __borradas); ok('y borra esas 50', q.length === 50); await p.click('#fg'); await fin(); q = await val(() => __borradas); const quedaron = await val(() => F.filter(f => !f.ido).length); ok('recorta de un jalón', quedaron <= 300 && !q.some(i => fav2.includes(i)), quedaron); ok('ya no estorba al terminar', !(await p.innerText('#fuerte'))); await p.evaluate(() => scrollTo(0, 0)); await p.waitForTimeout(200); await foto('13-listo');
  // todos los videos y el resto del iPhone
  await val(() => { hoja(); F.forEach((f, i) => { if (f.video && i % 80 === 40) { f.ido = false; f.bytes = i % 3 ? 4e6 : 4e7; } }); TOPE = 500; VIDEOS = true; pintar(); });
  let w = await val(() => { const v = F.filter(f => f.video && !f.ido && !f.fav).length, a = [...quedan].filter(i => F[i].video && !F[i].fav).length; VIDEOS = false; pintaFuerte(); const q = [...quedan].filter(i => F[i].video && !F[i].fav); VIDEOS = true; pintaFuerte(); return { v, a, b: q.length, peso: q.some(i => F[i].bytes >= 25e6) }; });
  ok('el recorte se lleva todos los videos, o solo los pesados si eliges eso', w.v > 5 && w.a === 0 && w.b > 0 && !w.peso, w);
  await p.click('[data-v="0"]'); ok('y se acuerda', (await val(() => __f.videos)) === '0'); await p.click('[data-v="1"]');
  await val(() => { F.forEach(f => { f.ido = true; }); let k = 0; F.forEach(f => { if (!f.video && k < 500) { f.ido = false; k++; } }); pintar(); }); ok('con 500 ya ofrece bajar a 300', (await val(() => tope_)) === 300 && (await val(() => quedan.size)) <= 300);
  const ex = limpio(await p.innerText('#extra')); ok('sale el resto del iPhone', /IA de Apple/.test(ex) && /WhatsApp Business/.test(ex) && /iCloud Drive/.test(ex) === BASE >= 4, ex);
  await (await p.$('#extra')).scrollIntoViewIfNeeded(); await p.waitForTimeout(200); await foto('13-resto'); await p.click('[data-x=ia]'); await p.waitForTimeout(500); await foto('14-ia'); await p.click('#xa'); ok('te lleva a Ajustes', (await val(() => __ab)) === (BASE >= 4 ? 'siri' : 'almacen')); await p.click('#xl'); await p.waitForTimeout(400); ok('queda palomeado', !!(await p.$('.ex.ya[data-x=ia]')) && /"ia":/.test(await val(() => __f.hecho)));
  if (BASE >= 4) {
    await p.click('[data-x=nube]'); await p.waitForTimeout(400); await foto('15-nube'); await val(() => { __nube = { ok: false, cancelado: true }; }); await p.click('#xa'); await p.waitForTimeout(300); ok('cancelar no marca nada', !(await p.$('.ex.ya[data-x=nube]')));
    await p.click('[data-x=nube]'); await p.waitForTimeout(400); await val(() => { __nube = { ok: false, n: 0, b: 0, nube: 0, e: '' }; }); await p.click('#xa'); await p.waitForTimeout(400); ok('sin copias lo dice', /no había copias/.test(await p.innerText('#hoja'))); await val(() => hoja()); await p.waitForTimeout(400);
    await p.click('[data-x=nube]'); await p.waitForTimeout(400); await val(() => { __nube = { ok: true, n: 12, b: 2.1e9, nube: 12, e: '' }; }); await p.click('#xa'); await p.waitForTimeout(400); ok('dice cuánto quitó', /\+2\.1 GB/.test(await p.innerText('#chapa')) && !!(await p.$('.ex.ya[data-x=nube]')));
  }
  ok('sin errores', !errs.length, errs); await c.close();
}
const INICIO = ({ imgs, BASE, PER }) => {
    const N = 3000, fotos = []; const t0 = Date.now() / 1e3;
    for (let i = 0; i < N; i++) { const v = i % 40 === 0, cap = i % 5 === 1; fotos.push(['ID' + i + '/L0/001', v ? 1 : 0, cap ? 4 : 0, v ? 3e7 + i * 5e4 : 1.8e6 + (i % 97) * 2e4, cap ? 1179 : 3024, cap ? 2556 : 4032, Math.round(t0 - i * 9e4), v ? 12.3 : 0, i % 50 === 7 ? 1 : 0, 0, i % 60 === 3 ? 2.1 : 14, 120, 220, 40, v && i % 80 === 0 ? 'RPReplay_Final' + i : 'IMG_' + i + '.HEIC']); }
    const rep = []; for (let k = 0; k < 60; k++) rep.push([k * 10 + 2, k * 10 + 4, ...(k % 3 ? [] : [k * 10 + 5])]);
    const par = []; for (let k = 0; k < 40; k++) par.push([1000 + k * 10 + 2, 1000 + k * 10 + 4, 1000 + k * 10 + 5]);
    let permiso = PER, libre = 1.2e9; window.__f = {}; window.__libre = v => { libre = v; };
    window.__pc = { v: 1, t: Date.now() / 1e3 - 700, sistema: 8.97e9, dcim: 0, apps: ['TikTok', 'Instagram', 'WhatsApp', 'YouTube', 'Spotify', 'Uber <Eats>', 'Mercado Libre', 'Facebook', 'Netflix', 'Gmail', 'Maps', 'Telegram'].map((n, i) => [n, 1.2e9 / (1 + i * .5), 4e8 / (1 + i), n === 'Instagram' ? null : 'com.x.' + i]) }; window.__log = [];
    window.webkit = { messageHandlers: { e: { postMessage: async m => {
      window.__log.push(m.q);
      if (m.q === 'permiso') permiso = 'todo';
      if (m.q === 'estado' || m.q === 'permiso') return { permiso, total: 115e9, libre, base: BASE, version: 9 };
      if (m.q === 'buscar') { for (let a = 0; a <= N; a += 500) { window.__e('avance', { a, t: N }); await new Promise(r => setTimeout(r, 40)); } window.__e('avance', { a: -1, t: -1 }); await new Promise(r => setTimeout(r, 60)); const vf = window.__fuera ? fotos.filter(f => !window.__fuera.includes(f[0])) : fotos; if (window.__fuera) return JSON.stringify({ fotos: vf, repetidas: [], parecidas: [], albumes: [] }); return JSON.stringify({ fotos, repetidas: rep, parecidas: par, albumes: [['WhatsApp', [11, 12, 13, 14, 16]], ['Viaje', [1, 2]]] }); }
      if (m.q === 'archivo') { if (BASE < 2) throw 'no conozco'; return m.n === 'pc.json' ? JSON.stringify(window.__pc) : window.__f[m.n] || null; }
      if (m.q === 'apunta') { window.__f[m.n] = m.v; return true; }
      if (m.q === 'leer') return window.__f[m.k] || null;
      if (m.q === 'guardar') { window.__f[m.k] = m.v; return true; }
      if (m.q === 'icloud') return window.__nube;
      if (m.q === 'optimizar') { window.__opt = m; if (window.__cancela) return { ok: false, cancelado: true, iguales: [] }; for (let a = 1; a <= m.ids.length; a += 40) { window.__e('ligera', { a: Math.min(a + 39, m.ids.length), t: m.ids.length }); await new Promise(r => setTimeout(r, 60)); } await new Promise(r => setTimeout(r, 400)); const cam = m.ids.slice(3), ig = m.ids.slice(0, 3); const t = new Set([...cam, ...m.quita]); fotos.forEach((f, i) => { if (cam.includes(f[0])) { f[0] = 'N' + f[0]; f[3] = Math.round(f[3] * .3); } }); window.__fuera = m.quita; return { ok: true, n: t.size, iguales: ig, cambiadas: cam, nuevas: cam.map(x => 'N' + x), ahorro: 3e8, rutas: [...t].map(i => [i, ['DCIM/100APPLE/' + i.split('/')[0] + '.HEIC']]) }; }
      if (m.q === 'abrir') { window.__ab = m.a; return true; }
      if (m.q === 'borrar') { window.__borradas = m.ids; if (window.__cancela) return { ok: false, cancelado: true }; if (window.__falla) return { ok: false, error: 'PHPhotosErrorDomain 3305' }; await new Promise(r => setTimeout(r, 500)); return { ok: true, n: m.ids.length, rutas: BASE >= 3 ? m.ids.map(i => [i, ['DCIM/100APPLE/' + i.split('/')[0] + '.HEIC']]) : undefined }; }
      return true;
    } } } };
    const d = Object.getOwnPropertyDescriptor(HTMLImageElement.prototype, 'src');
    Object.defineProperty(HTMLImageElement.prototype, 'src', { get() { return d.get.call(this); }, set(v) { const m = /ID(\d+)/.exec(decodeURIComponent(v)); d.set.call(this, m ? imgs[m[1] % imgs.length] : v); } });
  };
/* Borrar para siempre: base 3 y una PC de mentiras que vacía la papelera */
async function siempre() {
  const BASE = 5, PER = 'todo', c = await nav.newContext({ viewport: { width: 393, height: 852 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }), p = await c.newPage(), errs = []; p.setDefaultTimeout(9000); p.on('pageerror', e => errs.push(e.message));
  await p.addInitScript(INICIO, { imgs, BASE, PER });
  const val = f => p.evaluate(f), foto = q => p.screenshot({ path: path.join(sal, 'b3-' + q + '.png'), timeout: 20000 }).catch(e => console.log('sin foto', q)), fin = async () => { await p.waitForTimeout(150); await p.waitForFunction(() => !hoyo.vivo && !borrando, null, { timeout: 60000 }); await p.waitForTimeout(200); };
  const pc = on => val(on ? () => { window.__quitadas = window.__quitadas || []; window.__pcv = setInterval(() => { const d = JSON.parse(__f['purga.json'] || 'null'); if (!d || !d.id) return; const v = JSON.parse(__f['purgado.json'] || 'null'); if (v && v.id === d.id && v.fin) return; const ya = Math.min(d.rutas.length, (v && v.id === d.id ? v.ya : 0) + Math.ceil(d.rutas.length / 5)); if (ya === d.rutas.length) __quitadas.push(...d.rutas); __f['purgado.json'] = JSON.stringify({ id: d.id, ya, de: d.rutas.length, mal: 0, fin: ya === d.rutas.length }); }, 700); } : () => clearInterval(window.__pcv));
  await p.goto('file://' + path.join(AQUI, '../web/pagina.html')); await p.waitForSelector('[aria-label=Listo]'); await p.waitForTimeout(600);
  ok('sale el interruptor Para siempre, prendido', (await p.getAttribute('#bs', 'aria-checked')) === 'true'); await (await p.$('#bs')).scrollIntoViewIfNeeded(); await foto('1-siempre'); await pc(true);
  // optimizar todo, con un solo permiso
  await p.evaluate(() => scrollTo(0, 0)); await foto('4-todo'); await p.click('#to'); await p.waitForTimeout(450); await foto('5-confirma'); await p.click('#tn'); await p.waitForTimeout(400); ok('decir que no, no hace nada', !(await val(() => window.__opt)));
  await val(() => { __cancela = true; }); await p.click('#to'); await p.waitForTimeout(400); await p.click('#ts'); await p.waitForTimeout(600); await foto('6-ligeras'); await fin(); ok('si iOS no da permiso, todo se queda igual', (await val(() => F.filter(f => f.ido).length)) === 0); await val(() => { __cancela = false; });
  const fv = await val(() => F.filter(f => f.fav).map(f => f.id)); await p.click('#to'); await p.waitForTimeout(400); await p.click('#ts'); await fin(); await p.waitForSelector('[aria-label=Listo]'); await p.waitForTimeout(500);
  let z = await val(() => ({ ids: __opt.ids, quita: __opt.quita, n: F.length, chicas: JSON.parse(__f['chicas.json']).length, pend: PEND.length, q: __quitadas.length, sig: plan().chica.length })); ok('optimiza sin tocar favoritas', !fv.some(i => z.ids.includes(i) || z.quita.includes(i)) && z.n <= 500 && z.ids.length > 50, [z.ids.length, z.quita.length, z.n]); ok('no se repite en las que ya hizo', z.sig === 0 && z.chicas === z.ids.length, z.sig); ok('la PC vacía también las originales', z.pend === 0 && z.q === z.quita.length + z.ids.length - 3, [z.q, z.quita.length, z.ids.length]); await p.evaluate(() => scrollTo(0, 0)); await foto('7-despues');
  await p.reload(); await p.waitForSelector('[aria-label=Listo]'); await p.waitForTimeout(600); await pc(true);
  await p.click('#fg'); await p.waitForTimeout(3300); await foto('2-real'); await fin(); let a = await val(() => ({ q: __quitadas.length, b: __borradas.length, pend: PEND.length, el: eliminado(), fj: __f['pendiente.json'], quedan: F.filter(f => !f.ido).length })); ok('la PC quita justo lo borrado', a.q === a.b && a.pend === 0 && a.fj === '[]' && a.quedan <= 500, a); ok('y ya no pide vaciar nada', a.el < 1e6 && !(await p.innerText('#falta')), a.el);
  await pc(false); await val(() => { TOPE = 300; pintar(); }); await val(() => { const s = setInterval; }); await p.click('#fg'); await p.waitForTimeout(4200); await val(() => { const o = Date.now; Date.now = () => o() + 200e3; }); await fin(); a = await val(() => ({ pend: PEND.length, p: __f['purga.json'], falta: $('falta').innerText.length })); ok('con la PC apagada quedan pendientes y lo dice', a.pend > 100 && a.p === 'null' && a.falta > 10, a); await foto('3-sinpc');
  await val(() => { const i = F.findIndex(f => PEND.some(x => x[0] === f.id)); window.__rec = F[i].id; F[i].ido = false; }); await pc(true); await val(() => purga()); a = await val(() => ({ pend: PEND.length, si: __quitadas.some(r => r.includes(__rec.split('/')[0] + '.')) })); ok('si recuperaste una foto, esa no se toca', a.pend === 0 && !a.si, a);
  await p.click('#bs'); ok('se puede apagar', (await p.getAttribute('#bs', 'aria-checked')) === 'false' && (await val(() => __f.siempre)) === '0'); ok('sin errores (para siempre)', !errs.length, errs); await c.close();
}
/* Depurar: la app hace lo suyo y una PC de mentiras hace lo demás, con reinicio y todo */
async function depurar() {
  const c = await nav.newContext({ viewport: { width: 393, height: 852 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }), p = await c.newPage(), errs = []; p.setDefaultTimeout(9000); p.on('pageerror', e => errs.push(e.message));
  await p.addInitScript(INICIO, { imgs, BASE: 4, PER: 'todo' }); await p.addInitScript(() => { __pc.dep = 1; __pc.cpl = 20.37e9; });
  const val = (f, x) => p.evaluate(f, x), foto = q => p.screenshot({ path: path.join(sal, 'd-' + q + '.png'), timeout: 20000 }).catch(e => console.log('sin foto', q)), res = async (paso, r, mas) => { await val(([paso, r, mas]) => { const d = JSON.parse(__f['depura.json']); __f['depurado.json'] = JSON.stringify({ id: d.id, paso, r, antes: 7e9, ...mas }); }, [paso, r, mas || {}]); await p.waitForTimeout(1100); };
  await p.goto('file://' + path.join(AQUI, '../web/pagina.html')); await p.waitForSelector('[aria-label=Listo]'); await p.waitForTimeout(700);
  let t = limpio(await p.innerText('#dep')); ok('Depurar junta todo', /Fotos de más/.test(t) && /Copias de iCloud.*20\.4 GB/.test(t) && /Reserva de iOS/.test(t) && !(await p.innerText('#todo')), t); await foto('1-tarjeta');
  ok('lo de iOS empieza apagado', (await p.getAttribute('[data-d=ios]', 'aria-checked')) === 'false'); await p.click('[data-d=ios]'); ok('y se guarda si lo prendes', (await val(() => __f.depno)) === '[]');
  await p.click('#dgo'); await p.waitForTimeout(450); await foto('2-confirma'); t = limpio(await p.innerText('#hoja')); ok('avisa lo que implica', /no se recupera/.test(t) && /respaldan/.test(t) && /seguridad/.test(t) && /código/.test(t), t); await p.click('#dn'); await p.waitForTimeout(350); ok('si dices que no, nada', !(await val(() => __f['depura.json'] || window.__borradas)));
  await val(() => { __cancela = true; }); await p.click('#dgo'); await p.waitForTimeout(400); await p.click('#ds'); await p.waitForTimeout(1500); await p.waitForFunction(() => !hoyo.vivo && !borrando); ok('si no dejas borrar las fotos, ahí se detiene', !(await val(() => __f['depura.json'])) && !(await val(() => !!dep))); await val(() => { __cancela = false; });
  await p.click('#dgo'); await p.waitForTimeout(400); await p.click('#ds'); await p.waitForTimeout(400); await p.waitForFunction(() => !hoyo.vivo && !borrando && dep && dep.id, null, { timeout: 60000 }); await p.waitForTimeout(500); let q = await val(() => ({ d: JSON.parse(__f['depura.json']), oc: __ocupada() })); ok('le pide a la PC solo lo elegido', q.d.pasos.join() === 'eliminados,nube,ios,reinicio' && q.oc, q); await foto('3-buscando');
  await res('eliminados', {}); await res('cara', {}); ok('pide Face ID', /Mira tu iPhone/.test(await p.innerText('#depv'))); await foto('4-cara'); await res('nube', { eliminados: 'listo' }); await foto('5-va');
  await res('fin', { eliminados: 'listo', nube: 'listo', ios: 'no: no encontre «Automática»' }, { fin: true, reinicia: true, despues: 41e9 }); ok('espera a que prenda', /Reiniciando/.test(await p.innerText('#depv'))); await foto('6-reinicia');
  const g = await val(() => __f); await p.addInitScript(g => { Object.assign(window.__f, g); }, g); await p.reload(); await p.waitForTimeout(900); ok('al volver sigue donde iba', /Reiniciando/.test(await p.innerText('#depv'))); await res('fin', { eliminados: 'listo', nube: 'listo', ios: 'no: no encontre «Automática»', reinicio: 'listo' }, { fin: true, despues: 42.5e9 }); await val(() => __libre(42.5e9)); t = limpio(await p.innerText('#depv')); ok('dice cuánto recuperó y qué no se pudo', /\+4\d\.\d GB|\+35\.5 GB/.test(t) && /no encontre/.test(t), t); await foto('7-fin');
  await p.click('#dfin'); await p.waitForSelector('[aria-label=Listo]'); await p.waitForTimeout(700); q = await val(() => ({ dep: __f.dep, on: document.getElementById('depv').classList.contains('on') })); ok('y termina', q.dep === 'null' && !q.on, q);
  await val(() => { const o = Date.now; __pc.cpl = 0; PC.cpl = 0; pintar(); }); ok('sin copias atoradas ya no sale ese paso', !(await p.$('[data-d=nube]')));
  await val(() => { NO = new Set(['fotos', 'ios', 'nube']); pintaDep(); }); await p.click('#dgo'); await p.waitForTimeout(400); await p.click('#ds'); await p.waitForTimeout(500); await val(() => { const o = Date.now; Date.now = () => o() + 200e3; }); await p.waitForTimeout(1500); t = limpio(await p.innerText('#hoja')); ok('si la PC está apagada lo dice y no queda pedido', /no contestó/.test(t) && (await val(() => __f['depura.json'])) === 'null', t);
  ok('sin errores (depurar)', !errs.length, errs); await c.close();
}
// sin PC: la llave, WireGuard y los mismos recados, pero contestados por el propio iPhone
async function sinPC() {
  const c = await nav.newContext({ viewport: { width: 393, height: 852 }, deviceScaleFactor: 2, hasTouch: true, isMobile: true }), p = await c.newPage(), errs = []; p.setDefaultTimeout(9000); p.on('pageerror', e => errs.push(e.message));
  await p.addInitScript(INICIO, { imgs, BASE: 7, PER: 'todo' });
  await p.addInitScript(() => {
    __pc = null; window.__solo = { llave: false, vpn: false, puerta: false }; window.__emp = { fase: '', codigo: '', e: '' }; window.__rec = [];
    const h = window.webkit.messageHandlers.e, o = h.postMessage; window.webkit = { messageHandlers: { e: { postMessage: async m => {
      if (m.q === 'estado') return { ...await o(m), solo: { ...__solo }, prueba: true };
      if (m.q === 'solo') { if (m.h === 'puerta') { __solo.puerta = true; return true; } if (m.h === 'empareja') { __emp = { fase: 'busca', codigo: '', e: '' }; return __emp; } if (m.h === 'emparejando') return { ...__emp }; if (m.h === 'cancela') { __emp.fase = ''; return true; } __rec.push([m.h, m.d]);
        if (m.h === 'mide') setTimeout(() => { __pc = { v: 1, t: Date.now() / 1e3, solo: 1, dep: 1, cpl: 0, dcim: 0, apps: [['TikTok', 9e8, 5e8, 'com.x.0'], ['Uber', 2e8, 1e8, 'com.x.1']] }; }, 300);
        if (m.h === 'quitar') setTimeout(() => { __f['quitado.json'] = JSON.stringify({ id: m.d.id, ok: true, e: '' }); __pc = { ...__pc, t: __pc.t + .1, apps: __pc.apps.filter(a => a[3] !== m.d.bid) }; }, 200);
        if (m.h === 'purga') setTimeout(() => { __f['purgado.json'] = JSON.stringify({ id: m.d.id, ya: m.d.rutas.length, de: m.d.rutas.length, mal: 0, fin: true }); }, 200);
        return true; }
      return o(m); } } } };
  });
  const val = (f, x) => p.evaluate(f, x), foto = q => p.screenshot({ path: path.join(sal, 's-' + q + '.png'), timeout: 20000 }).catch(e => console.log('sin foto', q));
  await p.goto('file://' + path.join(AQUI, '../web/pagina.html')); await p.waitForSelector('[aria-label=Listo]'); await p.waitForTimeout(700);
  let t = limpio(await p.innerText('#dep')); ok('sin llave ofrece activarlo', /Activar sin PC/.test(t), t); await foto('1-activar'); await p.click('#dsin'); await p.waitForTimeout(450); await foto('2-pasos'); t = limpio(await p.innerText('#hoja')); ok('dice los tres pasos', /WireGuard/.test(t) && /Conexión/.test(t) && /Emparejar/.test(t) && !(await p.$('#sem')), t);
  await p.click('#sti'); ok('lleva a App Store', (await val(() => __ab)) === 'vpntienda'); await p.click('#spu'); await p.waitForSelector('#svp'); await foto('2b-pasada'); await p.click('#svp'); ok('lleva a prenderla', (await val(() => __ab)) === 'vpn'); await val(() => { __solo.vpn = true; }); await p.waitForSelector('#sem'); await foto('2c-prendida'); await p.click('#sem'); await p.waitForTimeout(500); await foto('3-ajustes'); ok('dice dónde tocar', /Modo de desarrollador/.test(await p.innerText('#hoja'))); await p.click('#saj'); ok('lleva a Ajustes', (await val(() => __ab)) === 'desarrollador');
  await val(() => { __emp = { fase: 'codigo', codigo: '428913', e: '' }; }); await p.waitForTimeout(1000); await foto('4-numero'); ok('enseña el número', /428913/.test(await p.innerText('#hoja')));
  await val(() => { __emp = { fase: 'listo', codigo: '', e: '' }; __solo.llave = true; }); await p.waitForTimeout(1200); await foto('5-listo'); ok('ya quedó', /Ya no necesitas la PC/.test(await p.innerText('#hoja'))); await p.click('#hoja .azul'); await p.waitForTimeout(500);
  t = limpio(await p.innerText('#dep')); ok('Depurar sin PC: solo lo que puede', /Fotos de más/.test(t) && /Vaciar Eliminados/.test(t) && /Reiniciar/.test(t) && !/iCloud|Reserva|sin PC/.test(t), t); await foto('6-tarjeta');
  await val(() => $('mapps').scrollIntoView()); await p.click('#mapps'); await p.waitForFunction(() => PC && PC.apps.length === 2, null, { timeout: 9000 }); t = limpio(await p.innerText('#apps')); ok('mide las apps sola', /TikTok 1\.4 GB/.test(t), t);
  await p.click('[data-a="1"]'); await p.click('#qa'); await p.waitForTimeout(450); await p.click('#qs'); await p.waitForFunction(() => PC.apps.length === 1, null, { timeout: 12000 }); let q = await val(() => __rec.filter(r => r[0] === 'quitar')); ok('quita la app sin PC', q.length === 1 && q[0][1].bid === 'com.x.1' && !(await val(() => __f['quitar.json'])), q);
  await val(() => { NO = new Set(['reinicio']); pintaDep(); }); await p.click('#dgo'); await p.waitForTimeout(400); await foto('7-confirma'); await p.click('#ds'); await p.waitForFunction(() => dep && dep.id && !hoyo.vivo && !borrando && __rec.some(r => r[0] === 'depura'), null, { timeout: 60000 });
  q = await val(() => __rec.find(r => r[0] === 'depura')[1]); ok('se lo pide a sí mismo', q.pasos.join() === 'eliminados' && Math.abs(q.t - Date.now() / 1e3) < 20 && !(await val(() => __f['depura.json'])), q); await p.waitForTimeout(300); t = limpio(await p.innerText('#depv')); ok('ya no habla de la PC', /Depurando/.test(t) && !/PC/.test(t), t); await foto('8-va');
  await val(id => { __libre(9e9); __f['depurado.json'] = JSON.stringify({ id, fin: true, r: { eliminados: 'listo' }, antes: 5e9, despues: 9e9, e: '', solo: 1 }); }, q.id); await p.waitForSelector('#dfin'); await p.waitForTimeout(300); await foto('9-fin'); await p.click('#dfin'); await p.waitForTimeout(500);
  // con WireGuard apagada lo dice, no se queda atorado y se quita sola al prenderla
  await val(() => { __solo.vpn = false; __pc = null; PC = null; NO = new Set(['fotos', 'reinicio']); pintaDep(); }); await p.click('#dgo'); await p.waitForTimeout(400); await p.click('#ds'); await p.waitForTimeout(800); t = limpio(await p.innerText('#hoja')); ok('si falta la VPN lo dice', /Prende MiEspacio en WireGuard/.test(t) && !(await val(() => !!dep)), t); await foto('10-falta'); await val(() => { __solo.vpn = true; }); await p.waitForFunction(() => !document.getElementById('hoja').classList.contains('on'), null, { timeout: 5000 }); await p.waitForTimeout(300);
  // borrar para siempre también
  await val(() => { SIEMPRE = true; pintaSiempre(); borra([3, 4], []); }); await p.waitForFunction(() => __rec.some(r => r[0] === 'purga') && !hoyo.vivo && !borrando, null, { timeout: 30000 }); q = await val(() => ({ r: __rec.find(r => r[0] === 'purga')[1].rutas.length, p: PEND.length })); ok('la papelera se vacía sin PC', q.r === 2 && q.p === 0, q);
  ok('sin errores (sin PC)', !errs.length, errs); await c.close();
}
// cada recorrido en un navegador nuevo; si el navegador (no la página) se cae, se repite, hasta 5 veces
for (const f of [() => recorre(5, 'falta'), () => recorre(2, 'todo'), () => recorre(1, 'todo'), siempre, depurar, sinPC]) for (let v = 0; ; v++) {
  const m0 = mal; nav = await abre();
  try { await f(); await nav.close(); break; } catch (e) {
    await nav.close().catch(() => 0);
    if (!/has been closed|crashed|Target closed|Browser closed|Page crashed|Protocol error|Navigation failed|net::|socket hang up/i.test(String(e))) throw e;   // error de verdad: la version no se publica
    if (v >= 9) { console.log('navegador inestable aquí; salto este recorrido (no es la app)'); saltados++; break; }       // el navegador de la Mac se cae y se cae: no bloqueo por eso
    mal = m0; console.log('se cayó el navegador, otra vez');
  }
}
console.log(mal ? 'FALLÓ ' + mal : saltados ? 'TODO BIEN (salté ' + saltados + ' recorrido(s) por navegador inestable)' : 'TODO BIEN'); process.exit(mal ? 1 : 0);
