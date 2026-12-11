param(
    [string] $Godot = 'C:/Users/user/Desktop/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe',
    [string] $Python = 'C:/Python314/python.exe',
    [int] $TestTimeoutSeconds = 600,
    [int] $Jobs = 3,
    [string] $WorkerTests = '',
    [string] $WorkerLog = ''
)

# The standard desktop test run. Every test runs headless in its own
# process and the run does not stop at the first failure. A test
# passes only if it exits 0, finishes inside the time limit, and its
# log holds one exact verdict line:
#   TEST PASS <fixture> checks=<n> failures=0 ...
# Each fixture prints that line itself, with its own exact counts.
# campaign also prints contracts=<n> three_star=<n>; the runner checks
# three_star equals contracts. framing also prints sites=<n>/<total>.
# Logs go to build/standard-tests/. On failure the runner prints the
# last 20 lines of the test log.
#
# Time limit: each test runs with a timer. If the test does not
# finish within $TestTimeoutSeconds, the timer kills its Godot
# process and the test counts as a failure, so one hanging test
# cannot block the whole run.
#
# Parallel: the runner starts itself as worker processes (-WorkerTests).
# Each worker runs its share of tests one at a time. Up to $Jobs
# workers run at the same time. Each fixture uses its own save file,
# so parallel runs do not fight over one save. Set -Jobs 1 for one
# test at a time.
#
# After the Godot tests, tests/check_loop_seams.py checks every sound
# loop for a click or silence at the seam (where the end joins the
# start). A -Python parameter sets the python.exe path.
#
# Guard: every .gd test file in tests/ must be in the list below.
# A new test that is not added to the list fails the run, so a new
# test cannot be forgotten, the way framing_capture was.

$ErrorActionPreference = 'Stop'

$tests = @(
    'validate_contract_content',
    'framing_capture',
    'contract_campaign_smoke',
    'first_swing_smoke',
    'm2_sites_smoke',
    'structure_graph_smoke',
    'm3_contract_smoke',
    'landscape_gesture_smoke',
    'pendulum_comparison',
    'pendulum_ccd_smoke',
    'contract_field_failures_smoke',
    'menu_flow_smoke',
    'final_contracts_smoke',
    'portrait_contract_controls_smoke'
)

# Extra command line args per test.
$extraArgs = @{
    'framing_capture' = @('--', '--all-sites')
    'portrait_contract_controls_smoke' = @('--', '--finale')
}

$logDir = 'build/standard-tests'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
if ($Jobs -lt 1) { $Jobs = 1 }

# Kill every Godot process started after $since. Used only on
# timeout, inside one worker at a time.
function Stop-GodotSince([datetime] $Since) {
    Get-Process -Name 'Godot_v4.7.2-stable_win64_console' -ErrorAction SilentlyContinue |
        Where-Object { $_.StartTime -ge $Since } |
        ForEach-Object { try { Stop-Process -Id $_.Id -Force } catch { } }
}

function Test-Verdict([string] $Test, [string] $Log, $Code, [bool] $TimedOut) {
    if ($TimedOut -or $null -eq $Code) { return $false }
    if ($Code -ne 0) { return $false }
    if (-not (Test-Path $Log)) { return $false }
    $text = Get-Content $Log -Raw
    $pattern = 'TEST PASS ' + [regex]::Escape($Test) + ' checks=\d+ failures=0\b'
    $m = [regex]::Match($text, $pattern)
    if (-not $m.Success) { return $false }
    # Extra exact counts may follow on the same line. Search the
    # rest of that line, not just the matched prefix.
    $rest = $text.Substring($m.Index)
    $nl = $rest.IndexOf("`n")
    if ($nl -ge 0) { $rest = $rest.Substring(0, $nl) }
    if ($Test -eq 'contract_campaign_smoke') {
        $mm = [regex]::Match($rest, 'contracts=(\d+) three_star=(\d+)')
        if (-not $mm.Success) { return $false }
        if ([int]$mm.Groups[1].Value -ne [int]$mm.Groups[2].Value) { return $false }
    }
    if ($Test -eq 'framing_capture') {
        $mm = [regex]::Match($rest, 'sites=(\d+)/(\d+)')
        if (-not $mm.Success) { return $false }
        if ([int]$mm.Groups[1].Value -ne [int]$mm.Groups[2].Value) { return $false }
    }
    return $true
}

function Show-FailureTail([string] $Log) {
    if (-not (Test-Path $Log)) {
        "  (no log at $Log)"
        return
    }
    "  --- last 20 lines of $Log ---"
    Get-Content $Log -Tail 20 | ForEach-Object { "  $_" }
    "  --- end log tail ---"
}

