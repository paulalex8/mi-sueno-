// Motor de Mi salud: corre DENTRO de la app del iPhone, también con la pantalla bloqueada.
// La app lo baja sola de aquí (cada 10 min y al abrirla) y lo vuelve a arrancar si cambió.
// Así los cambios de lo que mide y manda la app llegan sin reinstalar ni conectar el cable.
//
// Lo que la app le da (objeto N):
//   N.log(texto)                       anota en la bitácora del motor
//   N.estado()                         {app, build, envioNativo, errores, bitacora}
//   N.enviar(json, fn)                 manda a tu PC por el canal en vivo cifrado: {"clave": [ms, "valor"]}
//   N.http(metodo, url, cuerpo, fn)    pide algo a internet (https): fn(status, texto)
//   N.pasos(desdeMs, hastaMs, fn)      pasos entre dos momentos: fn({n, d, su, ba})
//   N.actividad(desdeMs, hastaMs, fn)  qué hacías: fn([{t, tipo, conf}])
//   N.ajustar(json)                    cambia ajustes de control.json al momento (null quita el cambio)
//   N.notificar(titulo, texto)         aviso en el iPhone
//   N.aPagina(json)                    le pasa algo a la página de la app
//   N.registro("S|...")                anota en el registro de sueño
//   N.guardar(k, v) / N.leer(k)        guarda texto en el iPhone
// Lo que la app le avisa (si las defines): onArranque, onDetener, onLatido (cada s),
//   onUbicacion({lat, lon, acc, v, rumbo, alt, t}), onPasos({n, d, su, t}), onEvento(tipo, texto), onPagina(x)

var VER = 'm3';

function reporta() {
  var e = N.estado() || {};
  e.motor = VER;
  e.t = Date.now();
  var o = {};
  o['salud-iphone-app'] = [e.t, JSON.stringify(e)];
  N.enviar(JSON.stringify(o), function (ok) { if (!ok) { N.log('no se pudo mandar el estado; reintento en 20 s'); setTimeout(reporta, 20000); } });
}

/* Informe semanal de pasos: el lunes desde las 12 am te llega una notificación, una vez por semana.
   Al tocarla se abre Mi salud y el informe sale solo. */
var MES = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
function dk(x) { return x.getFullYear() + '-' + (x.getMonth() + 1) + '-' + x.getDate(); }
var informeT = 0;
function revisaInforme() {
  var ahora = new Date();
  if (ahora.getDay() !== 1) return;   /* solo los lunes */
  var lun = new Date(ahora.getFullYear(), ahora.getMonth(), ahora.getDate()), clave = dk(lun);
  if (N.leer('informe-avisado') === clave) return;
  N.guardar('informe-avisado', clave);
  var a = new Date(lun.getFullYear(), lun.getMonth(), lun.getDate() - 7), z = new Date(lun.getFullYear(), lun.getMonth(), lun.getDate() - 1);
  var rango = a.getMonth() === z.getMonth() ? a.getDate() + ' al ' + z.getDate() + ' de ' + MES[z.getMonth()] : a.getDate() + ' de ' + MES[a.getMonth()] + ' al ' + z.getDate() + ' de ' + MES[z.getMonth()];
  N.notificar('Tu informe semanal está listo 👟', 'Abre Mi salud para ver cómo te fue caminando del ' + rango + '.');
  N.log('aviso del informe semanal ' + clave);
}
/* ===== Alertas (m3): levantarte cada hora, bloqueador con UV alto y no correr con aire malo =====
   La página le pasa al motor qué alertas quieres, dónde está tu casa y cuánto llevas sentado en la PC o el Xbox. */
