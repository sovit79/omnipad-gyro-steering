![OmniPad gyro steering patch banner](docs/images/banner.png)

[한국어](README.md) | **English** | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | [Español](README.es.md)

# OmniPad Gyro Steering Patch — turn a phone into a Forza tilt wheel

![MIT](https://img.shields.io/badge/license-MIT-22d3ee) ![platform](https://img.shields.io/badge/platform-Windows%20%2B%20Android-0ea5e9) ![base](https://img.shields.io/badge/base-OmniPad%20v1.4.1-f59e0b)

Instead of an expensive racing wheel, turn a spare Android phone into a **gyro tilt steering wheel** and a **virtual Xbox 360 pad**. This patch applies to the web controller UI of [OmniPad](https://github.com/WizardOfXerox/OmniPad) (MIT) v1.4.1; on Windows a `ViGEmBus` Xbox 360 pad appears. Any game that accepts XInput pads (Forza Horizon, Euro Truck Simulator 2, …) sees it directly.

Only procedures measured on one PC (Windows 11) and one phone (Galaxy Z Fold7, SM-F966N) are documented. No accounts, no subscriptions.

## Why the patch is needed

OmniPad itself is free (MIT), but stock gyro steering breaks in these ways:

| Symptom | Cause | What the patch does |
|---|---|---|
| Works when the phone is upright, **dead when held sideways / flat** | Stock code steers from `gamma` only (portrait frame). In landscape the steering axis is `beta` | Converts gravity into **screen coordinates** (`screen.orientation.angle` 0/90/180/270) and steers by the tilt of the screen's right axis (`asin(g_sx)`) |
| **Can't tell whether gyro is working** | No readout; on a LAN URL the sensor APIs don't even exist | Bottom HUD badge (`STEER +9.2° LX 6513 · tap=recenter`) + auto redirect from the LAN page to localhost via the adb tunnel |
| Gyro settings reset every app restart | Mode / Capacitive Aim kept in memory | Persist in `localStorage` and restore |
| Tilt only works while brake (LT) is held | Default `Capacitive Aim` option also gates steering | Stores Capacitive Aim unchecked |
| Patched JS doesn't take effect on the phone | Android WebView caches the old script | Cache-buster `?v=2` on script URLs |

## Requirements

- Windows 10/11 PC (verified: Windows 11)
- Android phone (verified: Galaxy Z Fold7 SM-F966N, Android 17) + USB cable
- [OmniPad v1.4.1](https://github.com/WizardOfXerox/OmniPad/releases/tag/v1.4.1): `OmniPad-Portable.zip` (262 MB) / `OmniPad.apk` (4.7 MB)
  - SHA-256 `0738b77d6398b69e1919b475f1a1d0e5aef81db06a7fd97ef77a257ce446ab53` / `ed38f8447c0122f372fda3fb687228e5d2b66dedcb385f7fbc1ac3a10a33fc7e` (match the GitHub release digests)
- [ViGEmBus 1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0) (virtual Xbox 360 pad driver)
- Android USB debugging (or wireless debugging) on — `adb devices` must list the phone

## Install (5 minutes)

1. Install **ViGEmBus**, reboot (or confirm the `ViGEmBus` service is Running).
2. Extract **OmniPad** — e.g. to `C:\Users\<you>\src\omnipad` so that `app\OmniPadServer.exe` exists.
3. Apply the patch (PowerShell):
   ```powershell
   .\install.ps1 -OmniPadDir "C:\Users\<you>\src\omnipad\app"
   ```
   - `patches\gyroEngine.js` → `app\wwwroot\js\gyroEngine.js` (original backed up as `gyroEngine.js.orig`)
   - `patches\gyro-secure.js` → `app\wwwroot\js\gyro-secure.js`
   - adds `<script src="js/gyro-secure.js?v=2">` to `index.html` and a `gyroEngine.js?v=2` cache-buster
4. Run `app\OmniPadServer.exe` (add it to Startup if you like).
5. Phone: `adb install -r OmniPad.apk` → open the app → pick the PC (your computer name). Over USB the badge reads `Wired USB Connected · 3 ms`.
6. Phone **Settings → Gyro & Motion**
   - `Gyro Motion Mode` = **Racing Wheel (Tilt Left Stick)**
   - uncheck `Capacitive Aim (Only active when touching aim pad)` — both values now persist
7. Top **Preset:** → `Action & Simulators` → **Racing Wheel & Pedals**
8. Hold the phone comfortably and **tap the bottom HUD badge once** (that pose becomes neutral). Tilt left/right: `STEER ±deg` and `LX` move.

> If the connection is `Bluetooth` or opened via a LAN IP, gyro is dead. The server creates `adb reverse tcp:27502 tcp:27502` whenever the phone shows in `adb devices`, and the patch automatically moves a LAN page to `http://127.0.0.1:27502/` (browser sensor APIs exist only in a secure context = localhost/HTTPS).

## Forza Horizon setup

1. Start OmniPadServer, connect the phone over USB, finish steps 5–8. `joy.cpl` (Game Controllers) must list **Xbox 360 Controller** and its X axis must move when you tilt.
2. In Forza Horizon: Settings → Controller → switch the input device to **Xbox 360 Controller** (press any button to wake it).
3. Steering = left stick X (gyro tilt); throttle/brake = on-screen **GAS/BRAKE** pedals; gears = **GEAR −/+** (LB/RB); **HANDBRAKE** (A). Shift buttons are `LB`, `RB`, `A`, Start respectively.
4. If steering is too twitchy, tune in-game steering deadzone/linearity and re-tap the HUD while holding the phone in your normal posture. Full lock is ±35°.
5. Lying the phone flat and spinning it on a table cannot work — gravity doesn't change; use a screen-up/standing posture.

## How it works

| Step | Actual values |
|---|---|
| Phone gyro | `beta`/`gamma` from `deviceorientation` → gravity `(sinγcosβ, −sinβ, −cosγcosβ)` |
| Screen frame | pick `sx` by `screen.orientation.angle`: 0→gx, 90→−gy, 180→−gx, 270→gy |
| Steering angle | `steerDeg = asin(sx)`: tilt of the screen's right axis away from horizontal; right side down = positive |
| Neutral | captured on first sample or `calibrateZero()` (HUD tap) |
| Stick | `LX = clamp((steerDeg − neutral)/35°, −1..1) × 32767` |
| Transport | WebView → `ws://127.0.0.1:27502` (adb reverse/USB) → OmniPadServer → ViGEmBus Xbox 360 pad |

## Verification — success is judged by artifacts only (2026-12-20)

| Check | Evidence | Observed |
|---|---|---|
| Release integrity | local sha256sum vs GitHub asset digest | zip `0738b77d…6ab53`, apk `ed38f844…fc7e` match |
| Gyro impossible on LAN page | DevTools evaluate | on `http://192.168.x.x:27502`: `DeviceOrientationEvent === undefined`, 0 events |
| Sensors on localhost page | DevTools evaluate | `isSecureContext:true`, 71 `deviceorientation` events in 2 s |
| Screen-frame steering | synthetic orientation events (same evaluate) | angle 270, `beta −54` → steerDeg 54°, 0° rel → LX 0; `beta −84` → rel +30° → LX 27679 |
| Real tilt → PC | `XInputGetState(0)` (xinput1_4.dll) | at gamma −68°: `sThumbLX −32767`, `bLeftTrigger 0` (brake not pressed) |
| Live HUD | phone screen | `STEER +9.2°  LX 6513 · tap=recenter` |
| Link quality | app badge | USB `Wired USB Connected 3 ms` (Wi-Fi: 20 ms observed) |
| Forza Horizon in-game | — | **not verified** (measured up to XInput values; in-game driving is yours to confirm) |

## Pitfalls (measured)

1. **WebView cache** — editing `wwwroot/js/*.js` is invisible to the phone until the URL changes. Add `?v=N` or `adb shell pm clear com.omnipad.client`; inspect live code with DevTools `omnipadApp.gyro.handleOrientation.toString()`.
2. **Sensor APIs need a secure context** — Chromium does not expose `DeviceOrientationEvent`/`DeviceMotionEvent` on `http://192.168.x.x`. Only `127.0.0.1`/`localhost` (or HTTPS) gets them. Needs `adb reverse tcp:27502 tcp:27502`.
3. **Capacitive Aim blocks steering** — while checked, gyro only runs when `LT ≥ 100`. Uncheck it.
4. **Freshly launched app with no touch = 0 sensor events** — events start once the WebView gains focus (observed: focus false, 0 events in 1.5 s; after a tap, events flow).
5. **Wireless adb sleeps → tunnel disappears** — the page falls back to LAN and gyro stops. USB cable is the most reliable and fastest (3 ms).
6. **Flat phone spin can't steer** — gravity is perpendicular to the screen; no tilt information.
7. `pm clear` also wipes `localStorage` (gyro mode / Capacitive Aim).
8. The horizontal sensitivity slider (`setting-gyro-sens-x`) is UI-only in v1.4.1; adjust the 35° constant or `sensX` in code.

## Files

```
patches/gyroEngine.js     modified wwwroot/js/gyroEngine.js from OmniPad v1.4.1
patches/gyro-secure.js    new file: localhost bounce + gyro persistence + HUD badge
install.ps1               applies patches into wwwroot (backs originals up as .orig)
scripts/verify.ps1        checks patch presence, server and ViGEmBus
docs/images/              banner, phone screenshot, thumbnail
AI-INSTALL.md             install contract for AI agents
LICENSE                   MIT
```

## Credits and license

- [OmniPad](https://github.com/WizardOfXerox/OmniPad) © WizardOfXerox — MIT. `patches/gyroEngine.js` is a modified derivative of v1.4.1 under the same MIT terms; unofficial community patch, not affiliated with the author.
- [ViGEmBus](https://github.com/nefarius/ViGEmBus) © Nefarius Software Solutions e.U. — separate license (BSD-3-Clause); no binaries bundled here.
- Forza Horizon is a trademark of Microsoft / Turn 10 / Playground Games. This is a generic XInput pad tool, unaffiliated with them.
- Patch code, docs and images in this repository: MIT.

## ☕ Support (Solana)

- SOL · USDC · USDT all to one address (SPL tokens only; anything sent on another network cannot be recovered):
  `7ezFFRe8fvEPPFySXcgUZoh9sHWN7De7gDCEVceVgDGm`
- Any site demanding a different address is an impersonator.
- The biggest support is a store purchase; coins come next.

## Related

- Blog write-up: (link will be added after publishing)
- [More repositories by sovit79](https://github.com/sovit79?tab=repositories)
