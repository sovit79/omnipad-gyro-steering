#requires -Version 5.1
<#
    OmniPad 자이로 스티어링 패치 검증
    - 패치 파일 적용 여부(wwwroot)
    - ViGEmBus 서비스 상태
    - OmniPadServer 응답(http://127.0.0.1:27502/api/status)
    exit code = 실패 개수
#>
[CmdletBinding()]
param(
    [string]$OmniPadDir = ""
)

$ErrorActionPreference = "Continue"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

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

$fails = 0
function Check([string]$name, [bool]$ok, [string]$detail) {
    $tag = if ($ok) { "PASS" } else { "FAIL" }
    Write-Host ("[{0}] {1} - {2}" -f $tag, $name, $detail)
    if (-not $ok) { $script:fails++ }
}

if ([string]::IsNullOrWhiteSpace($OmniPadDir) -or -not (Test-OmniPadDir $OmniPadDir)) {
    Write-Host "[FAIL] OmniPad 폴더를 찾지 못했습니다. -OmniPadDir <app 폴더> 로 지정하세요."
    exit 1
}
Write-Host "OmniPad 폴더: $OmniPadDir"

$www = Join-Path $OmniPadDir "wwwroot"
$enginePath = Join-Path $www "js\gyroEngine.js"
$securePath = Join-Path $www "js\gyro-secure.js"
$indexPath = Join-Path $www "index.html"

$engine = ""
if (Test-Path -LiteralPath $enginePath) { $engine = Get-Content -LiteralPath $enginePath -Raw -Encoding UTF8 }
Check "gyroEngine.js 패치" (($engine -match "Hermes patch") -and ($engine -match "steerDeg") -and ($engine -match "screen\.orientation")) "screen-frame steering 코드 존재"

$secure = ""
if (Test-Path -LiteralPath $securePath) { $secure = Get-Content -LiteralPath $securePath -Raw -Encoding UTF8 }
Check "gyro-secure.js" (($secure -match "omnipad_gyro") -and ($secure -match "gyro-hud") -and ($secure -match "127\.0\.0\.1:27502")) "localhost 전환 + 설정 저장 + HUD"

$index = ""
if (Test-Path -LiteralPath $indexPath) { $index = Get-Content -LiteralPath $indexPath -Raw -Encoding UTF8 }
Check "index.html 참조" (($index -match "js/gyro-secure\.js") -and ($index -match "gyroEngine\.js\?v=")) "gyro-secure 스크립트 + 캐시 버스터"

$svc = Get-Service -Name "ViGEmBus" -ErrorAction SilentlyContinue
$svcDetail = "서비스 없음 - ViGEmBus 1.22.0 설치 필요"
if ($null -ne $svc) { $svcDetail = "Status=$($svc.Status)" }
Check "ViGEmBus 서비스" ($null -ne $svc -and $svc.Status -eq "Running") $svcDetail

$apiOk = $false
$apiDetail = ""
try {
    $r = Invoke-WebRequest -Uri "http://127.0.0.1:27502/api/status" -UseBasicParsing -TimeoutSec 3
    $apiOk = ($r.StatusCode -eq 200)
    $apiDetail = "HTTP $($r.StatusCode), $($r.Content.Length) bytes"
} catch {
    $apiDetail = "응답 없음 - OmniPadServer.exe 를 실행하세요 ($($_.Exception.Message))"
}
Check "OmniPadServer 응답" $apiOk $apiDetail

if ($fails -eq 0) { Write-Host "전체 PASS" } else { Write-Host "$fails 항목 FAIL" }
exit $fails