var AL = null; try { AL = JSON.parse(N.leer('alertas') || 'null'); } catch (e) {}
function onPagina(x) { if (x && x.al) { AL = x.al; AL.rt = Date.now(); N.guardar('alertas', JSON.stringify(AL)); } }
var geo = null, ultP = [], CL = { uv: null, aq: null, t: 0 };
function onUbicacion(p) { if (p && isFinite(p.lat)) { geo = p; geo.at = Date.now(); } }
function onPasos(p) { var t = Date.now(); ultP.push([t, +p.n || 0]); while (ultP.length && ultP[0][0] < t - 5 * 60000) ultP.shift(); }
function on(k) { return !AL || !AL.on || AL.on[k] !== 0; }
function distM(a, b) { var la = a.lat * Math.PI / 180; return Math.sqrt(Math.pow(a.lat - b.lat, 2) + Math.pow((a.lon - b.lon) * Math.cos(la), 2)) * 111320; }
function enCasa() { var c = AL && AL.casa; if (!c || !geo || Date.now() - geo.at > 20 * 60000) return null; return distM(c, geo) < Math.max(120, (geo.acc || 20) * 1.5); }
function avisa(tit, txt) { N.notificar(tit, txt); N.log('alerta: ' + tit); }
function climaMotor() {
  var p = geo || (AL && AL.pos); if (!p) return;
  var q = 'latitude=' + (+p.lat).toFixed(3) + '&longitude=' + (+p.lon).toFixed(3) + '&timezone=auto';
  N.http('GET', 'https://api.open-meteo.com/v1/forecast?' + q + '&current=uv_index', '', function (s, t) { s = +s; if (s >= 200 && s < 300) { try { CL.uv = JSON.parse(t).current.uv_index; } catch (e) {} } });
  N.http('GET', 'https://air-quality-api.open-meteo.com/v1/air-quality?' + q + '&current=us_aqi', '', function (s, t) { s = +s; if (s >= 200 && s < 300) { try { CL.aq = JSON.parse(t).current.us_aqi; } catch (e) {} } });
  CL.t = Date.now();
}
function corriendo() { if (ultP.length < 2) return false; var a = ultP[0], b = ultP[ultP.length - 1], m = (b[0] - a[0]) / 60000; return m >= 1.5 && (b[1] - a[1]) / m >= 140; }
function revisaSentado(h) {
  if (!on('sent') || h < 8 || h >= 23) return;
  if (Date.now() - (+(N.leer('al-sent') || 0)) < 55 * 60000) return;
  var marca = function () { N.guardar('al-sent', String(Date.now())); avisa('🪑 Llevas 1 hora sentado', 'Párate y camina 3 a 5 minutos; luego sigues.'); };
  /* con lo que manda la página (PC o Xbox en casa) */
  if (AL && AL.rt && Date.now() - AL.rt < 5 * 60000 && AL.racha != null) { if (AL.racha >= 60) marca(); return; }
  /* si la página está dormida: en casa, ya despierto (300 pasos hoy) y menos de 120 pasos en la última hora */
  if (enCasa() !== true) return;
  var ahora = Date.now(), d = new Date(); d.setHours(0, 0, 0, 0);
  N.pasos(d.getTime(), ahora, function (r) { if (!r || r.n < 300) return; N.pasos(ahora - 3600000, ahora, function (q) { if (q && q.n < 120) { N.guardar('al-sent', String(Date.now())); avisa('🪑 Llevas una hora sin moverte', 'Párate y camina 3 a 5 minutos.'); } }); });
}
function revisaUV(h) {
  if (!on('uv') || CL.uv == null || h < 8 || h > 18 || CL.uv < 6) return;
  var k = dk(new Date()), u = Math.round(CL.uv);
  if (N.leer('al-uv') !== k) { N.guardar('al-uv', k); N.guardar('al-uv-t', String(Date.now())); avisa('☀️ UV alto: ' + u, 'Ponte bloqueador antes de salir (y gorra o sombra) para no broncearte.'); return; }
  if (enCasa() === false && Date.now() - (+(N.leer('al-uv-t') || 0)) > 2 * 3600000) { N.guardar('al-uv-t', String(Date.now())); avisa('🧴 Vuelve a ponerte bloqueador', 'Sigues fuera con UV ' + u + '; el bloqueador dura unas 2 horas.'); }
}
function revisaAire(h) {
  if (!on('aire') || CL.aq == null || h < 6 || h >= 22 || CL.aq <= 100) return;
  var k = dk(new Date()), a = Math.round(CL.aq);
  if (N.leer('al-aire') !== k) { N.guardar('al-aire', k); avisa('🌫️ Aire malo hoy (AQI ' + a + ')', 'Hoy no salgas a correr ni hagas ejercicio fuerte afuera.'); }
  if (corriendo() && Date.now() - (+(N.leer('al-corre') || 0)) > 3600000) { N.guardar('al-corre', String(Date.now())); avisa('🏃 Estás corriendo con el aire malo', 'El AQI está en ' + a + ': mejor baja a caminar o sigue adentro.'); }
}
function revisaAlertas() {
  if (Date.now() - CL.t > 20 * 60000) climaMotor();
  var h = new Date().getHours();
  try { revisaSentado(h); } catch (e) { N.log('sentado: ' + e); }
  try { revisaUV(h); } catch (e) { N.log('uv: ' + e); }
  try { revisaAire(h); } catch (e) { N.log('aire: ' + e); }
}
function onLatido() {
  var t = Date.now(); if (t - informeT < 60000) return; informeT = t;
  try { revisaInforme(); } catch (e) { N.log('informe: ' + e); }
  try { revisaAlertas(); } catch (e) { N.log('alertas: ' + e); }
}

function onArranque() {
  N.log('motor ' + VER + ' listo');
  setTimeout(reporta, 3000);
  setInterval(reporta, 5 * 60 * 1000);
  setTimeout(function () { try { revisaInforme(); } catch (e) {} }, 5000);
}
