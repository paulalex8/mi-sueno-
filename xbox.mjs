/* Corre en GitHub cada 10 min: pregunta a OpenXBL si estás conectado en tu Xbox y lo guarda CIFRADO en la rama "datos".
   Va cifrado con la llave pública de tu iPhone: solo "Mi sueño" lo puede abrir.
   Su propia lista la guarda aparte, cifrada con una llave sacada de XBL_KEY (que solo GitHub conoce). */
import crypto from 'node:crypto';
import fs from 'node:fs';
const K = process.env.XBL_KEY, F = 'datos/xbox.json';
const E = JSON.parse(fs.readFileSync('enlace.json', 'utf8'));
if (!K || !E.app) process.exit(0);
const sk = crypto.createHash('sha256').update('estado:' + K).digest();
let list = [];
try {
  const s = Buffer.from(JSON.parse(fs.readFileSync(F, 'utf8')).e, 'base64');
  const d = crypto.createDecipheriv('aes-256-gcm', sk, s.subarray(0, 12)); d.setAuthTag(s.subarray(12, 28));
  list = JSON.parse(Buffer.concat([d.update(s.subarray(28)), d.final()]).toString()).x;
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
/* estado propio */
const iv0 = crypto.randomBytes(12), c0 = crypto.createCipheriv('aes-256-gcm', sk, iv0);
const st = Buffer.concat([c0.update(JSON.stringify({ x: list })), c0.final()]);
const e = Buffer.concat([iv0, c0.getAuthTag(), st]).toString('base64');
/* para tu iPhone: minutos desde b, siempre del mismo tamaño */
const mins = list.map(t => Math.floor(t / 60)), b = mins.length ? Math.min(...mins) : Math.floor(now / 60);
let body = JSON.stringify({ b, x: mins.map(m => m - b), t: now });
body += ' '.repeat(Math.max(1536, Math.ceil((body.length + 1) / 256) * 256) - body.length);
const k = crypto.randomBytes(64), iv = crypto.randomBytes(16);
const c = crypto.createCipheriv('aes-256-cbc', k.subarray(0, 32), iv), ct = Buffer.concat([c.update(body), c.final()]);
const mac = crypto.createHmac('sha256', k.subarray(32)).update(Buffer.concat([iv, ct])).digest();
const pub = crypto.createPublicKey({ key: { kty: 'RSA', n: E.app.n, e: E.app.e }, format: 'jwk' });
const ek = crypto.publicEncrypt({ key: pub, padding: crypto.constants.RSA_PKCS1_OAEP_PADDING, oaepHash: 'sha256' }, k);
fs.mkdirSync('datos', { recursive: true });
fs.writeFileSync(F, JSON.stringify({ v: 3, k: ek.toString('base64'), i: iv.toString('base64'), d: ct.toString('base64'), m: mac.toString('base64'), e }));
