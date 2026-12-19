#requires -Version 5.1
<#
    OmniPad 자이로 스티어링 패치 설치 스크립트
    - wwwroot\js\gyroEngine.js 를 패치본으로 교체(원본 .orig 백업)
    - wwwroot\js\gyro-secure.js 복사
    - index.html 에 gyro-secure.js 추가 + gyroEngine.js?v=2 캐시 버스터
#>
[CmdletBinding()]
param(
    [string]$OmniPadDir = ""
)

$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

function Write-Step([string]$m) { Write-Host "[install] $m" }
function Fail([string]$m) { Write-Host "[FAIL] $m" -ForegroundColor Red; exit 1 }

$repo = $PSScriptRoot
$patchEngine = Join-Path $repo "patches\gyroEngine.js"
$patchSecure = Join-Path $repo "patches\gyro-secure.js"
foreach ($f in @($patchEngine, $patchSecure)) {
    if (-not (Test-Path -LiteralPath $f)) { Fail "패치 파일이 없습니다: $f" }
}

function Test-OmniPadDir([string]$d) {
    if ([string]::IsNullOrWhiteSpace($d)) { return $false }
    return (Test-Path -LiteralPath (Join-Path $d "wwwroot\js\gyroEngine.js")) -and
           (Test-Path -LiteralPath (Join-Path $d "OmniPadServer.exe"))
}

if ([string]::IsNullOrWhiteSpace($OmniPadDir)) {
    $candidates = @(
        (Join-Path (Get-Location).Path "app"),
        (Get-Location).Path,
        (Join-Path $env:USERPROFILE "src\omnipad\app"),
        (Join-Path $env:USERPROFILE "Downloads\omnipad\app")
    )
    $roots = @($env:USERPROFILE, (Get-Location).Path) | Select-Object -Unique
    foreach ($root in $roots) {
        if (-not (Test-Path -LiteralPath $root)) { continue }
        Get-ChildItem -LiteralPath $root -Directory -Filter "omnipad*" -Depth 4 -ErrorAction SilentlyContinue | ForEach-Object {
            $candidates += $_.FullName
            $candidates += (Join-Path $_.FullName "app")
        }
    }
    foreach ($c in $candidates) {
        if (Test-OmniPadDir $c) { $OmniPadDir = $c; break }
    }
}
if ([string]::IsNullOrWhiteSpace($OmniPadDir)) {
    Fail "OmniPad Portable 위치를 찾지 못했습니다. -OmniPadDir <app 폴더> 로 지정하세요(OmniPadServer.exe 와 wwwroot\js\gyroEngine.js 가 있는 폴더)."
}
if (-not (Test-OmniPadDir $OmniPadDir)) {
    Fail "지정한 폴더가 OmniPad 앱 폴더가 아닙니다(OmniPadServer.exe / wwwroot\js\gyroEngine.js 확인): $OmniPadDir"
}
Write-Step "OmniPad 폴더: $OmniPadDir"

$jsDir = Join-Path $OmniPadDir "wwwroot\js"
$enginePath = Join-Path $jsDir "gyroEngine.js"
$securePath = Join-Path $jsDir "gyro-secure.js"
$indexPath = Join-Path (Join-Path $OmniPadDir "wwwroot") "index.html"

$engineSrc = Get-Content -LiteralPath $enginePath -Raw -Encoding UTF8
if (($engineSrc -notmatch "class GyroEngine") -or ($engineSrc -notmatch "handleOrientation")) {
    Fail "gyroEngine.js 가 OmniPad GyroEngine 이 아닙니다: $enginePath"
}

if ($engineSrc -notmatch "Hermes patch") {
    if (-not (Test-Path -LiteralPath ($enginePath + ".orig"))) {
        Copy-Item -LiteralPath $enginePath -Destination ($enginePath + ".orig") -Force
        Write-Step "원본 백업: gyroEngine.js.orig"
    }
} else {
    Write-Step "gyroEngine.js 는 이미 패치되어 있습니다(재적용)"
}
Copy-Item -LiteralPath $patchEngine -Destination $enginePath -Force
Write-Step "복사: gyroEngine.js"
Copy-Item -LiteralPath $patchSecure -Destination $securePath -Force
Write-Step "복사: gyro-secure.js"

if (-not (Test-Path -LiteralPath $indexPath)) { Fail "index.html 이 없습니다: $indexPath" }
$index = Get-Content -LiteralPath $indexPath -Raw -Encoding UTF8
$before = $index

$index = $index -replace 'src="js/gyroEngine\.js"', 'src="js/gyroEngine.js?v=2"'

if ($index -notmatch 'js/gyro-secure\.js') {
    if ($index -match '<script src="js/app\.js"></script>') {
        $index = [regex]::Replace(
            $index,
            '<script src="js/app\.js"></script>',
            "<script src=`"js/app.js`"></script>`r`n    <script src=`"js/gyro-secure.js?v=2`"></script>"
        )
    } elseif ($index -match '</body>') {
        $index = $index -replace '</body>', "    <script src=`"js/gyro-secure.js?v=2`"></script>`r`n</body>"
    } else {
        Fail "index.html 에 app.js 스크립트 태그도 </body>도 없어 gyro-secure.js 를 넣을 수 없습니다"
    }
}

if ($index -ne $before) {
    if (-not (Test-Path -LiteralPath ($indexPath + ".orig"))) {
        Copy-Item -LiteralPath $indexPath -Destination ($indexPath + ".orig") -Force
        Write-Step "원본 백업: index.html.orig"
    }
    [System.IO.File]::WriteAllText($indexPath, $index, (New-Object System.Text.UTF8Encoding($false)))
    Write-Step "수정: index.html (gyro-secure.js 추가 + ?v=2 캐시 버스터)"
} else {
    Write-Step "index.html 은 이미 적용되어 있습니다"
}

Write-Step "완료. OmniPadServer.exe 를 다시 켜고 폰 앱 페이지를 새로고침하세요."
Write-Step "다음: scripts\verify.ps1 -OmniPadDir `"$OmniPadDir`" 로 확인"
