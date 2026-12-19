/* Pasar los registros de esta app web (Safari o pantalla de inicio) a la app nativa Mi salud.
   Sale solo una vez por app; un toque copia todo y abre Mi salud, que lo junta con lo que ya tiene. */
(function () {
  var RX = /^(mi-sueno|sol-|salud-)/, FLAG = 'mi-salud-pasado';
  try {
    /* solo en el iPhone o iPad (en la PC no hay app a donde pasarlos) */
    var ios = /iPhone|iPad|iPod/.test(navigator.userAgent) || (/Macintosh/.test(navigator.userAgent) && navigator.maxTouchPoints > 1);
    if (!ios || /MiSaludApp/.test(navigator.userAgent) || window.top !== window) return;
    if (localStorage.getItem(FLAG)) return;
    var n = 0;
    for (var i = 0; i < localStorage.length; i++) if (RX.test(localStorage.key(i))) n++;
    if (!n) return;
  } catch (e) { return; }

  function datos() {
    var d = {};
    for (var i = 0; i < localStorage.length; i++) {
      var k = localStorage.key(i);
      if (RX.test(k) && k !== 'salud-tab' && k !== 'sol-data5') d[k] = localStorage.getItem(k);
    }
    return 'MISALUD1:' + JSON.stringify(d);
  }
  function copiar(t) {
    if (navigator.clipboard && navigator.clipboard.writeText) return navigator.clipboard.writeText(t).catch(function () { return viejo(t); });
    return viejo(t);
  }
  function viejo(t) {
    return new Promise(function (ok, no) {
      var a = document.createElement('textarea');
      a.value = t; a.setAttribute('readonly', ''); a.style.cssText = 'position:fixed;top:-1000px;opacity:0';
      document.body.appendChild(a); a.select(); a.setSelectionRange(0, t.length);
      var r = false; try { r = document.execCommand('copy'); } catch (e) {}
      a.remove(); r ? ok() : no();
    });
  }
  function poner() {
    if (document.getElementById('pasarApp')) return;
    var b = document.createElement('div');
    b.id = 'pasarApp';
    b.style.cssText = 'position:fixed;left:10px;right:10px;top:calc(env(safe-area-inset-top,0px) + 8px);z-index:2147483000;' +
      'background:linear-gradient(135deg,#ff3d8b,#9b3cff);color:#fff;border-radius:18px;padding:12px 12px 12px 14px;' +
      'font:600 15px/1.3 -apple-system,system-ui,sans-serif;box-shadow:0 10px 34px rgba(0,0,0,.5);display:flex;gap:10px;align-items:center';
    b.innerHTML = '<div style="flex:1">❤️ Ya tienes la app <b>Mi salud</b><br><span id="pasarTx" style="font-weight:400;font-size:13px;opacity:.92">Pasa aquí tus registros con un toque.</span></div>' +
      '<button id="pasarBtn" style="border:0;border-radius:12px;background:#fff;color:#9b3cff;font:700 15px -apple-system,system-ui,sans-serif;padding:10px 14px">Pasar</button>' +
      '<button id="pasarX" aria-label="Cerrar" style="border:0;background:transparent;color:#fff;font-size:20px;padding:4px 6px;opacity:.8">✕</button>';
    document.body.appendChild(b);
    document.getElementById('pasarX').onclick = function () { b.remove(); };
    document.getElementById('pasarBtn').onclick = function () {
      var tx = document.getElementById('pasarTx');
      copiar(datos()).then(function () {
        try { localStorage.setItem(FLAG, String(Date.now())); } catch (e) {}
        tx.textContent = 'Listo. Si no se abrió Mi salud, toca Pasar otra vez.';
        document.getElementById('pasarBtn').textContent = 'Otra vez';
        location.href = 'misalud://importar';
      }, function () { tx.textContent = 'No se pudo copiar. Toca Pasar otra vez.'; });
    };
  }
  if (document.body) poner(); else document.addEventListener('DOMContentLoaded', poner);
})();
