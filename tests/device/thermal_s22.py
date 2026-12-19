"""Collect real Android Stack Yard replays in the separate QA app. Never sends taps."""
import json, re, subprocess, time, sys
from pathlib import Path

APP = "com.error302.demolitionking.profile"
ADB = Path.home() / "AppData/Local/Android/Sdk/platform-tools/adb.exe"
OUT = Path(__file__).resolve().parents[2] / "build/m7/soak"
OUT.mkdir(exist_ok=True, parents=True)
SERIAL = sys.argv[1]
PORT = sys.argv[2]


def shell(*args):
    return subprocess.check_output([str(ADB), "-P", PORT, "-s", SERIAL, "shell", *args],
                                   text=True, errors="replace", timeout=12).strip()


def health():
    battery = shell("dumpsys battery | grep -E '^  (level|temperature|USB powered):'")
    status = shell("dumpsys thermalservice | grep '^Thermal Status:'")
    return dict(status=int(status.split(":")[1]), battery=int(re.search(r"level: (\d+)", battery)[1]),
                temp=int(re.search(r"temperature: (\d+)", battery)[1])/10,
                usb="USB powered: true" in battery, at=time.time())


def run(mode):
    out = OUT / (time.strftime("%Y%m%d-%H%M%S") + "-"+str(mode)+".jsonl")
    def emit(**record):
        with out.open("a") as f:
            f.write(json.dumps(record)+"\n")
        if "metrics" not in record:
            print(json.dumps(record),flush=True)
    for _ in range(41):
        sample = health()
        if sample["status"] < 3 and sample["temp"] < 40:
            break
        emit(cooling=sample)
        time.sleep(15)
    else:
        raise RuntimeError("No cool baseline")
    if "mWakefulness=Awake" not in shell("dumpsys power | grep mWakefulness="):
        raise RuntimeError("S22 asleep")
    emit(start=sample, preset=mode)
    shell("am","force-stop",APP)
    shell(f"run-as {APP} sh -c 'mkdir -p files && echo {mode} > files/profile.txt'")
    shell("am","start","-W","-n",APP+"/com.godot.game.GodotAppLauncher")
    time.sleep(4)
    pid = shell("pidof",APP)
    previous = set()
    start = time.monotonic()
    while time.monotonic() - start < 1260:
        logs = shell(f"logcat -d --pid={int(pid)} -s godot | grep -E 'SOAK_|M2_METRICS|SCRIPT ERROR' | tail -40 || true")
        for line in logs.splitlines():
            if line in previous:
                continue
            previous.add(line)
            if "M2_METRICS " in line:
                emit(metrics=json.loads(line.split("M2_METRICS ")[1]))
            elif "SOAK_COMPLETE " in line:
                emit(complete=line, end=health())
                return True
            elif any(x in line for x in ["SOAK_FAILED","SOAK_ABORT","SCRIPT ERROR"]):
                emit(error=line)
                return False
            elif "SOAK_" in line:
                emit(event=line)
        h = health()
        if h["status"] >= 3 or h["temp"] >= 43:
            emit(thermal_stop=h)
            return False
        if APP not in shell("dumpsys window | grep mCurrentFocus"):
            emit(error="lost foreground")
            return False
        shell("run-as",APP,"touch","files/heartbeat")
        mem = shell("dumpsys meminfo "+APP+" | grep 'TOTAL PSS:' || true")
        pss = re.search(r"TOTAL PSS:\s+(\d+)", mem)
        emit(sample=h, pss_kb=int(pss[1]) if pss else None)
        time.sleep(10)
    return False


for quality in map(int,sys.argv[3:]):
    try:
        if not run(quality):
            sys.exit(1)
    finally:
        try:
            shell("am","force-stop",APP)
        except (subprocess.SubprocessError, OSError) as exc:
            print("QA app unreachable, device watchdog remains active", exc, file=sys.stderr)
