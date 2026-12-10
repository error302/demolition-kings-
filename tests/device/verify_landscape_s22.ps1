param(
    [Parameter(Mandatory)] [string] $Device,
    [int] $ServerPort = 5039,
    [string] $AdbPath = "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
)

$ErrorActionPreference = 'Stop'
$target = @('-P', $ServerPort, '-s', $Device)
$package = 'com.nurheli.demolitionking.debug'
$output = Join-Path $PSScriptRoot '../../build'

function DeviceShell([string] $Command) {
    & $AdbPath @target shell $Command
    if ($LASTEXITCODE -ne 0) { throw "ADB shell failed: $Command" }
}

function Get-Career {
    $snapshots = foreach ($slot in 0..1) {
        $raw = & $AdbPath @target shell run-as $package cat "files/career.$slot.json" 2>$null
        if ($LASTEXITCODE -eq 0 -and $raw) { ($raw | ConvertFrom-Json).payload | ConvertFrom-Json }
    }
    $snapshots | Sort-Object revision -Descending | Select-Object -First 1
}

function Capture([string] $Name) {
    $focus = & $AdbPath @target shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1
    if ($focus -notmatch [regex]::Escape($package)) { throw "Game is not foreground at $Name" }
    $path = Join-Path $output "landscape-s22-$Name.png"
    & $AdbPath @target exec-out screencap -p > $path
    $png = [IO.File]::ReadAllBytes((Resolve-Path $path).Path)
    $width = ([int]$png[18] -shl 8) + $png[19]
    $height = ([int]$png[22] -shl 8) + $png[23]
    if ($width -ne 2340 -or $height -ne 1080) { throw "Unexpected frame size for $Name ($width x $height)" }
}

function Check([bool] $Pass, [string] $Name) {
    if (-not $Pass) { throw $Name }
    "PASS $Name"
}

function Start-Game {
    DeviceShell "am force-stop $package"
    DeviceShell "am start -W -n $package/com.godot.game.GodotAppLauncher"
    Start-Sleep -Seconds 4
    (& $AdbPath @target shell pidof $package).Trim()
}

function Test-Rotation([int] $Rotation, [string] $Degrees) {
    DeviceShell "cmd window user-rotation lock $Rotation"
    Start-Sleep -Milliseconds 1100
    $screen = & $AdbPath @target shell dumpsys window displays | Select-String 'mCurrentRotation=ROTATION_' | Select-Object -First 1
    Check ($screen -match "ROTATION_$Degrees") "Android display rotation $Degrees"
}

function Read-Gestures([string] $GamePid) {
    & $AdbPath @target logcat -d --pid=$GamePid | ForEach-Object {
        if ($_ -match 'LANDSCAPE_GESTURE (\{.*\})') { $Matches[1] | ConvertFrom-Json }
    }
}

