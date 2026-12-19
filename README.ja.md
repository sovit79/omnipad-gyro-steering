![OmniPad ジャイロ ステアリング パッチ](docs/images/banner.png)

[한국어](README.md) | [English](README.en.md) | [简体中文](README.zh-CN.md) | **日本語** | [Español](README.es.md)

# OmniPad ジャイロ ステアリング パッチ — スマホを Forza 用チルト ハンドルに

![MIT](https://img.shields.io/badge/license-MIT-22d3ee) ![platform](https://img.shields.io/badge/platform-Windows%20%2B%20Android-0ea5e9) ![base](https://img.shields.io/badge/base-OmniPad%20v1.4.1-f59e0b)

高価なレーシングホイールの代わりに、余った Android スマホを**ジャイロ チルト ステアリング ホイール**と**仮想 Xbox 360 パッド**にするパッチです。[OmniPad](https://github.com/WizardOfXerox/OmniPad)(MIT) v1.4.1 の Web コントローラー UI に適用し、Windows には `ViGEmBus` の Xbox 360 パッドが現れます。Forza Horizon や Euro Truck Simulator 2 など XInput パッドを受け付けるゲームでそのまま認識されます。

このリポジトリは 1 台の PC（Windows 11）と 1 台のスマホ（Galaxy Z Fold7, SM-F966N）で実測した手順だけを載せています。アカウントもサブスクも不要です。

## なぜパッチが必要か

OmniPad 本体は無料（MIT）ですが、標準のジャイロ ステアリングには次の問題があります。

| 症状 | 原因 | パッチの内容 |
|---|---|---|
| 立てると動くが**横向き・寝かせると無反応** | 標準コードは縦向き座標の `gamma` だけで操舵。横持ちでは本来の操舵軸は `beta` | 重力ベクトルを**画面座標系**へ変換（`screen.orientation.angle` 0/90/180/270）し、画面右軸の水平からの傾き `asin(g_sx)` で操舵 |
| **動作しているのか分からない** | 数値表示がない。LAN アドレスではセンサー API 自体が存在しない | 下部にリアルタイム HUD（`STEER +9.2° LX 6513 · tap=recenter`）＋ LAN ページを localhost（adb トンネル）へ自動移動 |
| アプリを開き直すと設定が消える | モードと Capacitive Aim がメモリのみ | `localStorage` に保存・復元 |
| ブレーキ（LT）を踏み込まないと傾きが効かない | 既定で有効な `Capacitive Aim` が操舵も塞ぐ | Capacitive Aim をオフで保存 |
| 修正した JS がスマホに反映されない | Android WebView が古いスクリプトをキャッシュ | スクリプト URL に `?v=2` キャッシュバスター |

## 必要条件

- Windows 10/11 PC（実測：Windows 11）
- Android スマホ（実測：Galaxy Z Fold7 SM-F966N, Android 17）＋ USB ケーブル
- [OmniPad v1.4.1](https://github.com/WizardOfXerox/OmniPad/releases/tag/v1.4.1)：`OmniPad-Portable.zip`（262 MB）/ `OmniPad.apk`（4.7 MB）
  - SHA-256 `0738b77d6398b69e1919b475f1a1d0e5aef81db06a7fd97ef77a257ce446ab53` / `ed38f8447c0122f372fda3fb687228e5d2b66dedcb385f7fbc1ac3a10a33fc7e`（GitHub リリースの digest と一致）
- [ViGEmBus 1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0)（仮想 Xbox 360 パッド ドライバー）
- スマホの USB デバッグ（またはワイヤレス デバッグ）が有効 — `adb devices` に表示されること

## インストール（5 分）

1. **ViGEmBus** をインストールして再起動（またはサービス `ViGEmBus` が Running か確認）。
2. **OmniPad** を展開 — 例: `C:\Users\<you>\src\omnipad` に `app\OmniPadServer.exe` がある状態に。
3. パッチ適用（PowerShell）:
   ```powershell
   .\install.ps1 -OmniPadDir "C:\Users\<you>\src\omnipad\app"
   ```
   - `patches\gyroEngine.js` → `app\wwwroot\js\gyroEngine.js`（元ファイルは `gyroEngine.js.orig` にバックアップ）
   - `patches\gyro-secure.js` → `app\wwwroot\js\gyro-secure.js`
   - `index.html` に `<script src="js/gyro-secure.js?v=2">` を追加、`gyroEngine.js?v=2` に変更
4. `app\OmniPadServer.exe` を起動（スタートアップ登録は任意）。
5. スマホ: `adb install -r OmniPad.apk` → アプリを開く → PC（コンピューター名）を選択。USB 接続なら `Wired USB Connected · 3 ms` と表示。
6. スマホ **Settings → Gyro & Motion**
   - `Gyro Motion Mode` = **Racing Wheel (Tilt Left Stick)**
   - `Capacitive Aim (Only active when touching aim pad)` のチェックを外す（両方とも保存されます）
7. 上部 **Preset:** → `Action & Simulators` → **Racing Wheel & Pedals**
8. 楽な姿勢でスマホを持ち、**下部の HUD バッジを 1 回タップ**（その姿勢が中立になる）。左右に傾けると `STEER ±deg` と `LX` が変化。

> 接続が `Bluetooth` や LAN IP のページだとジャイロは動きません。サーバーはスマホが `adb devices` に見えると `adb reverse tcp:27502 tcp:27502` を作り、パッチは LAN ページを `http://127.0.0.1:27502/` へ自動遷移させます（ブラウザー センサー API はセキュア コンテキスト = localhost/HTTPS のみ）。

## Forza Horizon 設定

1. OmniPadServer を起動し USB でスマホを接続、手順 5〜8 を完了。`joy.cpl`（ゲーム コントローラー）に **Xbox 360 コントローラー** が現れ、傾けると X 軸が動けば OK。
2. Forza Horizon：設定 → コントローラー → 入力デバイスを **Xbox 360 コントローラー** に切り替え（何かボタンを押すと認識）。
3. 操舵 = 左スティック X（ジャイロ傾き）、アクセル/ブレーキ = 画面の **GAS/BRAKE** ペダル、ギア = **GEAR −/+**（LB/RB）、**HANDBRAKE** は A ボタン。シフトは LB/RB/A/Start に対応。
4. 操舵が敏感すぎる場合はゲーム内のステアリング デッドゾーン/リニアリティを調整し、通常の姿勢で HUD を再タップして中立を取り直す。±35° でフルロック。
5. スマホを平置きして回す動作は重力が変わらないため操舵できません。画面を立てた姿勢で使用してください。

## 仕組み

| 段階 | 実際の値 |
|---|---|
| スマホ ジャイロ | `deviceorientation` の `beta`/`gamma` → 重力 `(sinγcosβ, −sinβ, −cosγcosβ)` |
| 画面座標 | `screen.orientation.angle` に応じて `sx`：0→gx, 90→−gy, 180→−gx, 270→gy |
| 操舵角 | `steerDeg = asin(sx)`：画面右軸の水平からの傾き。右側が下がると正 |
| 中立 | 最初のサンプルまたは `calibrateZero()`（HUD タップ） |
| スティック | `LX = clamp((steerDeg − 中立)/35°, −1..1) × 32767` |
| 伝送 | WebView → `ws://127.0.0.1:27502`（adb reverse/USB）→ OmniPadServer → ViGEmBus Xbox 360 パッド |

## 検証 — 合格は成果物のみで判定（2026-12-20）

| 項目 | 根拠 | 観測 |
|---|---|---|
| リリース整合性 | ローカル sha256sum vs GitHub asset digest | zip `0738b77d…6ab53`、apk `ed38f844…fc7e` 一致 |
| LAN ページではジャイロ不可 | DevTools evaluate | `http://192.168.x.x:27502` で `DeviceOrientationEvent === undefined`、イベント 0 |
| localhost ページでセンサー | DevTools evaluate | `isSecureContext:true`、2 秒に 71 件の `deviceorientation` |
| 画面座標操舵 | 合成 orientation イベント | angle 270、`beta −54` → steerDeg 54°、中立から 0°→LX 0；`beta −84` → rel +30° → LX 27679 |
| 実機の傾き → PC | `XInputGetState(0)`（xinput1_4.dll） | gamma −68° で `sThumbLX −32767`、`bLeftTrigger 0` |
| HUD ライブ表示 | スマホ画面 | `STEER +9.2°  LX 6513 · tap=recenter` |
| 接続品質 | アプリ バッジ | USB `Wired USB Connected 3 ms`（Wi-Fi 実測 20 ms） |
| Forza Horizon 実機 | — | **未検証**（XInput 値まで実測。ゲーム内走行は自分で確認） |

## 落とし穴（実測）

1. **WebView キャッシュ** — `wwwroot/js/*.js` を変えても URL が同じだとスマホに届きません。`?v=N` を付けるか `adb shell pm clear com.omnipad.client`。実コードは DevTools `omnipadApp.gyro.handleOrientation.toString()` で確認。
2. **センサー API はセキュア コンテキストのみ** — Chromium は `http://192.168.x.x` で `DeviceOrientationEvent`/`DeviceMotionEvent` を公開しません。`127.0.0.1`/`localhost`（または HTTPS）のみ。`adb reverse tcp:27502 tcp:27502` が必要。
3. **Capacitive Aim が操舵を塞ぐ** — オンだと `LT ≥ 100` の時だけジャイロが動作。オフにする。
4. **起動直後に触らないとセンサー イベント 0 件** — WebView がフォーカスを得てから流れます（focus false で 1.5 秒 0 件→タップ後は正常、実測）。
5. **ワイヤレス adb が切れるとトンネルも消える** — LAN ページに戻りジャイロ停止。USB ケーブルが最安定・最速（3 ms）。
6. **平置きで回しても操舵不可** — 重力が画面に垂直で傾き情報がない。
7. `pm clear` は `localStorage`（ジャイロ モード / Capacitive Aim）も消します。
8. v1.4.1 の感度スライダー（`setting-gyro-sens-x`）は UI のみでハンドラーなし。35° 定数か `sensX` をコードで調整。

## ファイル構成

```
patches/gyroEngine.js     OmniPad v1.4.1 の wwwroot/js/gyroEngine.js 修正版
patches/gyro-secure.js    新規：localhost 自動遷移 + ジャイロ設定保存 + HUD バッジ
install.ps1               wwwroot へパッチ適用（元ファイルは .orig にバックアップ）
scripts/verify.ps1        パッチ・サーバー・ViGEmBus の確認
docs/images/              バナー、スマホ スクリーンショット、サムネイル
AI-INSTALL.md             AI エージェント用インストール契約
LICENSE                   MIT
```

## 出典とライセンス

- [OmniPad](https://github.com/WizardOfXerox/OmniPad) © WizardOfXerox — MIT。`patches/gyroEngine.js` は v1.4.1 の改変派生物で同じ MIT 条件に従います。原作者とは無関係の非公式コミュニティ パッチです。
- [ViGEmBus](https://github.com/nefarius/ViGEmBus) © Nefarius Software Solutions e.U. — 別ライセンス（BSD-3-Clause）。本リポジトリにバイナリは含みません。
- Forza Horizon は Microsoft / Turn 10 / Playground Games の商標です。本ツールは XInput パッド全般向けの汎用ツールで、同社とは無関係です。
- 本リポジトリのパッチ コード・文書・画像：MIT。

## ☕ 支援 (Solana)

- SOL・USDC・USDT すべて同じ 1 アドレスへ（SPL トークンのみ、他のネットワークへ送ると回収不可）:
  `7ezFFRe8fvEPPFySXcgUZoh9sHWN7De7gDCEVceVgDGm`
- 別のアドレスを要求するサイトはなりすましです。
- 最大の支援はストア購入、次にコインです。

## 関連

- 解説ブログ：（公開後にリンク追加）
- [sovit79 の他のリポジトリ](https://github.com/sovit79?tab=repositories)
