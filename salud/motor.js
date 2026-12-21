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

var VER = 'm2';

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
function onLatido() {
  var t = Date.now(); if (t - informeT < 60000) return; informeT = t;
  try { revisaInforme(); } catch (e) { N.log('informe: ' + e); }
}

function onArranque() {
  N.log('motor ' + VER + ' listo');
  setTimeout(reporta, 3000);
  setInterval(reporta, 5 * 60 * 1000);
  setTimeout(function () { try { revisaInforme(); } catch (e) {} }, 5000);
}
