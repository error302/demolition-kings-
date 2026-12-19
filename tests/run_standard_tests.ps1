param(
    [string] $Godot = '',
    [string] $Python = '',
    [int] $TestTimeoutSeconds = 600,
    [int] $Jobs = 3,
    [string] $WorkerTests = '',
    [switch] $SelfCheck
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
# The guard runs first and also checks the other way: every listed
# name must have its file, and no name may appear twice. A mismatch
# fails the run at once, before any long test starts.
#
# A test passes only with its exact check count. The $expectedChecks
# map below holds the count from each test's TEST PASS line. If a
# loop in a test later runs fewer checks, the count drops and the
# run fails instead of passing quietly. When you add checks to a
# test on purpose, update its count here.
#
# Split by time: each run saves how long every test took in
# build/standard-tests/timings.json. The next run sorts the list
# longest first and gives tests out one by one to the worker that
# frees first, so the slowest worker does not decide the total wait.
# The printed "RUN worker" lines show the final shares.
#
# Tools: -Godot and -Python default to empty. An empty value means
# "find it on this computer": the normal install folders, then PATH
# (the list of folders Windows searches for a command). Set either
# parameter to use an exact path.

$ErrorActionPreference = 'Stop'

$tests = @(
    'validate_contract_content',
    'framing_capture',
    'contract_campaign_smoke',
    'first_swing_smoke',
    'excavator_smoke',
    'bulldozer_smoke',
    'economy_smoke',
    'display_smoke',
    'm2_sites_smoke',
    'structure_graph_smoke',
    'm3_contract_smoke',
    'landscape_gesture_smoke',
    'pendulum_comparison',
    'pendulum_ccd_smoke',
    'contract_field_failures_smoke',
    'menu_flow_smoke',
    'bonus_smoke',
    'final_contracts_smoke',
    'portrait_contract_controls_smoke',
    'juice_tiers_smoke',
    'mark_smoke',
    'daily_smoke',
    'yard_smoke',
    'sandbox_smoke',
    'tnt_smoke',
    'combo_smoke'
)

# Exact check count each test must print in its TEST PASS line.
$expectedChecks = @{
    'validate_contract_content' = 1630
    'framing_capture' = 66
    'contract_campaign_smoke' = 30
    'first_swing_smoke' = 13
    'excavator_smoke' = 69
    'bulldozer_smoke' = 22
    'economy_smoke' = 140
    'display_smoke' = 16
    'm2_sites_smoke' = 87
    'structure_graph_smoke' = 4
    'm3_contract_smoke' = 45
    'landscape_gesture_smoke' = 16
    'pendulum_comparison' = 10
    'pendulum_ccd_smoke' = 120
    'contract_field_failures_smoke' = 3
    'menu_flow_smoke' = 54
    'bonus_smoke' = 24
    'final_contracts_smoke' = 34
    'portrait_contract_controls_smoke' = 6
    'juice_tiers_smoke' = 50
    'mark_smoke' = 30
    'daily_smoke' = 21
    'yard_smoke' = 17
    'sandbox_smoke' = 18
    'tnt_smoke' = 17
    'combo_smoke' = 12
}

# Extra command line args per test.
$extraArgs = @{
    'framing_capture' = @('--', '--all-sites')
    'portrait_contract_controls_smoke' = @('--', '--finale')
}

$logDir = 'build/standard-tests'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
if ($Jobs -lt 1) { $Jobs = 1 }

# Find the tools when no exact path was given. A given path must
# exist. The search order is the normal install folders, then PATH.
function Resolve-Tool([string] $Given, [string[]] $Folders, [string] $Name) {
    if ($Given -ne '') {
        $resolved = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Given)
        if (Test-Path $resolved -PathType Leaf) { return $resolved }
        "FAIL tool not found at $resolved (set -Godot or -Python to fix the path)"
        "STANDARD TESTS FAIL: $Name not found"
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
    "STANDARD TESTS FAIL: $Name not found"
    exit 1
}

if ($true) {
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
}

# Guard: the list and the files on disk must match exactly. This runs
        # once, in the main process only, first (workers skip it), and stops
        # the run at once on any mismatch, before any long test starts.
if ($WorkerTests -eq '') {
    $onDisk = @(Get-ChildItem -Path 'tests' -Filter '*.gd' -File | ForEach-Object { $_.BaseName })
    $problems = @()
    foreach ($name in $onDisk) {
        if ($name -notin $tests) {
            $problems += "unlisted test $name"
            "FAIL unlisted test $name (add it to `$tests, `$expectedChecks, and print 'TEST PASS $name checks=<n> failures=0')"
        }
    }
    foreach ($name in $tests) {
        if ($name -notin $onDisk) {
            $problems += "listed test has no file $name"
            "FAIL listed test $name has no file tests/$name.gd (rename the file or fix `$tests)"
        }
    }
    $seen = @{}
    foreach ($name in $tests) {
        if ($seen.ContainsKey($name)) {
            $problems += "test listed twice $name"
            "FAIL test $name is listed twice in `$tests (remove one entry)"
        }
        $seen[$name] = $true
    }
    if ($problems) {
        "STANDARD TESTS FAIL: $($problems -join '; ')"
        exit 1
    }
    "PASS test list check ($($onDisk.Count) test files in tests/)"
}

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
    $pattern = 'TEST PASS ' + [regex]::Escape($Test) + ' checks=(\d+) failures=0\b'
    $m = [regex]::Match($text, $pattern)
    if (-not $m.Success) { return $false }
    if ($expectedChecks.ContainsKey($Test)) {
        if ([int]$m.Groups[1].Value -ne $expectedChecks[$Test]) { return $false }
    }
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
    $durations = @{}
    foreach ($test in $share) {
        $log = "$logDir/$test.log"
        $t0 = Get-Date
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
        $timing = [math]::Round(((Get-Date) - $t0).TotalSeconds, 2)
        $durations[$test] = $timing
        $ok = Test-Verdict $test $log $code $timedOut
        if (-not $ok) {
            $shown = if ($timedOut) { 'timeout' } else { $code }
            $workerFailed += "$test exit $shown"
            "FAIL $test exit $shown ${timing}s (log: $log)"
            Show-FailureTail $log
        } else {
            "PASS $test ${timing}s"
        }
    }
    # Save how long each test took, so the next run can split the
    # work by time. A missing or out-of-date file just means the
    # split falls back to list order.
    $timingFile = "$logDir/worker-timings-$PID.json"
    $durations | ConvertTo-Json -Compress | Set-Content -Path $timingFile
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
if ($SelfCheck) {
    $selfFailed = @()
    $shortLog = "$logDir/selfcheck-short-timeout.log"
    $longLog = "$logDir/selfcheck-long-timeout.log"
    $fast = Start-Process powershell.exe -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"",
        '-Jobs', '1', '-TestTimeoutSeconds', '120', '-WorkerTests', 'validate_contract_content'
    ) -RedirectStandardOutput $shortLog -RedirectStandardError "$shortLog.err" -PassThru -WindowStyle Hidden
    $slow = Start-Process powershell.exe -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"",
        '-Jobs', '1', '-TestTimeoutSeconds', '3', '-WorkerTests', 'framing_capture'
    ) -RedirectStandardOutput $longLog -RedirectStandardError "$longLog.err" -PassThru -WindowStyle Hidden
    $fast.WaitForExit()
    $slow.WaitForExit()
    $fastText = if (Test-Path $shortLog) { Get-Content $shortLog -Raw } else { '' }
    $slowText = if (Test-Path $longLog) { Get-Content $longLog -Raw } else { '' }
    if ($fastText -notmatch 'PASS validate_contract_content') {
        $selfFailed += 'fast test did not pass'
        "FAIL self-check fast test (log: $shortLog)"
    }
    if ($slowText -notmatch 'FAIL framing_capture exit timeout') {
        $selfFailed += 'slow test did not time out'
        "FAIL self-check slow test did not time out (log: $longLog)"
    }
    $leftRunning = @(Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue)
    if ($leftRunning.Count -gt 0) {
        $selfFailed += 'Godot process left running'
        "FAIL self-check Godot process left running"
    }
    if ($selfFailed) {
        "RUNNER SELF-CHECK FAIL: $($selfFailed -join '; ')"
        exit 1
    }
    'RUNNER SELF-CHECK PASS'
    exit 0
}

