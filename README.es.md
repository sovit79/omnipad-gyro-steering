![Parche de dirección giroscópica para OmniPad](docs/images/banner.png)

[한국어](README.md) | [English](README.en.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | **Español**

# Parche de dirección giroscópica para OmniPad — convierte un móvil en un volante de inclinación para Forza

![MIT](https://img.shields.io/badge/license-MIT-22d3ee) ![platform](https://img.shields.io/badge/platform-Windows%20%2B%20Android-0ea5e9) ![base](https://img.shields.io/badge/base-OmniPad%20v1.4.1-f59e0b)

En lugar de un volante de carreras caro, convierte un móvil Android sin uso en un **volante de inclinación por giroscopio** y un **mando Xbox 360 virtual**. El parche se aplica a la interfaz web de [OmniPad](https://github.com/WizardOfXerox/OmniPad) (MIT) v1.4.1; en Windows aparece un mando Xbox 360 de `ViGEmBus`. Cualquier juego que acepte mandos XInput (Forza Horizon, Euro Truck Simulator 2, …) lo reconoce directamente.

Solo se documentan procedimientos medidos en un PC (Windows 11) y un móvil (Galaxy Z Fold7, SM-F966N). Sin cuentas ni suscripciones.

## Por qué hace falta el parche

OmniPad es gratuito (MIT), pero la dirección giroscópica original falla así:

| Síntoma | Causa | Qué hace el parche |
|---|---|---|
| Funciona de pie, **muerto de lado o tumbado** | El código original solo usa `gamma` (marco vertical). En horizontal el eje de dirección es `beta` | Convierte la gravedad a **coordenadas de pantalla** (`screen.orientation.angle` 0/90/180/270) y dirige con la inclinación del eje derecho de la pantalla (`asin(g_sx)`) |
| **No sabes si funciona** | Sin indicador; en una URL de LAN las API de sensores no existen | Insignia HUD inferior (`STEER +9.2° LX 6513 · tap=recenter`) + redirección automática de la página LAN a localhost por el túnel adb |
| Los ajustes se pierden al reabrir la app | Modo y Capacitive Aim solo en memoria | Se guardan en `localStorage` y se restauran |
| La inclinación solo actúa con el freno (LT) pisado | `Capacitive Aim` activado por defecto también bloquea la dirección | Se guarda Capacitive Aim desmarcado |
| El JS parcheado no llega al móvil | El WebView de Android cachea el script viejo | Cache-buster `?v=2` en la URL del script |

## Requisitos

- PC Windows 10/11 (verificado: Windows 11)
- Móvil Android (verificado: Galaxy Z Fold7 SM-F966N, Android 17) + cable USB
- [OmniPad v1.4.1](https://github.com/WizardOfXerox/OmniPad/releases/tag/v1.4.1): `OmniPad-Portable.zip` (262 MB) / `OmniPad.apk` (4.7 MB)
  - SHA-256 `0738b77d6398b69e1919b475f1a1d0e5aef81db06a7fd97ef77a257ce446ab53` / `ed38f8447c0122f372fda3fb687228e5d2b66dedcb385f7fbc1ac3a10a33fc7e` (coinciden con los digest de GitHub)
- [ViGEmBus 1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0) (controlador de mando Xbox 360 virtual)
- Depuración USB (o inalámbrica) activada — `adb devices` debe listar el móvil

## Instalación (5 minutos)

1. Instala **ViGEmBus** y reinicia (o comprueba que el servicio `ViGEmBus` esté Running).
2. Descomprime **OmniPad** — p. ej. en `C:\Users\<you>\src\omnipad` con `app\OmniPadServer.exe` dentro.
3. Aplica el parche (PowerShell):
   ```powershell
   .\install.ps1 -OmniPadDir "C:\Users\<you>\src\omnipad\app"
   ```
   - `patches\gyroEngine.js` → `app\wwwroot\js\gyroEngine.js` (original copiado a `gyroEngine.js.orig`)
   - `patches\gyro-secure.js` → `app\wwwroot\js\gyro-secure.js`
   - añade `<script src="js/gyro-secure.js?v=2">` a `index.html` y el cache-buster `gyroEngine.js?v=2`
4. Ejecuta `app\OmniPadServer.exe` (puedes añadirlo al inicio).
5. Móvil: `adb install -r OmniPad.apk` → abre la app → elige el PC (nombre del equipo). Por USB la insignia dice `Wired USB Connected · 3 ms`.
6. Móvil **Settings → Gyro & Motion**
   - `Gyro Motion Mode` = **Racing Wheel (Tilt Left Stick)**
   - desmarca `Capacitive Aim (Only active when touching aim pad)` — ambos valores ahora persisten
7. **Preset:** arriba → `Action & Simulators` → **Racing Wheel & Pedals**
8. Sujeta el móvil en una postura cómoda y **toca una vez la insignia HUD inferior** (esa postura pasa a ser el centro). Inclina a izquierda/derecha: `STEER ±deg` y `LX` se mueven.

> Si la conexión es `Bluetooth` o la página se abrió por IP de LAN, el giroscopio no funciona. El servidor crea `adb reverse tcp:27502 tcp:27502` cuando el móvil aparece en `adb devices` y el parche mueve la página LAN a `http://127.0.0.1:27502/` (las API de sensores solo existen en contexto seguro = localhost/HTTPS).

## Ajuste en Forza Horizon

1. Inicia OmniPadServer, conecta el móvil por USB y completa los pasos 5–8. En `joy.cpl` debe aparecer **Xbox 360 Controller** y su eje X debe moverse al inclinar.
2. Forza Horizon: Ajustes → Controles → cambia el dispositivo de entrada a **Xbox 360 Controller** (pulsa cualquier botón).
3. Dirección = stick izquierdo X (inclinación); acelerador/freno = pedales **GAS/BRAKE** en pantalla; marchas = **GEAR −/+** (LB/RB); **HANDBRAKE** = botón A. LB, RB, A y Start corresponden a esas funciones.
4. Si la dirección es demasiado sensible, ajusta el deadzone/linealidad en el juego y vuelve a tocar el HUD en tu postura normal. Bloqueo completo a ±35°.
5. Girar el móvil tumbado sobre la mesa no funciona: la gravedad no cambia. Úsalo con la pantalla erguida o inclinada.

## Cómo funciona

| Paso | Valores reales |
|---|---|
| Giroscopio del móvil | `beta`/`gamma` de `deviceorientation` → gravedad `(sinγcosβ, −sinβ, −cosγcosβ)` |
| Marco de pantalla | elige `sx` según `screen.orientation.angle`: 0→gx, 90→−gy, 180→−gx, 270→gy |
| Ángulo de dirección | `steerDeg = asin(sx)`: inclinación del eje derecho de la pantalla; lado derecho abajo = positivo |
| Centro | primera muestra o `calibrateZero()` (toque en HUD) |
| Stick | `LX = clamp((steerDeg − centro)/35°, −1..1) × 32767` |
| Transporte | WebView → `ws://127.0.0.1:27502` (adb reverse/USB) → OmniPadServer → ViGEmBus Xbox 360 pad |

## Verificación — el éxito se juzga solo por artefactos (2026-12-20)

| Prueba | Evidencia | Observado |
|---|---|---|
| Integridad del release | sha256sum local vs digest de GitHub | zip `0738b77d…6ab53`, apk `ed38f844…fc7e` coinciden |
| Sin giro en página LAN | DevTools evaluate | en `http://192.168.x.x:27502`: `DeviceOrientationEvent === undefined`, 0 eventos |
| Sensores en localhost | DevTools evaluate | `isSecureContext:true`, 71 eventos `deviceorientation` en 2 s |
| Dirección en marco de pantalla | eventos orientation sintéticos | angle 270, `beta −54` → steerDeg 54°, 0° rel → LX 0; `beta −84` → rel +30° → LX 27679 |
| Inclinación real → PC | `XInputGetState(0)` (xinput1_4.dll) | con gamma −68°: `sThumbLX −32767`, `bLeftTrigger 0` |
| HUD en vivo | pantalla del móvil | `STEER +9.2°  LX 6513 · tap=recenter` |
| Calidad del enlace | insignia de la app | USB `Wired USB Connected 3 ms` (Wi-Fi: 20 ms medidos) |
| Forza Horizon en juego | — | **no verificado** (medido hasta los valores XInput) |

## Trampas (medidas)

1. **Caché del WebView** — editar `wwwroot/js/*.js` no llega al móvil hasta cambiar la URL. Añade `?v=N` o `adb shell pm clear com.omnipad.client`; inspecciona el código vivo con DevTools `omnipadApp.gyro.handleOrientation.toString()`.
2. **Las API de sensores exigen contexto seguro** — Chromium no expone `DeviceOrientationEvent`/`DeviceMotionEvent` en `http://192.168.x.x`; solo `127.0.0.1`/`localhost` (o HTTPS). Hace falta `adb reverse tcp:27502 tcp:27502`.
3. **Capacitive Aim bloquea la dirección** — activado, el giroscopio solo corre con `LT ≥ 100`. Desmárcalo.
4. **App recién abierta sin tocar = 0 eventos** — los eventos empiezan cuando el WebView obtiene foco (observado: focus false, 0 eventos en 1.5 s; tras un toque, normales).
5. **Si el adb inalámbrico se duerme, el túnel desaparece** — vuelve la página LAN y el giro se apaga. El cable USB es lo más fiable y rápido (3 ms).
6. **Girar el móvil plano no dirige** — la gravedad es perpendicular a la pantalla.
7. `pm clear` también borra `localStorage` (modo giro / Capacitive Aim).
8. El deslizador de sensibilidad (`setting-gyro-sens-x`) es solo UI en v1.4.1; ajusta la constante 35° o `sensX` en el código.

## Archivos

```
patches/gyroEngine.js     wwwroot/js/gyroEngine.js modificado de OmniPad v1.4.1
patches/gyro-secure.js    nuevo: salto a localhost + persistencia + insignia HUD
install.ps1               aplica los parches en wwwroot (respaldo .orig)
scripts/verify.ps1        comprueba parche, servidor y ViGEmBus
docs/images/              banner, captura del móvil, miniatura
AI-INSTALL.md             contrato de instalación para agentes de IA
LICENSE                   MIT
```

## Créditos y licencia

- [OmniPad](https://github.com/WizardOfXerox/OmniPad) © WizardOfXerox — MIT. `patches/gyroEngine.js` es un derivado modificado de v1.4.1 bajo la misma licencia MIT; parche comunitario no oficial, sin afiliación con el autor.
- [ViGEmBus](https://github.com/nefarius/ViGEmBus) © Nefarius Software Solutions e.U. — licencia propia (BSD-3-Clause); aquí no se incluyen binarios.
- Forza Horizon es marca de Microsoft / Turn 10 / Playground Games; esta herramienta es genérica para mandos XInput y no está afiliada.
- Código, documentación e imágenes de este repositorio: MIT.

## ☕ Apoyo (Solana)

- SOL · USDC · USDT todo a una única dirección (solo tokens SPL; enviado en otra red no se puede recuperar):
  `7ezFFRe8fvEPPFySXcgUZoh9sHWN7De7gDCEVceVgDGm`
- Cualquier sitio que pida otra dirección es un impostor.
- El mayor apoyo es comprar en la tienda; luego las monedas.

## Relacionado

- Artículo del blog: (enlace se añadirá al publicar)
- [Más repositorios de sovit79](https://github.com/sovit79?tab=repositories)
