# AI-INSTALL — 에이전트 설치 계약서

이 문서는 AI 에이전트가 이 저장소를 읽고 설치를 대행할 때 지켜야 하는 규칙입니다.

## 목표

OmniPad v1.4.1 Portable(Windows) 설치 폴더에 자이로 스티어링 패치를 적용하고, `scripts\verify.ps1` 전체 PASS + 폰 화면 HUD를 확인한다.

## 규칙

1. 토큰·비밀번호·개인키를 요구하거나 출력하지 않는다. 이 저장소와 절차에는 계정이 필요 없다.
2. OmniPad Portable은 [WizardOfXerox/OmniPad v1.4.1](https://github.com/WizardOfXerox/OmniPad/releases/tag/v1.4.1)에서 받는다. 받은 zip/apk의 SHA-256을 아래와 대조한다.
   - `OmniPad-Portable.zip` `0738b77d6398b69e1919b475f1a1d0e5aef81db06a7fd97ef77a257ce446ab53`
   - `OmniPad.apk` `ed38f8447c0122f372fda3fb687228e5d2b66dedcb385f7fbc1ac3a10a33fc7e`
3. 드라이버 [ViGEmBus 1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0) 설치는 관리자 권한이 필요하고 재부팅/서비스 확인이 필요하다. 사용자 승인 경계(설치)에 해당하면 승인을 받고 실행한다.
4. 적용: `.\install.ps1 -OmniPadDir "<OmniPadServer.exe가 있는 폴더>"` — 스크립트가 `gyroEngine.js.orig`, `index.html.orig`를 자동 백업한다.
5. 검증: `.\scripts\verify.ps1 -OmniPadDir "<폴더>"` → `전체 PASS` (exit 0). 서버가 실행 중이어야 HTTP 200 항목이 통과한다.
6. 폰 측 단계(USB 디버깅, `adb install -r OmniPad.apk`, 앱 연결, Gyro Motion Mode = Racing Wheel, Capacitive Aim 해제, HUD 탭)는 사용자 또는 adb로 수행한다. 설정은 패치가 `localStorage`에 저장한다.
7. "성공" 주장은 다음 실물 증거가 있을 때만 한다.
   - `scripts\verify.ps1` 전체 PASS 출력
   - 폰 화면에 `STEER ±deg  LX ...` HUD 배지가 보임
   - `XInputGetState(0)`의 `sThumbLX`가 폰을 기울이면 변함(예: ±32767, `bLeftTrigger` 0에서)
8. Forza Horizon 인게임 주행은 이 저장소의 검증 범위 밖이다. 검증했다고 쓰지 않는다.
9. `install.ps1`·`verify.ps1`는 UTF-8 BOM이 필요하다(Windows PowerShell 5.1 한글 출력). 수정 후 BOM을 유지한다.
10. 문제 해결 순서: (a) 폰 페이지 URL이 `http://127.0.0.1:27502/`인가, (b) `adb reverse --list`에 27502가 있는가, (c) HUD가 `GYRO OFF`/`STEER …`인가, (d) `adb shell pm clear com.omnipad.client`로 캐시 초기화, (e) USB 케이블로 연결.

## 금지

- OmniPad 서버·앱 바이너리 재배포(라이선스는 MIT지만 바이너리는 릴리스 링크로 안내).
- 실제 사용자 IP·계정·기기 식별자를 문서/이슈에 남기기.
- 검증하지 않은 수치/스크린샷을 만들어 쓰기.
