param(
    [string] $Godot = '',
    [string] $Python = '',
    [int] $CaptureTimeoutSeconds = 120
)

# Slow windowed capture check. The standard run is headless only, so
# it draws no picture. This run asks framing_capture to draw one
# briefing at 1170x540 in a real window and save a PNG. It passes only
# if the process exits 0, the log holds the TEST PASS line, the PNG
# file exists and is not empty, and a short python check confirms the
# picture is not blank (one flat color). Run it by hand when the
# picture path changes. Output PNG: build/standard-tests/windowed-briefing.png
# -Godot and -Python default to empty, which means "find the tool on
# this computer" in the normal install folders. Set either one to an
# exact path.
# Note: user args go after "--" (OS.get_cmdline_user_args), and paths
# are absolute because Godot saves the PNG as given.

$ErrorActionPreference = 'Stop'

function Resolve-Tool([string] $Given, [string[]] $Folders, [string] $Name) {
    if ($Given -ne '') {
        $resolved = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Given)
        if (Test-Path $resolved -PathType Leaf) { return $resolved }
        "FAIL tool not found at $resolved (set -Godot or -Python to fix the path)"
        exit 1
    }
    foreach ($folder in $Folders) {
        $candidate = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($folder)
        if (Test-Path $candidate -PathType Leaf) { return $candidate }
    }
    $found = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) {
        return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($found.Source)
    }
    "FAIL tool $Name not found (set -Godot or -Python to an exact path)"
    exit 1
}

$Godot = Resolve-Tool $Godot @(
    '~/Desktop/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe',
    '~/Desktop/Godot*/Godot*_win64_console.exe',
    "$env:LOCALAPPDATA/Programs/Godot/Godot*_win64_console.exe",
    "$env:ProgramFiles/Godot/Godot*_win64_console.exe"
) 'Godot console'
$Python = Resolve-Tool $Python @(
    'C:/Python314/python.exe',
    "$env:LOCALAPPDATA/Programs/Python/Python*/python.exe",
    "$env:ProgramFiles/Python*/python.exe"
) 'python.exe'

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
$blankText = ''
$blankCode = 1
if ($code -eq 0 -and (Test-Path $outPng)) {
    $probe = Join-Path $logDir 'check_not_blank.py'
    @'
import struct
import sys
import zlib
from pathlib import Path

data = Path(sys.argv[1]).read_bytes()
assert data[:8] == b"\x89PNG\r\n\x1a\n", "not a PNG"
pos = 8
idat = b""
width = height = bit_depth = color_type = None
while pos < len(data):
    size = struct.unpack(">I", data[pos:pos + 4])[0]
    kind = data[pos + 4:pos + 8]
    chunk = data[pos + 8:pos + 8 + size]
    if kind == b"IHDR":
        width, height, bit_depth, color_type = struct.unpack(">IIBB", chunk[:10])
    elif kind == b"IDAT":
        idat += chunk
    elif kind == b"IEND":
        break
    pos += 12 + size
raw = zlib.decompress(idat)
channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[color_type]
bpp = channels * max(1, bit_depth // 8)
stride = width * bpp
previous = bytearray(stride)
colors = set()
index = 0
for y in range(height):
    row = bytearray(raw[index:index + stride])
    index += stride + 1
    filter_type = raw[index - stride - 1]
    for x in range(stride):
        left = row[x - bpp] if x >= bpp else 0
        up = previous[x]
        up_left = previous[x - bpp] if x >= bpp else 0
        if filter_type == 1:
            row[x] = (row[x] + left) & 0xFF
        elif filter_type == 2:
            row[x] = (row[x] + up) & 0xFF
        elif filter_type == 3:
            row[x] = (row[x] + (left + up) // 2) & 0xFF
        elif filter_type == 4:
            pa = abs(up - up_left)
            pb = abs(left - up_left)
            pc = abs((left + up) - up_left)
            pred = left if pa <= pb and pa <= pc else (up if pb <= pc else up_left)
            row[x] = (row[x] + pred) & 0xFF
    previous = row
    for x in range(0, stride, bpp * 4):
        colors.add(tuple(row[x:x + bpp]))
print("colors=%d" % len(colors))
sys.exit(0 if len(colors) >= 20 else 2)
'@ | Set-Content -Path $probe -Encoding UTF8
    $blankOut = & $Python $probe $outPng 2>&1
    $blankCode = $LASTEXITCODE
    $blankText = ($blankOut | Out-String).Trim()
}
$ok = ($code -eq 0) -and (Test-Path $log) -and ((Get-Content $log -Raw) -match 'TEST PASS framing_capture_windowed') -and (Test-Path $outPng) -and ((Get-Item $outPng).Length -gt 0) -and ($blankCode -eq 0)
if (-not $ok) {
    "FAIL windowed_capture exit $code (log: $log)"
    if (Test-Path $log) {
        "  --- last 20 lines of $log ---"
        Get-Content $log -Tail 20 | ForEach-Object { "  $_" }
        "  --- end log tail ---"
    } else {
        "  (no log at $log)"
    }
    if ($blankCode -ne 0 -and $blankText -ne '') {
        "  blank check: $blankText"
    }
    exit 1
}
"PASS windowed_capture ($outPng, $blankText)"
'SLOW CAPTURE PASS'