$failed = @()


# Split the work by time. Read the last run's timings, sort the list
# longest first, then give each test to the worker with the smallest
# total time so far (ties go to the next worker in turn). The first
# run (no timings file yet) uses list order, which still puts the
# slow campaign test first.
$known = @{}
$timingsFile = "$logDir/timings.json"
if (Test-Path $timingsFile) {
    try {
        $rawTimes = Get-Content $timingsFile -Raw | ConvertFrom-Json
        foreach ($prop in $rawTimes.PSObject.Properties) {
            $known[$prop.Name] = [double]$prop.Value
        }
    } catch {
        $known = @{}
    }
}
$ordered = @($tests | Sort-Object -Descending { if ($known.ContainsKey($_)) { $known[$_] } else { 0.0 } })
$shares = @()
for ($i = 0; $i -lt $Jobs; $i++) { $shares += ,@() }
$load = New-Object 'double[]' $Jobs
$cursor = 0
foreach ($name in $ordered) {
    $pick = $cursor % $Jobs
    for ($i = 0; $i -lt $Jobs; $i++) {
        $tryIdx = ($cursor + $i) % $Jobs
        if ($load[$tryIdx] -lt $load[$pick]) { $pick = $tryIdx }
    }
    $shares[$pick] += $name
    $cursor = ($pick + 1) % $Jobs
    if ($known.ContainsKey($name)) { $load[$pick] += $known[$name] }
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
$merged = @{}
foreach ($proc in $workerProcs) {
    $tf = "$logDir/worker-timings-$($proc.Id).json"
    if (Test-Path $tf) {
        try {
            $rawTimes = Get-Content $tf -Raw | ConvertFrom-Json
            foreach ($prop in $rawTimes.PSObject.Properties) {
                $merged[$prop.Name] = [double]$prop.Value
            }
        } catch { }
        Remove-Item $tf -ErrorAction SilentlyContinue
    }
}
if ($merged.Count -gt 0) {
    $merged | ConvertTo-Json -Compress | Set-Content -Path $timingsFile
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