# ---- Worker mode: run a fixed share of tests, one at a time. ----
if ($WorkerTests -ne '') {
    $share = @($WorkerTests -split ',' | Where-Object { $_ -ne '' })
    $workerFailed = @()
    foreach ($test in $share) {
        $log = "$logDir/$test.log"
        "RUN $test"
        $arguments = @('--headless', '--path', '.', '--script', "res://tests/$test.gd")
        if ($extraArgs.ContainsKey($test)) {
            $arguments += $extraArgs[$test]
        }
        $quoted = ($arguments | ForEach-Object { '"' + $_ + '"' }) -join ' '
        $cmdLine = '"' + $Godot + '" ' + $quoted + ' > "' + $log + '" 2>&1'
        $t0 = Get-Date
        $timer = New-Object System.Timers.Timer
        $timer.Interval = $TestTimeoutSeconds * 1000
        $timer.AutoReset = $false
        $timer.add_Elapsed({ Stop-GodotSince $t0 })
        $timer.Start()
        & cmd.exe /c $cmdLine | Out-Null
        $code = $LASTEXITCODE
        $elapsed = ((Get-Date) - $t0).TotalSeconds
        $timer.Stop()
        $timer.Dispose()
        $timedOut = $elapsed -ge $TestTimeoutSeconds
        $ok = Test-Verdict $test $log $code $timedOut
        if (-not $ok) {
            $shown = if ($timedOut) { 'timeout' } else { $code }
            $workerFailed += "$test exit $shown"
            "FAIL $test exit $shown (log: $log)"
            Show-FailureTail $log
        } else {
            "PASS $test"
        }
    }
    # Always write a marker so the main runner can tell this worker
    # finished, even if it wrote nothing else.
    $resultFile = "$logDir/worker-result-$PID.txt"
    if ($workerFailed) {
        Set-Content -Path $resultFile -Value ($workerFailed -join '; ')
    } else {
        Set-Content -Path $resultFile -Value 'OK'
    }
    if ($workerFailed) { exit 1 }
    exit 0
}

# ---- Main mode ----
$failed = @()

# Guard: find every .gd test file in tests/ and fail for each one
# that is not in the list above.
$onDisk = @(Get-ChildItem -Path 'tests' -Filter '*.gd' -File | ForEach-Object { $_.BaseName })
$listed = @($tests)
$unlisted = @($onDisk | Where-Object { $_ -notin $listed } | Sort-Object)
if ($unlisted) {
    foreach ($missing in $unlisted) {
        $failed += "unlisted test $missing"
        "FAIL unlisted test $missing (add it to `$tests in tests/run_standard_tests.ps1)"
    }
} else {
    "PASS test list check ($($onDisk.Count) test files in tests/)"
}

# Split the list into $Jobs round-robin shares. The slowest test
# (campaign) goes first in share 1, so the run finishes sooner.
$shares = @()
for ($i = 0; $i -lt $Jobs; $i++) { $shares += ,@() }
for ($i = 0; $i -lt $tests.Count; $i++) {
    $shares[$i % $Jobs] += $tests[$i]
}
# Drop empty shares (Jobs > tests).
$shares = @($shares | Where-Object { $_.Count -gt 0 })

$workerProcs = @()
$workerLogs = @()
$index = 0
foreach ($share in $shares) {
    $index++
    $wlog = "$logDir/worker-$index.log"
    $workerLogs += $wlog
    $scriptPath = Join-Path $PSScriptRoot 'run_standard_tests.ps1'
    $wargs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$scriptPath`"",
        '-Godot', "`"$Godot`"", '-Python', "`"$Python`"", '-TestTimeoutSeconds', "$TestTimeoutSeconds",
        '-Jobs', '1', '-WorkerTests', ($share -join ','), '-WorkerLog', "`"$wlog`"")
    $proc = Start-Process -FilePath 'powershell.exe' -ArgumentList $wargs -RedirectStandardOutput $wlog -RedirectStandardError "$wlog.err" -PassThru -WindowStyle Hidden
    $workerProcs += $proc
    "RUN worker $index tests: $($share -join ', ')"
}
foreach ($proc in $workerProcs) {
    $proc.WaitForExit()
}
# Print worker output in share order, then collect failures.
foreach ($wlog in $workerLogs) {
    if (Test-Path $wlog) {
        Get-Content $wlog | ForEach-Object { $_ }
    }
}
foreach ($proc in $workerProcs) {
    $rf = "$logDir/worker-result-$($proc.Id).txt"
    if (Test-Path $rf) {
        $content = (Get-Content $rf -Raw).Trim()
        if ($content -ne 'OK' -and $content -ne '') {
            $failed += $content.Split(';') | ForEach-Object { $_.Trim() }
        }
        Remove-Item $rf -ErrorAction SilentlyContinue
    } elseif ($proc.ExitCode -ne 0) {
        $failed += "worker $($proc.Id) exit $($proc.ExitCode)"
    }
}

# Check every sound loop for a click or silence at the seam.
$seamLog = "$logDir/check_loop_seams.log"
"RUN check_loop_seams (python)"
$seamCmd = '"' + $Python + '" "tests/check_loop_seams.py" > "' + $seamLog + '" 2>&1'
& cmd.exe /c $seamCmd | Out-Null
$seamCode = $LASTEXITCODE
if ($seamCode -ne 0) {
    $failed += "check_loop_seams exit $seamCode"
    "FAIL check_loop_seams exit $seamCode (log: $seamLog)"
    Show-FailureTail $seamLog
} else {
    "PASS check_loop_seams"
}

if ($failed) {
    "STANDARD TESTS FAIL: $($failed -join '; ')"
    exit 1
}
'STANDARD TESTS PASS'
