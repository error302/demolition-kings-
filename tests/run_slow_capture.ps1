param(
    [string] $Godot = 'C:/Users/user/Desktop/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe',
    [int] $CaptureTimeoutSeconds = 120
)

# Slow windowed capture check. The standard run is headless only, so
# it draws no picture. This run asks framing_capture to draw one
# briefing at 1170x540 in a real window and save a PNG. It passes only
# if the process exits 0, the log holds the TEST PASS line, and the
# PNG file exists and is not empty. Run it by hand when the picture
# path changes. Output PNG: build/standard-tests/windowed-briefing.png
# Note: user args go after "--" (OS.get_cmdline_user_args), and paths
# are absolute because Godot saves the PNG as given.

$ErrorActionPreference = 'Stop'

$root = (Get-Location).Path
$logDir = Join-Path $root 'build/standard-tests'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$log = Join-Path $logDir 'windowed_capture.log'
$outPng = Join-Path $logDir 'windowed-briefing.png'

$arguments = @('--path', '.', '--script', 'res://tests/framing_capture.gd', '--', '--mode=briefing', '--size=1170x540', "--out=$outPng")
$quoted = ($arguments | ForEach-Object { '"' + $_ + '"' }) -join ' '
$cmdLine = '"' + $Godot + '" ' + $quoted + ' > "' + $log + '" 2>&1'

"RUN windowed_capture (slow, windowed)"
$t0 = Get-Date
$timer = New-Object System.Timers.Timer
$timer.Interval = $CaptureTimeoutSeconds * 1000
$timer.AutoReset = $false
$timer.add_Elapsed({
    Get-Process -Name 'Godot_v4.7.2-stable_win64_console' -ErrorAction SilentlyContinue |
        Where-Object { $_.StartTime -ge $t0 } |
        ForEach-Object { try { Stop-Process -Id $_.Id -Force } catch { } }
})
$timer.Start()
& cmd.exe /c $cmdLine | Out-Null
$code = $LASTEXITCODE
$elapsed = ((Get-Date) - $t0).TotalSeconds
$timer.Stop()
$timer.Dispose()

if ($elapsed -ge $CaptureTimeoutSeconds -and $code -ne 0) {
    "FAIL windowed_capture timeout after $CaptureTimeoutSeconds seconds (log: $log)"
    if (Test-Path $log) {
        "  --- last 20 lines of $log ---"
        Get-Content $log -Tail 20 | ForEach-Object { "  $_" }
        "  --- end log tail ---"
    }
    exit 1
}
$ok = ($code -eq 0) -and (Test-Path $log) -and ((Get-Content $log -Raw) -match 'TEST PASS framing_capture_windowed') -and (Test-Path $outPng) -and ((Get-Item $outPng).Length -gt 0)
if (-not $ok) {
    "FAIL windowed_capture exit $code (log: $log)"
    if (Test-Path $log) {
        "  --- last 20 lines of $log ---"
        Get-Content $log -Tail 20 | ForEach-Object { "  $_" }
        "  --- end log tail ---"
    } else {
        "  (no log at $log)"
    }
    exit 1
}
"PASS windowed_capture ($outPng)"
'SLOW CAPTURE PASS'
