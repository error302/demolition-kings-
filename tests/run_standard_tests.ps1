param(
    [string] $Godot = 'C:/Users/user/Desktop/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe',
    [string] $Python = 'C:/Python314/python.exe',
    [int] $TestTimeoutSeconds = 600,
    [int] $Jobs = 3,
    [string] $WorkerTests = ''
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
# Time limit: each test runs with WaitForExit($TestTimeoutSeconds).
# On timeout the runner kills only that test's own process tree (its
# cmd.exe and the Godot process under it). Tests in other workers
# are not touched, so one hanging test cannot block or kill the run.
#
# Parallel: the runner starts itself as worker processes
# (-WorkerTests). Each worker runs its share one test at a time. Up
# to $Jobs workers run at the same time. Each fixture uses its own
# save file, so parallel runs do not fight over one save. Set
# -Jobs 1 for one test at a time.
#
# After the Godot tests, tests/check_loop_seams.py checks every
# sound loop for a click or silence at the seam (where the end joins
# the start). A -Python parameter sets the python.exe path.
#
# Guard: every .gd test file in tests/ must be in the list above.
# The guard runs first. If a test is not listed, the run fails at
# once, before any long test starts, so a new test cannot be
# forgotten part-way through a run the way framing_capture was.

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

# Guard: every .gd test file in tests/ must be listed above. This runs
# first and stops the run at once, before any long test starts.
$onDisk = @(Get-ChildItem -Path 'tests' -Filter '*.gd' -File | ForEach-Object { $_.BaseName })
$unlisted = @($onDisk | Where-Object { $_ -notin $tests } | Sort-Object)
if ($unlisted) {
    foreach ($missing in $unlisted) {
        "FAIL unlisted test $missing (add it to `$tests in tests/run_standard_tests.ps1)"
    }
    "STANDARD TESTS FAIL: unlisted test $($unlisted -join '; ')"
    exit 1
}
"PASS test list check ($($onDisk.Count) test files in tests/)"

# Kill one test's process tree only: cmd.exe and every process under
# it. Nothing outside that tree is touched.
function Stop-TestTree([int] $RootId) {
    $tree = @($RootId)
    $grew = $true
    while ($grew) {
        $grew = $false
        foreach ($parent in @($tree)) {
            Get-CimInstance Win32_Process -Filter "ParentProcessId = $parent" -ErrorAction SilentlyContinue |
                ForEach-Object {
                    if ($_.ProcessId -notin $tree) {
                        $tree += [int]$_.ProcessId
                        $grew = $true
                    }
                }
        }
    }
    # Children first, the root last.
    for ($i = $tree.Count - 1; $i -ge 0; $i--) {
        try { Stop-Process -Id $tree[$i] -Force -ErrorAction Stop } catch { }
    }
}

# Run one command through cmd.exe, log all output to $Log, wait with
# the time limit. Returns $true if it finished in time. $Code is the
# exit code, or $null on timeout.
function Invoke-Logged([string] $CmdLine, [string] $Log, [int] $TimeoutSeconds, [ref] $Code) {
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = 'cmd.exe'
    $startInfo.Arguments = '/c "' + $CmdLine + '"'
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($startInfo)
    $finished = $proc.WaitForExit($TimeoutSeconds * 1000)
    if (-not $finished) {
        Stop-TestTree $proc.Id
        $null = $proc.WaitForExit()
        $Code.Value = $null
        return $false
    }
    try { $Code.Value = $proc.ExitCode } catch { $Code.Value = $null }
    return $true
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
        $code = $null
        $finished = Invoke-Logged $cmdLine $log $TestTimeoutSeconds ([ref]$code)
        $timedOut = -not $finished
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
        '-Jobs', '1', '-WorkerTests', ($share -join ','))
    $proc = Start-Process -FilePath 'powershell.exe' -ArgumentList $wargs -RedirectStandardOutput $wlog -RedirectStandardError "$wlog.err" -PassThru -WindowStyle Hidden
    $workerProcs += $proc
    "RUN worker $index tests: $($share -join ', ')"
}
foreach ($proc in $workerProcs) {
    $proc.WaitForExit()
}
# Print worker output in share order, then collect failures from the
# marker files each worker wrote.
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
$seamCode = $null
$seamDone = Invoke-Logged $seamCmd $seamLog $TestTimeoutSeconds ([ref]$seamCode)
if (-not $seamDone) { $seamCode = 'timeout' }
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
