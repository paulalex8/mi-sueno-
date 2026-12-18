/* Corre en GitHub cada 5 min: pregunta a OpenXBL si estás conectado en tu Xbox y lo guarda CIFRADO en la rama "datos".
   Nadie más puede leerlo: solo "Mi sueño" con tu clave. */
import { webcrypto as c } from 'node:crypto';
import fs from 'node:fs';
const K = process.env.XBL_KEY, P = process.env.CLAVE, F = 'datos/xbox.json';
if (!K || !P) process.exit(0);
const enc = new TextEncoder(), dec = new TextDecoder();
const b64 = u => Buffer.from(u).toString('base64'), ub = s => new Uint8Array(Buffer.from(s, 'base64'));
async function key(salt) {
  const m = await c.subtle.importKey('raw', enc.encode(P), 'PBKDF2', false, ['deriveKey']);
  return c.subtle.deriveKey({ name: 'PBKDF2', salt, iterations: 150000, hash: 'SHA-256' }, m, { name: 'AES-GCM', length: 256 }, false, ['encrypt', 'decrypt']);
}
let list = [];
try {
  const j = JSON.parse(fs.readFileSync(F, 'utf8'));
  list = JSON.parse(dec.decode(await c.subtle.decrypt({ name: 'AES-GCM', iv: ub(j.i) }, await key(ub(j.s)), ub(j.d)))).x;
} catch (e) {}
let on = false;
try {
  const h = { 'X-Authorization': K, Accept: 'application/json', 'Accept-Language': 'es-MX' };
  const a = await (await fetch('https://xbl.io/api/v2/account', { headers: h })).json();
  const raw = await (await fetch(`https://xbl.io/api/v2/${a.profileUsers[0].id}/presence`, { headers: h })).text();
  on = /"state"\s*:\s*"Online"/i.test(raw) && /"type"\s*:\s*"(XboxOne|Scarlett|Durango|Edmonton|XboxSeries[^"]*|Anaconda|Lockhart)"/i.test(raw);
} catch (e) {}
const now = Math.floor(Date.now() / 1000);
list = (Array.isArray(list) ? list : []).filter(t => t > now - 40 * 3600);
if (on) list.push(now);
let body = JSON.stringify({ x: list });
body += ' '.repeat(4096 - (body.length % 4096)); /* mismo tamaño siempre: no deja ver cuánto jugaste */
const salt = c.getRandomValues(new Uint8Array(16)), iv = c.getRandomValues(new Uint8Array(12));
const d = await c.subtle.encrypt({ name: 'AES-GCM', iv }, await key(salt), enc.encode(body));
fs.mkdirSync('datos', { recursive: true });
fs.writeFileSync(F, JSON.stringify({ s: b64(salt), i: b64(iv), d: b64(new Uint8Array(d)) }));
