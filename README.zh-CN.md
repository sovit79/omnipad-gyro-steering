![OmniPad 陀螺仪转向补丁](docs/images/banner.png)

[한국어](README.md) | [English](README.en.md) | **简体中文** | [日本語](README.ja.md) | [Español](README.es.md)

# OmniPad 陀螺仪转向补丁 —— 把手机变成 Forza 倾斜方向盘

![MIT](https://img.shields.io/badge/license-MIT-22d3ee) ![platform](https://img.shields.io/badge/platform-Windows%20%2B%20Android-0ea5e9) ![base](https://img.shields.io/badge/base-OmniPad%20v1.4.1-f59e0b)

与其买昂贵的方向盘，不如把闲置的安卓手机变成**陀螺仪倾斜方向盘**兼**虚拟 Xbox 360 手柄**。本补丁作用于 [OmniPad](https://github.com/WizardOfXerox/OmniPad)(MIT) v1.4.1 的网页控制器界面，Windows 上会出现 `ViGEmBus` Xbox 360 手柄。任何支持 XInput 手柄的游戏（Forza Horizon、欧洲卡车模拟 2 等）都能直接识别。

只记录一台 PC（Windows 11）和一部手机（Galaxy Z Fold7, SM-F966N）上的实测流程。不需要账号或订阅。

## 为什么需要补丁

OmniPad 本身免费（MIT），但默认的陀螺仪转向有这些问题：

| 现象 | 原因 | 补丁做的事 |
|---|---|---|
| 竖着拿能用，**横过来/放平就没反应** | 原代码只用竖屏坐标的 `gamma`。横屏时真正的转向轴是 `beta` | 把重力向量转换到**屏幕坐标系**（`screen.orientation.angle` 0/90/180/270），用屏幕右轴相对水平线的倾角 `asin(g_sx)` 转向 |
| **不知道陀螺仪到底有没有在工作** | 界面没有数值；局域网地址下传感器 API 根本不存在 | 底部实时 HUD（`STEER +9.2° LX 6513 · tap=recenter`）+ 局域网页面自动跳转到 localhost（adb 隧道） |
| 重启 App 后陀螺仪设置丢失 | 模式和 Capacitive Aim 只存在内存里 | 保存到 `localStorage` 并自动恢复 |
| 必须踩死刹车（LT）倾斜才生效 | 默认开启的 `Capacitive Aim` 把转向也拦住了 | 保存为未勾选状态 |
| 改过的 JS 在手机上不生效 | Android WebView 缓存了旧脚本 | 在脚本 URL 加 `?v=2` 缓存参数 |

## 需求

- Windows 10/11 PC（实测：Windows 11）
- 安卓手机（实测：Galaxy Z Fold7 SM-F966N, Android 17）+ USB 线
- [OmniPad v1.4.1](https://github.com/WizardOfXerox/OmniPad/releases/tag/v1.4.1)：`OmniPad-Portable.zip`（262 MB）/ `OmniPad.apk`（4.7 MB）
  - SHA-256 `0738b77d6398b69e1919b475f1a1d0e5aef81db06a7fd97ef77a257ce446ab53` / `ed38f8447c0122f372fda3fb687228e5d2b66dedcb385f7fbc1ac3a10a33fc7e`（与 GitHub 发布摘要一致）
- [ViGEmBus 1.22.0](https://github.com/nefarius/ViGEmBus/releases/tag/v1.22.0)（虚拟 Xbox 360 手柄驱动）
- 手机开启 USB 调试（或无线调试）—— `adb devices` 必须能看到手机

## 安装（5 分钟）

1. 安装 **ViGEmBus** 并重启（或确认服务 `ViGEmBus` 为 Running）。
2. 解压 **OmniPad**，例如 `C:\Users\<you>\src\omnipad`，确认有 `app\OmniPadServer.exe`。
3. 应用补丁（PowerShell）：
   ```powershell
   .\install.ps1 -OmniPadDir "C:\Users\<you>\src\omnipad\app"
   ```
   - `patches\gyroEngine.js` → `app\wwwroot\js\gyroEngine.js`（原文件备份为 `gyroEngine.js.orig`）
   - `patches\gyro-secure.js` → `app\wwwroot\js\gyro-secure.js`
   - 在 `index.html` 加入 `<script src="js/gyro-secure.js?v=2">` 并把 `gyroEngine.js` 改为 `?v=2`
4. 运行 `app\OmniPadServer.exe`（可加入启动项）。
5. 手机：`adb install -r OmniPad.apk` → 打开 App → 选择电脑（计算机名）。USB 连接时徽标显示 `Wired USB Connected · 3 ms`。
6. 手机 **Settings → Gyro & Motion**
   - `Gyro Motion Mode` = **Racing Wheel (Tilt Left Stick)**
   - 取消勾选 `Capacitive Aim (Only active when touching aim pad)` —— 两个值现在会保存
7. 顶部 **Preset:** → `Action & Simulators` → **Racing Wheel & Pedals**
8. 用舒服的姿势拿着手机，**轻点底部 HUD 徽标一次**（当前姿态设为中位）。左右倾斜即可看到 `STEER ±deg` 与 `LX` 变化。

> 连接状态是 `Bluetooth` 或通过局域网 IP 打开时陀螺仪不可用。服务器在 `adb devices` 看到手机时会建立 `adb reverse tcp:27502 tcp:27502`，补丁会把局域网页面自动切到 `http://127.0.0.1:27502/`（浏览器传感器 API 只在安全上下文 = localhost/HTTPS 下开放）。

## Forza Horizon 设置

1. 启动 OmniPadServer，用 USB 连接手机并完成第 5–8 步。`joy.cpl`（游戏控制器）里应出现 **Xbox 360 控制器**，倾斜时 X 轴会动。
2. Forza Horizon：设置 → 控制器 → 把输入设备切换到 **Xbox 360 控制器**（按任意键唤醒）。
3. 转向 = 左摇杆 X（陀螺倾斜）；油门/刹车 = 屏幕 **GAS/BRAKE** 踏板；换挡 = **GEAR −/+**（LB/RB）；**HANDBRAKE** 为 A 键。LB、RB、A、Start 分别对应换挡、换挡、手刹、暂停。
4. 转向过于灵敏时，在游戏里调转向死区/线性度，并在正常姿势下重新点 HUD 设中位。±35° 打满。
5. 把手机完全平放在桌上旋转无法转向——重力方向不变，倾斜传感器无信号。

## 工作原理

| 步骤 | 实际值 |
|---|---|
| 手机陀螺仪 | `deviceorientation` 的 `beta`/`gamma` → 重力 `(sinγcosβ, −sinβ, −cosγcosβ)` |
| 屏幕坐标系 | 按 `screen.orientation.angle` 取 `sx`：0→gx，90→−gy，180→−gx，270→gy |
| 转向角 | `steerDeg = asin(sx)`：屏幕右轴偏离水平线的角度，右端下沉为正 |
| 中位 | 第一个采样或 `calibrateZero()`（点 HUD） |
| 摇杆 | `LX = clamp((steerDeg − 中位)/35°, −1..1) × 32767` |
| 传输 | WebView → `ws://127.0.0.1:27502`（adb reverse/USB）→ OmniPadServer → ViGEmBus Xbox 360 手柄 |

## 验证 —— 只看实测结果（2026-12-20）

| 项目 | 依据 | 观测 |
|---|---|---|
| 发布包完整性 | 本地 sha256sum vs GitHub asset digest | zip `0738b77d…6ab53`、apk `ed38f844…fc7e` 一致 |
| 局域网页面无陀螺仪 | DevTools evaluate | `http://192.168.x.x:27502` 下 `DeviceOrientationEvent === undefined`，事件 0 |
| localhost 页面有传感器 | DevTools evaluate | `isSecureContext:true`，2 秒内 71 个 `deviceorientation` 事件 |
| 屏幕坐标转向 | 合成 orientation 事件 | angle 270，`beta −54` → steerDeg 54°，相对中位 0°→LX 0；`beta −84` → rel +30° → LX 27679 |
| 真实倾斜 → PC | `XInputGetState(0)`（xinput1_4.dll） | gamma −68° 时 `sThumbLX −32767`，`bLeftTrigger 0` |
| HUD 实时显示 | 手机屏幕 | `STEER +9.2°  LX 6513 · tap=recenter` |
| 连接质量 | App 徽标 | USB `Wired USB Connected 3 ms`（Wi-Fi 实测 20 ms） |
| Forza Horizon 实机 | — | **未验证**（只实测到 XInput 数值；游戏内驾驶需自行确认） |

## 坑（实测）

1. **WebView 缓存** —— 改了 `wwwroot/js/*.js` 手机看不到，必须加 `?v=N` 或 `adb shell pm clear com.omnipad.client`；可用 DevTools `omnipadApp.gyro.handleOrientation.toString()` 确认实际加载的代码。
2. **传感器 API 需要安全上下文** —— Chromium 不会在 `http://192.168.x.x` 暴露 `DeviceOrientationEvent`/`DeviceMotionEvent`，只有 `127.0.0.1`/`localhost`（或 HTTPS）可以。需要 `adb reverse tcp:27502 tcp:27502`。
3. **Capacitive Aim 会拦住转向** —— 勾选时只有 `LT ≥ 100` 陀螺仪才工作。取消勾选。
4. **刚启动 App 不触摸 = 0 个传感器事件** —— WebView 获得焦点后才开始（实测 focus false 时 1.5 秒 0 条，点击后正常）。
5. **无线 adb 断了，隧道也断** —— 页面退回局域网，陀螺仪失效。USB 线最稳也最快（3 ms）。
6. **放平手机无法转向** —— 重力垂直于屏幕，没有倾斜信息。
7. `pm clear` 也会清掉 `localStorage`（陀螺仪模式 / Capacitive Aim）。
8. v1.4.1 的灵敏度滑块（`setting-gyro-sens-x`）只有界面没有处理函数；请改 35° 常量或 `sensX`。

## 文件结构

```
patches/gyroEngine.js     基于 OmniPad v1.4.1 的修改版 wwwroot/js/gyroEngine.js
patches/gyro-secure.js    新文件：localhost 自动跳转 + 陀螺仪设置保存 + HUD
install.ps1               把补丁应用到 wwwroot（原文件备份为 .orig）
scripts/verify.ps1        检查补丁、服务器、ViGEmBus
docs/images/              横幅、手机截图、缩略图
AI-INSTALL.md             给 AI 代理的安装契约
LICENSE                   MIT
```

## 来源与许可

- [OmniPad](https://github.com/WizardOfXerox/OmniPad) © WizardOfXerox — MIT。`patches/gyroEngine.js` 是 v1.4.1 的修改衍生作品，遵循相同 MIT 条款；非官方社区补丁，与原作者无关。
- [ViGEmBus](https://github.com/nefarius/ViGEmBus) © Nefarius Software Solutions e.U. — 独立许可（BSD-3-Clause），本仓库不包含其二进制。
- Forza Horizon 是 Microsoft / Turn 10 / Playground Games 的商标，本工具为通用 XInput 手柄工具，与其无关。
- 本仓库的补丁代码、文档与图片：MIT。

## ☕ 赞助 (Solana)

- SOL、USDC、USDT 全部转到同一个地址（仅 SPL 代币；转到其他网络无法找回）：
  `7ezFFRe8fvEPPFySXcgUZoh9sHWN7De7gDCEVceVgDGm`
- 任何要求其他地址的网站都是冒充。
- 最大的支持是购买商店产品，其次是加密货币。

## 相关

- 原理解读博客：（发布后补链接）
- [sovit79 的其他仓库](https://github.com/sovit79?tab=repositories)
