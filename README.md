![OmniPad 자이로 스티어링 패치 배너](docs/images/banner.png)

**한국어** | [English](README.en.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md) | [Español](README.es.md)

# OmniPad 자이로 스티어링 패치 — 폰을 Forza용 틸트 핸들로

![MIT](https://img.shields.io/badge/license-MIT-22d3ee) ![platform](https://img.shields.io/badge/platform-Windows%20%2B%20Android-0ea5e9) ![base](https://img.shields.io/badge/base-OmniPad%20v1.4.1-f59e0b)

비싼 레이싱 휠 대신, 안 쓰는 안드로이드 폰을 **자이로 틸트 스티어링 휠** 겸 **Xbox 360 패드**로 만드는 패치입니다.
[OmniPad](https://github.com/WizardOfXerox/OmniPad)(MIT) v1.4.1의 웹 컨트롤러 UI에 적용하며, Windows에는 `ViGEmBus` 가상 Xbox 360 패드가 생깁니다. Forza Horizon·유로트럭처럼 XInput 패드를 받는 게임이면 그대로 인식합니다.

이 저장소는 한 대의 PC(Windows 11)와 한 대의 폰(Galaxy Z Fold7, SM-F966N)에서 실측한 절차만 담습니다. 계정·유료 구독은 필요 없습니다.

## 왜 패치가 필요한가

OmniPad는 100% 무료(MIT)지만, 기본 상태의 자이로 조향은 폰을 아래처럼 들면 동작하지 않습니다.

| 증상 | 원인 | 패치가 하는 일 |
|---|---|---|
| 폰을 세우면 되고 **옆으로(가로/눕혀서) 들면 안 됨** | 기본 코드가 세로 프레임 기준 `gamma`만 조향에 사용. 가로로 들면 실제 조향 축은 `beta` | 자이로 중력벡터를 **화면 좌표계**로 변환(`screen.orientation.angle` 0/90/180/270 보정)해 "화면 오른쪽 축이 수평에서 기운 각도"를 조향으로 사용 |
| 기울여도 **되는지 안 되는지 모름** | 설정 화면에 값 표시가 없음 / 네트워크가 LAN 주소면 센서 API 자체가 없음 | 하단에 실시간 HUD(`STEER +9.2° LX 6513 · tap=recenter`) 표시 + LAN 페이지면 localhost(adb 터널)로 자동 이동 |
| 앱을 다시 열면 자이로 설정이 풀림 | 모드·Capacitive Aim이 메모리에만 있음 | `localStorage`에 저장·복원 |
| 브레이크(LT)를 꾹 밟아야만 기울임이 먹힘 | 기본 `Capacitive Aim` 옵션이 조향까지 막음 | `Capacitive Aim` 해제 상태를 저장 |
| 패치한 JS가 폰에 안 먹음 | Android WebView가 옛 스크립트를 캐시 | 스크립트 URL에 `?v=2` 캐시 버스터 |

## 요구사항

- Windows 10/11 PC (이 저장소 검증: Windows 11)
- Android 폰 (검증: Galaxy Z Fold7 SM-F966N, Android 17) + USB 케이블
- [OmniPad v1.4.1](https://github.com/WizardOfXerox/OmniPad/releases/tag/v1.4.1): `OmniPad-Portable.zip` (262 MB) / `OmniPad.apk` (4.7 MB)
  - SHA-256 `0738b77d6398b69e1919b475f1a1d0e5aef81db06a7fd97ef77a257ce446ab53` / `ed38f8447c0122f372fda3fb687228e5d2b66dedcb385f7fbc1ac3a10a33fc7e` (GitHub 릴리스 digest와 일치)
- [ViGEmBus 1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0) (가상 Xbox 360 패드 드라이버)
- Android: USB 디버깅(또는 무선 디버깅) 켜기 — `adb devices`에 폰이 보여야 터널이 잡힙니다

## 설치 (5분)

1. **ViGEmBus** 설치 후 재부팅(또는 서비스 `ViGEmBus`가 Running인지 확인).
2. **OmniPad 압축 해제** — 예: `C:\Users\<you>\src\omnipad` 에 zip을 풀어 `app\OmniPadServer.exe`가 있는 위치로 둡니다.
3. **패치 적용** (PowerShell):
   ```powershell
   .\install.ps1 -OmniPadDir "C:\Users\<you>\src\omnipad\app"
   ```
   - `patches\gyroEngine.js` → `app\wwwroot\js\gyroEngine.js` (원본은 `gyroEngine.js.orig`로 백업)
   - `patches\gyro-secure.js` → `app\wwwroot\js\gyro-secure.js`
   - `index.html`에 `<script src="js/gyro-secure.js?v=2">` 추가 + `gyroEngine.js?v=2` 캐시 버스터
4. **서버 실행**: `app\OmniPadServer.exe` (작업스케줄러/시작프로그램 등록은 자유)
5. **폰**: `adb install -r OmniPad.apk` → 앱 실행 → PC(KJ 등 컴퓨터 이름)를 발견하면 연결. USB 연결이면 `Wired USB Connected · 3 ms` 배지가 뜹니다.
6. **폰 설정 → Gyro & Motion**
   - `Gyro Motion Mode` = **Racing Wheel (Tilt Left Stick)**
   - `Capacitive Aim (Only active when touching aim pad)` **체크 해제**
   - 이 두 값은 이제 저장됩니다.
7. 화면 상단 **Preset:** → `Action & Simulators` → **Racing Wheel & Pedals**
8. 폰을 편한 자세로 들고 **하단 HUD 배지를 한 번 탭**(현재 자세가 중립이 됨). 좌우로 기울이면 `STEER ±deg`와 `LX`가 변합니다.

> 연결 상태가 `Bluetooth`나 LAN IP로 열리면 자이로가 안 됩니다. 서버는 폰이 `adb devices`에 보이면 `adb reverse tcp:27502 tcp:27502` 터널을 만들고, 패치는 LAN 페이지를 `http://127.0.0.1:27502/`로 자동 전환합니다(브라우저 센서 API는 보안 컨텍스트=localhost에서만 열림).

## Forza Horizon 설정

1. PC에서 OmniPadServer 실행, 폰을 USB로 연결한 뒤 앱에서 위 5~8단계를 마칩니다. `joy.cpl`(게임 컨트롤러 속성)에 **Xbox 360 컨트롤러**가 보이고 흔들면 X축 표시가 움직이면 끝.
2. Forza Horizon 실행 → 설정 → 컨트롤러(가이드)에서 입력 장치를 **Xbox 360 컨트롤러**로 한 번 전환(아무 버튼이나 누르면 자동 인식).
3. 조향은 왼쪽 스틱 X(자이로 틸트), 가속/브레이크는 화면의 **GAS/BRAKE** 페달, 기어는 **GEAR −/+** (LB/RB), **HANDBRAKE**(A 버튼)로 잡습니다. Shift 버튼은 각각 `LB`, `RB`, `A`, Start입니다.
4. 조향이 너무 예민하면 게임의 컨트롤러 설정에서 조향 데드존·선형성을 조절하고, 손 자세는 폰을 **화면이 세워진 상태(가로 거치대 등)**로 유지한 채 HUD를 최근접(탭)해 중립을 잡으세요. ±35°에서 풀 조향입니다.
5. 반대로 완전히 눕혀서 책상 위에서 돌리는 동작은 중력 변화가 없어 조향할 수 없습니다(틸트 센서의 한계).

## 작동 원리 (간단히)

| 단계 | 실제 값 |
|---|---|
| 폰 자이로 | `deviceorientation`의 `beta`/`gamma` → 중력벡터 `(sinγcosβ, −sinβ, −cosγcosβ)` |
| 화면 좌표 보정 | `screen.orientation.angle` 0/90/180/270에 따라 `sx` 선택 (0: gx, 90: −gy, 180: −gx, 270: gy) |
| 조향각 | `steerDeg = asin(sx)` = 화면 오른쪽 축이 수평에서 기운 각도. 오른쪽이 내려가면 + |
| 중립 | 첫 샘플 또는 `calibrateZero()`(HUD 탭)에서 저장 |
| 스틱 | `LX = clamp((steerDeg − 중립)/35°, −1..1) × 32767` |
| 전송 | WebView → `ws://127.0.0.1:27502` (adb reverse 또는 USB) → OmniPadServer → ViGEmBus Xbox 360 패드 |

## 검증 — 성공 판정은 결과물로만 (2026-12-20)

| 항목 | 판정 근거 | 관측 |
|---|---|---|
| 릴리스 무결성 | 로컬 sha256sum vs GitHub asset digest | zip `0738b77d…6ab53`, apk `ed38f844…fc7e` 일치 |
| LAN 페이지에서 자이로 불가 | DevTools evaluate | `http://192.168.x.x:27502`에서 `DeviceOrientationEvent === undefined`, 이벤트 0 |
| localhost 페이지에서 센서 | DevTools evaluate | `isSecureContext:true`, `deviceorientation` 2초에 71건 |
| 화면 좌표 보정 조향 | 합성 orientation 이벤트(같은 evaluate 안에서) | angle 270에서 `beta −54` → steerDeg 54°, 중립 대비 0°→LX 0; `beta −84` → rel +30° → LX 27679 |
| 실제 폰 기울임 → PC | `XInputGetState(0)` (xinput1_4.dll) | 기울임 gamma −68°에서 `sThumbLX −32767`, `bLeftTrigger 0` (브레이크 안 밟음) |
| HUD 실시간 표시 | 폰 화면 | `STEER +9.2°  LX 6513 · tap=recenter` 표시 |
| 연결 품질 | 앱 상단 배지 | USB `Wired USB Connected 3 ms` (Wi-Fi 연결 시 20 ms 실측) |
| Forza Horizon 인게임 | — | **미검증** (Xbox 360 패드 XInput 입력까지 실측; 게임 내 주행은 직접 확인 필요) |

## 함정 (실측)

1. **WebView 캐시** — `wwwroot/js/*.js`를 고쳐도 폰 앱이 옛 파일을 씁니다. 스크립트 URL에 `?v=N`을 붙이거나 `adb shell pm clear com.omnipad.client`로 초기화해야 새 코드가 로드됩니다(라이브 코드는 DevTools `omnipadApp.gyro.handleOrientation.toString()`으로 확인 가능).
2. **센서 API는 보안 컨텍스트에서만** — Chromium은 `http://192.168.x.x` 페이지에서 `DeviceOrientationEvent`/`DeviceMotionEvent`를 아예 노출하지 않습니다. `127.0.0.1`/`localhost`(또는 HTTPS)만 노출됩니다. `adb reverse tcp:27502 tcp:27502` 필요.
3. **Capacitive Aim이 조향을 막음** — 기본값이 켜짐이면 `LT(브레이크) ≥ 100`일 때만 자이로가 동작합니다. 체크 해제.
4. **앱을 새로 열고 아무것도 안 누르면 이벤트 0건** — WebView에 포커스가 들어갈 때 센서 이벤트가 흐르기 시작함(화면 한 번 터치). 관측: focus false에서 1.5초간 0건 → 터치 후 정상.
5. **무선 adb가 끊기면 터널도 끊김** — 폰이 잠자기/네트워크를 옮기면 `adb reverse`가 사라져 LAN 페이지로 돌아가고 자이로만 꺼집니다. USB 케이블이 가장 안정적이며 지연도 최저(3 ms)입니다.
6. **눕힌 폰의 평면 회전은 불가** — 화면이 수평이면 중력이 화면에 수직으로 작용해 틸트 정보가 없습니다. 화면을 세운 자세에서 쓰세요.
7. `pm clear`는 `localStorage`(자이로 모드·Capacitive Aim 저장값)도 지웁니다.
8. 조향 감도 슬라이더(`setting-gyro-sens-x`)는 v1.4.1 UI에 표시만 되고 핸들러가 없습니다. 감도는 코드 상수(35°) 또는 `sensX`로 조정.

## 파일 구조

```
patches/gyroEngine.js     OmniPad v1.4.1의 wwwroot/js/gyroEngine.js 수정본 (테스트 확인용 gammaZero, lastSteerDeg 추가)
patches/gyro-secure.js    새 파일: localhost 자동 전환 + 자이로 설정 저장 + HUD 배지
install.ps1               wwwroot에 패치 적용(원본 .orig 백업)
scripts/verify.ps1        적용 여부·서버·ViGEmBus 확인
docs/images/              배너·폰 스크린샷·썸네일
AI-INSTALL.md             AI 에이전트용 설치 계약서
LICENSE                   MIT
```

## 출처와 라이선스

- [OmniPad](https://github.com/WizardOfXerox/OmniPad) © WizardOfXerox — MIT. `patches/gyroEngine.js`는 v1.4.1 원본을 수정한 파생물이며 같은 MIT 조건을 따릅니다. 원저작자와는 무관한 비공식 커뮤니티 패치입니다.
- [ViGEmBus](https://github.com/nefarius/ViGEmBus) © Nefarius Software Solutions e.U. — 별도 라이선스(BSD-3-Clause)의 드라이버이며 이 저장소에 바이너리를 포함하지 않습니다.
- Forza Horizon은 Microsoft/Turn 10/Playground Games의 상표입니다. 이 프로젝트는 Xbox 360 패드(XInput)를 받는 게임 전반에 쓰이는 일반 도구이며, 게임사와 무관합니다.
- 이 저장소의 패치 코드·문서·이미지: MIT.

## ☕ 후원 (Solana)

- SOL·USDC·USDT 전부 한 주소로 (SPL 토큰만, 다른 네트워크로 보내면 회수 불가):
  `7ezFFRe8fvEPPFySXcgUZoh9sHWN7De7gDCEVceVgDGm`
- 다른 주소를 요구하는 anywhere는 사칭입니다.
- 가장 큰 지원은 스토어 구매, 그다음이 코인입니다.

## 관련

- 절차 원문 블로그: (발행 후 링크 추가 예정)
- [sovit79의 다른 저장소](https://github.com/sovit79?tab=repositories)
