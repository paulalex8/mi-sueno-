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

var VER = 'm1';

function reporta() {
  var e = N.estado() || {};
  e.motor = VER;
  e.t = Date.now();
  var o = {};
  o['salud-iphone-app'] = [e.t, JSON.stringify(e)];
  N.enviar(JSON.stringify(o), function (ok) { if (!ok) { N.log('no se pudo mandar el estado; reintento en 20 s'); setTimeout(reporta, 20000); } });
}

function onArranque() {
  N.log('motor ' + VER + ' listo');
  setTimeout(reporta, 3000);
  setInterval(reporta, 5 * 60 * 1000);
}
