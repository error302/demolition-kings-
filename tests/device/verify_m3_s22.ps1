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
    if ($LASTEXITCODE -ne 0) { throw "ADB shell command failed: $Command" }
}

function Get-Career {
    $snapshots = foreach ($slot in 0..1) {
        $raw = & $AdbPath @target shell run-as $package cat "files/career.$slot.json" 2>$null
        if ($LASTEXITCODE -eq 0 -and $raw) {
            ($raw | ConvertFrom-Json).payload | ConvertFrom-Json
        }
    }
    $latest = $snapshots | Sort-Object revision -Descending | Select-Object -First 1
    if (-not $latest) { throw 'No game career snapshot was readable.' }
    return $latest
}

function Capture-Game([string] $Name) {
    $focus = & $AdbPath @target shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1
    if ($focus -notmatch [regex]::Escape($package)) { throw "Game is out of the foreground at $Name" }
    & $AdbPath @target exec-out screencap -p > (Join-Path $output "m3-s22-$Name.png")
    if ($LASTEXITCODE -ne 0) { throw "Could not capture $Name" }
}

function Assert-Check([bool] $Pass, [string] $Name) {
    if (-not $Pass) { throw $Name }
    "PASS $Name"
}

function Start-Game {
    Invoke-DeviceShell "am force-stop $package"
    Invoke-DeviceShell "am start -W -n $intent"
    Start-Sleep -Seconds 4
}

function Strike-FirstWall {
    Invoke-DeviceShell 'input swipe 910 2150 910 2270 550; sleep 7.1'
}

$size = & $AdbPath @target shell wm size
if ($LASTEXITCODE -ne 0 -or $size -notmatch '1080x2340') {
    throw 'This fixture requires an authorized, unlocked S22 at 1080x2340 in portrait.'
}
Start-Game
$initial = Get-Career
$priorBest = [int]$initial.best.first_swing
$firstAward = if ($priorBest -eq 0) { 220 } elseif ($priorBest -lt 3) { 84 } else { 64 }
Capture-Game 'ready'
Strike-FirstWall
$first = Get-Career
Capture-Game 'result'
$paid = $first.receipt.attempt -eq $initial.issued -and $first.receipt.stars -eq 3 -and
    $first.receipt.earned -eq $firstAward -and $first.coins -eq ($initial.coins + $firstAward)
Assert-Check $paid "First Swing settled attempt $($first.receipt.attempt), +$firstAward, balance $($first.coins)"

Invoke-DeviceShell 'input tap 520 1830; input tap 520 1830; input tap 520 1830; sleep 0.4'
$heldResult = Get-Career
Assert-Check ($heldResult.revision -eq $first.revision -and $heldResult.coins -eq $first.coins) 'Repeated result taps leave the receipt and balance unchanged'

Invoke-DeviceShell 'input tap 758 2175; input tap 758 2175; sleep 0.8'
$replayReady = Get-Career
Assert-Check ($replayReady.issued -eq ($first.issued + 1) -and $replayReady.coins -eq $first.coins) 'Rapid Replay taps start one attempt and grant no coins'
Strike-FirstWall
$replay = Get-Career
Capture-Game 'replay'
$replayPaid = $replay.receipt.attempt -eq $replayReady.issued -and $replay.receipt.earned -eq 64 -and $replay.coins -eq ($first.coins + 64)
Assert-Check $replayPaid "Deliberate replay grants 64, balance $($replay.coins)"

Invoke-DeviceShell 'input tap 288 2175; sleep 0.8'
$next = Get-Career
Capture-Game 'next'
Assert-Check ($next.issued_contract -eq 'loading_bay' -and $next.coins -eq $replay.coins) 'Next contract opens Loading Bay without changing the balance'

Start-Game
$reopened = Get-Career
Capture-Game 'reopened'
$stillPaid = $reopened.coins -eq $replay.coins -and $reopened.receipt.attempt -eq $replay.receipt.attempt -and $reopened.best.first_swing -eq 3
Assert-Check $stillPaid 'Force-stop and relaunch preserve best stars and the same paid receipt'

Invoke-DeviceShell 'input keyevent KEYCODE_BACK; sleep 0.35; input tap 930 595; sleep 0.8'
$aborted = Get-Career
Capture-Game 'aborted'
$noReward = $aborted.receipt.attempt -eq $reopened.issued -and $aborted.receipt.earned -eq 0 -and $aborted.coins -eq $replay.coins
Assert-Check $noReward 'Ending an unfinished attempt produces a zero-reward result'

Invoke-DeviceShell 'input tap 288 2175; sleep 0.7'
$retry = Get-Career
Assert-Check ($retry.issued -eq ($aborted.issued + 1) -and $retry.coins -eq $replay.coins) 'Retry from the aborted result starts a fresh attempt'

for ($index = 1; $index -le 10; $index++) {
    Invoke-DeviceShell 'input keyevent KEYCODE_BACK; sleep 0.35; input tap 932 320; sleep 0.65'
    $state = Get-Career
    $intact = $state.issued -eq ($retry.issued + $index) -and $state.coins -eq $replay.coins -and $state.receipt.attempt -eq $aborted.receipt.attempt
    Assert-Check $intact "Consecutive restart $index preserves balance and last receipt"
}
Capture-Game 'restart-10'
