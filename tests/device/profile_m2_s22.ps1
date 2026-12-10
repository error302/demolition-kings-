param(
    [Parameter(Mandatory)] [string] $Device,
    [int] $ServerPort = 5039,
    [string] $AdbPath = "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
)

# PowerShell 7.4+ preserves the bytes redirected from adb exec-out.
$ErrorActionPreference = 'Stop'
$target = @('-P', $ServerPort, '-s', $Device)
$package = 'com.nurheli.demolitionking.debug'
$intent = "$package/com.godot.game.GodotAppLauncher"
$output = Join-Path $PSScriptRoot '../../build'

function Invoke-DeviceShell([string] $Command) {
    & $AdbPath @target shell $Command
    if ($LASTEXITCODE -ne 0) {
        throw "ADB shell command failed: $Command"
    }
}

function Capture-Game([string] $Name) {
    $focus = & $AdbPath @target shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1
    if ($focus -notmatch [regex]::Escape($package)) {
        throw "Demolition King is out of the foreground at $Name"
    }
    & $AdbPath @target exec-out screencap -p > (Join-Path $output "m2-$Name.png")
    if ($LASTEXITCODE -ne 0) {
        throw "Could not capture $Name"
    }
}

function Move-ToNextSite {
    Invoke-DeviceShell 'input keyevent KEYCODE_BACK; sleep 0.45; input tap 935 465; sleep 1'
}

function Swing-Ball {
    Invoke-DeviceShell 'input swipe 910 2150 910 2270 550; sleep 8.2'
}

$size = & $AdbPath @target shell wm size
if ($LASTEXITCODE -ne 0 -or $size -notmatch '1080x2340') {
    throw 'This fixture requires an authorized, unlocked S22 at 1080x2340.'
}
Invoke-DeviceShell "am force-stop $package"
Invoke-DeviceShell "am start -W -n $intent"
Start-Sleep -Seconds 4

Capture-Game 'first-ready'
Swing-Ball
Capture-Game 'first'

Move-ToNextSite
Capture-Game 'bridge-ready'
Swing-Ball
Capture-Game 'bridge-first'
Invoke-DeviceShell 'input swipe 398 2150 100 2150 1400; sleep 0.5'
Swing-Ball
Capture-Game 'bridge-final'

Move-ToNextSite
Capture-Game 'tower-ready'
Swing-Ball
Capture-Game 'tower'

$gamePid = (& $AdbPath @target shell pidof $package).Trim()
$report = & $AdbPath @target logcat -d --pid=$gamePid |
    Select-String 'M2_METRICS|SCRIPT ERROR|FATAL EXCEPTION' | ForEach-Object { $_.Line }
$report | Tee-Object -FilePath (Join-Path $output 'm2-s22-frames.log')
$windows = @($report | ForEach-Object {
    if ($_ -match 'M2_METRICS (\{.*\})') {
        $Matches[1] | ConvertFrom-Json
    } elseif ($_ -match 'SCRIPT ERROR|FATAL EXCEPTION') {
        throw "Demolition King reported an error on device: $_"
    }
})
$expected = @(
    @{ Site = 'FIRST SWING'; Detached = 2; Hits = 1 },
    @{ Site = 'LOADING BAY'; Detached = 1; Hits = 1 },
    @{ Site = 'LOADING BAY'; Detached = 13; Hits = 2 },
    @{ Site = 'STACK YARD'; Detached = 37; Hits = 1 }
)
if ($windows.Count -ne $expected.Count) {
    throw 'Expected four measurement windows across the three sites.'
}
for ($index = 0; $index -lt $expected.Count; $index++) {
    $actual = $windows[$index]
    $want = $expected[$index]
    if ($actual.site -ne $want.Site -or $actual.detached -ne $want.Detached -or
        $actual.direct_hits.Count -ne $want.Hits -or $actual.pending_end -ne 0 -or
        $actual.peak_active -gt 24 -or $actual.releases_per_tick -gt 4 -or $actual.p95_ms -gt 33.3) {
        throw "M2 acceptance failed at window $($index + 1): $($actual.site)"
    }
}
if ($windows[-1].peak_active -ne 24 -or $windows[-1].cap_wait_ticks -le 0 -or
    $windows[-1].active_end -ne 0 -or $windows[-1].retired -ne 37) {
    throw 'Stack Yard did not exercise and drain the dynamic debris limit.'
}
