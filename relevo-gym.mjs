/* Corre en GitHub cada 15 min: toma del buzón (ntfy) el último resumen CIFRADO de Mi gym y lo guarda en la rama "datos-gym".
   Así Claude lo puede revisar aunque pasen más de 12 h. Aquí no se puede leer: solo Claude tiene la llave. */
import fs from 'node:fs';
const T = 'migym-k7q2xv9d4m8tz3wpa6', F = 'datos-gym/gym.json', UA = { 'User-Agent': 'mi-gym-relevo' };
const ok = j => j && j.v === 1 && j.app === 'mi-gym' && ['k', 'i', 'd'].every(f => typeof j[f] === 'string');
const src = process.env.BUZON_ARCHIVO ? fs.readFileSync(process.env.BUZON_ARCHIVO, 'utf8')
  : await (await fetch(`https://ntfy.sh/${T}/json?poll=1&since=12h`, { headers: UA })).text();
const msgs = src.split('\n').filter(Boolean).map(l => { try { return JSON.parse(l); } catch (e) { return null; } })
  .filter(m => m && m.event === 'message').sort((a, b) => b.time - a.time);
let best = null;
for (const m of msgs) {
  let txt = m.message;
  if (m.attachment && m.attachment.url && !process.env.BUZON_ARCHIVO) { try { const r = await fetch(m.attachment.url, { headers: UA }); if (r.ok) txt = await r.text(); } catch (e) { continue; } }
  let j; try { j = JSON.parse(txt); } catch (e) { continue; }
  if (ok(j) && (!best || (j.m || m.time * 1000) > (best.m || best.at * 1000))) best = { at: m.time, ...j };   /* iPhone y PC mandan: gana el más nuevo */
}
let old = null; try { old = JSON.parse(fs.readFileSync(F, 'utf8')); } catch (e) {}
if (!best || (old && (old.m || old.at * 1000) >= (best.m || best.at * 1000))) { console.log('sin cambios'); process.exit(0); }
fs.mkdirSync('datos-gym', { recursive: true });
fs.writeFileSync(F, JSON.stringify(best));
fs.appendFileSync(process.env.GITHUB_OUTPUT || '/dev/null', 'cambio=1\n');
console.log('guardado', best.at);