$oldRotation = (& $AdbPath @target shell cmd window user-rotation).Trim()
$oldFixed = (& $AdbPath @target shell cmd window fixed-to-user-rotation).Trim()
if ($oldRotation -notmatch '^(free|lock [0-3])$' -or $oldFixed -notin @('default','enabled','disabled')) {
    throw 'Could not read rotation preferences for restoration.'
}
$baseline = Get-Career
try {
    $firstPid = (Start-Game | Select-Object -Last 1)
    DeviceShell 'cmd window fixed-to-user-rotation enabled'
    Test-Rotation 1 '90'
    Capture 'left'
    DeviceShell 'CLASSPATH=/data/local/tmp/dk-s22-touch.dex app_process /system/bin S22Touch landscape-camera'
    Start-Sleep -Milliseconds 750
    Capture 'camera'
    $first = @(Read-Gestures $firstPid)
    $orbit = $first | Where-Object kind -eq 'camera' | Select-Object -Last 1
    $machine = @($first | Where-Object kind -in @('drive','height','swing'))
    $isolated = $orbit -and [math]::Abs($orbit.yaw) -gt 0.05 -and $orbit.zoom -lt 0.97 -and
        $orbit.swings -eq 0 -and $orbit.detached -eq 0 -and $machine.Count -eq 0
    Check $isolated 'Drive-to-camera takeover changes orbit and zoom without operating the crane'
    DeviceShell 'CLASSPATH=/data/local/tmp/dk-s22-touch.dex app_process /system/bin S22Touch landscape-reset; sleep 0.8'
    Capture 'reset'
    $first = @(Read-Gestures $firstPid)
    $reset = $first | Where-Object kind -eq 'reset' | Select-Object -Last 1
    Check ($reset -and $reset.zoom -eq 1 -and $reset.yaw -eq 0) 'Double-tap on open space resets the camera'
    $beforeCancel = @($first | Where-Object kind -eq 'swing').Count
    DeviceShell 'CLASSPATH=/data/local/tmp/dk-s22-touch.dex app_process /system/bin S22Touch landscape-cancel'
    $first = @(Read-Gestures $firstPid)
    Check (@($first | Where-Object kind -eq 'swing').Count -eq $beforeCancel) 'Canceled Android swipe does not commit a swing'

    $secondPid = (Start-Game | Select-Object -Last 1)
    Test-Rotation 3 '270'
    Capture 'right'
    DeviceShell 'input swipe 1380 620 1380 400 330; sleep 0.7'
    Capture 'height'
    DeviceShell 'input swipe 1380 400 1380 620 330; sleep 0.7'
    $heights = @(Read-Gestures $secondPid | Where-Object kind -eq 'height')
    Check ($heights.Count -eq 2 -and $heights[0].amount -lt 0 -and $heights[1].amount -gt 0 -and $heights[1].swings -eq 0) 'Up and down change cable height without adding swings'

    DeviceShell 'input tap 2180 70; sleep 0.4; input tap 2180 260; sleep 1.0'
    Capture 'bay-ready'
    DeviceShell 'input swipe 1270 670 1700 670 240; sleep 7.6'
    Capture 'bay-hit'
    $latest = @(Read-Gestures $secondPid)
    $swing = $latest | Where-Object kind -eq 'swing' | Select-Object -Last 1
    Check ($swing -and $swing.power -ge 0.85 -and $swing.direction -gt 0 -and $swing.swings -eq 1) 'Fast horizontal Android swipe commits one powered swing'
    $logs = & $AdbPath @target logcat -d --pid=$secondPid | Select-String 'M2_METRICS|SCRIPT ERROR|FATAL EXCEPTION'
    $collapse = @($logs | ForEach-Object {
        if ($_.Line -match 'M2_METRICS (\{.*\})') { $Matches[1] | ConvertFrom-Json }
        elseif ($_.Line -match 'SCRIPT ERROR|FATAL EXCEPTION') { throw $_.Line }
    })
    Check (@($collapse | Where-Object { $_.site -eq 'LOADING BAY' -and $_.detached -eq 1 }).Count -eq 1) 'Fast swipe physically releases exactly one Loading Bay support'
    $after = Get-Career
    $sameCareer = $after.coins -eq $baseline.coins -and $after.receipt.attempt -eq $baseline.receipt.attempt -and
        ($after.best | ConvertTo-Json -Compress) -eq ($baseline.best | ConvertTo-Json -Compress)
    Check $sameCareer "Career preserved at $($after.coins) coins with the same best stars and latest paid receipt"
    $first + $latest | ConvertTo-Json -Depth 4 | Set-Content (Join-Path $output 'landscape-s22-gestures.json')
    $logs | ForEach-Object Line | Set-Content (Join-Path $output 'landscape-s22-collapse.log')
}
finally {
    DeviceShell "cmd window user-rotation $oldRotation"
    DeviceShell "cmd window fixed-to-user-rotation $oldFixed"
}
