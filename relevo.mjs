/* Corre en GitHub cada 10 min: toma del buzón (ntfy) el último mensaje FIRMADO por tu PC y lo guarda en la rama "datos-pc".
   Así no se pierde aunque pasen más de 12 h. No puede leerlo: va cifrado para tu iPhone. */
import crypto from 'node:crypto';
import fs from 'node:fs';
const E = JSON.parse(fs.readFileSync('enlace.json', 'utf8')), F = 'datos-pc/pc.json';
if (!E.t || !E.pc) process.exit(0);
const pub = crypto.createPublicKey({ key: { kty: 'RSA', n: E.pc.n, e: E.pc.e }, format: 'jwk' });
const ok = j => j && j.v === 3 && ['k', 'i', 'd', 'm', 'g'].every(f => typeof j[f] === 'string') &&
  crypto.verify('sha256', Buffer.from(`${j.k}.${j.i}.${j.d}.${j.m}`), pub, Buffer.from(j.g, 'base64'));
const src = process.env.BUZON_ARCHIVO ? fs.readFileSync(process.env.BUZON_ARCHIVO, 'utf8')
  : await (await fetch(`https://ntfy.sh/${E.t}/json?poll=1&since=12h`, { headers: { 'User-Agent': 'mi-sueno-relevo' } })).text();
const msgs = src.split('\n').filter(Boolean).map(l => { try { return JSON.parse(l); } catch (e) { return null; } })
  .filter(m => m && m.event === 'message' && typeof m.message === 'string').sort((a, b) => b.time - a.time);
let best = null;
for (const m of msgs) { let j; try { j = JSON.parse(m.message); } catch (e) { continue; } if (ok(j)) { best = { ...j, at: m.time }; break; } }
let old = null; try { old = JSON.parse(fs.readFileSync(F, 'utf8')); } catch (e) {}
if (!best || (old && old.at >= best.at)) { console.log('sin cambios'); process.exit(0); }
fs.mkdirSync('datos-pc', { recursive: true });
fs.writeFileSync(F, JSON.stringify(best));
fs.appendFileSync(process.env.GITHUB_OUTPUT || '/dev/null', 'cambio=1\n');
console.log('guardado', best.at);
