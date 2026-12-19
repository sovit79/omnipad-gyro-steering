/* OmniPad local helper (Hermes): secure-origin bounce + gyro setting persistence.
 *
 * Chromium only exposes DeviceOrientationEvent/DeviceMotionEvent in a secure
 * context. The Android app opens this page as http://<LAN-IP>:27502, where the
 * sensor APIs are undefined and gyro silently does nothing. When the phone can
 * reach the PC over the adb loopback tunnel (127.0.0.1:27502 is a secure
 * context), hop there automatically so the sensors work.
 */
(function () {
  var GYRO_KEY = 'omnipad_gyro';
  var LOOP = 'http://127.0.0.1:27502';

  function isLoop(host) {
    return host === '127.0.0.1' || host === 'localhost' || host === '[::1]';
  }

  if (!window.isSecureContext && !isLoop(location.hostname) && typeof fetch === 'function') {
    var ctl = window.AbortController ? new AbortController() : null;
    if (ctl) setTimeout(function () { ctl.abort(); }, 1200);
    fetch(LOOP + '/api/status', {
      mode: 'no-cors',
      cache: 'no-store',
      signal: ctl ? ctl.signal : undefined,
    }).then(function () {
      location.replace(LOOP + location.pathname + location.search + location.hash);
    }).catch(function () { /* no tunnel: stay on LAN origin (controller still works, gyro not) */ });
  }

  function load() {
    try { return JSON.parse(localStorage.getItem(GYRO_KEY) || '{}'); } catch (e) { return {}; }
  }

  window.addEventListener('DOMContentLoaded', function () {
    var app = window.omnipadApp;
    if (!app || !app.gyro) return;
    var g = app.gyro;
    var s = load();
    var sel = document.getElementById('setting-gyro-mode');
    var cb = document.getElementById('setting-gyro-touch-only');

    if (s.mode && ['off', 'aim', 'steer', 'mouse'].indexOf(s.mode) >= 0) {
      g.mode = s.mode;
      if (sel) sel.value = s.mode;
    }
    if (typeof s.touchOnly === 'boolean') {
      g.touchOnly = s.touchOnly;
      if (cb) cb.checked = s.touchOnly;
    }

    document.addEventListener('change', function (e) {
      var id = e.target && e.target.id;
      if (id === 'setting-gyro-mode') g.mode = e.target.value;
      else if (id === 'setting-gyro-touch-only') g.touchOnly = e.target.checked;
      else return;
      try {
        localStorage.setItem(GYRO_KEY, JSON.stringify({ mode: g.mode, touchOnly: g.touchOnly }));
      } catch (err) { /* ignore */ }
    }, true);

    if (g.mode && g.mode !== 'off') g.init();

    // Visible gyro badge: shows at a glance whether tilt registers (and live
    // steering degrees + the stick value Windows receives). Tap = recenter.
    try {
      var hud = document.createElement('div');
      hud.id = 'gyro-hud';
      hud.style.cssText = 'position:fixed;left:50%;bottom:2px;transform:translateX(-50%);z-index:99999;' +
        'background:rgba(0,0,0,.72);color:#9ff;border:1px solid rgba(0,200,255,.45);border-radius:8px;' +
        'padding:3px 12px;font:700 15px/1.35 Consolas,monospace;white-space:nowrap;user-select:none;';
      hud.textContent = 'GYRO';
      document.body.appendChild(hud);
      hud.addEventListener('click', function (e) {
        e.stopPropagation(); e.preventDefault();
        g.calibrateZero();
        hud.style.borderColor = 'rgba(0,255,150,.9)';
        setTimeout(function () { hud.style.borderColor = 'rgba(0,200,255,.45)'; }, 400);
      });
      var lastHud = '';
      (function tick() {
        var s = app.touch && app.touch.state ? app.touch.state : { thumbLX: 0, leftTrigger: 0 };
        var txt;
        if (!window.isSecureContext) {
          txt = 'GYRO: no sensor on LAN page';
        } else if (g.mode === 'off') {
          txt = 'GYRO OFF  (Settings \u2192 Gyro & Motion)';
        } else if (!g.isEnabled) {
          txt = 'GYRO ' + g.mode + ' (starting\u2026)';
        } else if (g.mode === 'steer') {
          var rel = typeof g.lastRelDeg === 'number' ? g.lastRelDeg : null;
          var blocked = g.touchOnly && s.leftTrigger < 100;
          txt = 'STEER ' + (rel === null ? '\u2026' : (rel > 0 ? '+' : '') + rel.toFixed(1) + '\u00b0') +
                '  LX ' + (s.thumbLX | 0) + (blocked ? '  \u26d4 Capacitive Aim ON' : '  \u00b7 tap=recenter');
        } else {
          txt = 'GYRO ' + g.mode + ' ON';
        }
        if (txt !== lastHud) { hud.textContent = txt; lastHud = txt; }
        requestAnimationFrame(tick);
      })();
    } catch (err) { /* HUD is optional */ }
  });
})();
