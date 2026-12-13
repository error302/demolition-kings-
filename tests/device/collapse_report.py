"""Summarize complete debug collapse runs. Timing statistics are per window."""
import json
import statistics
import sys
from pathlib import Path


def report(path):
    lines = Path(path).read_text(encoding="utf-8-sig").splitlines()
    if path.endswith(".jsonl"):
        records = [json.loads(line) for line in lines]
        samples = [item["metrics"] for item in records if "metrics" in item]
        complete = records[-1].get("complete", "")
    else:
        samples = [json.loads(line.split("M2_METRICS ")[1]) for line in lines if "M2_METRICS " in line]
        complete = next((line for line in lines if line.startswith("SOAK_COMPLETE ")), "")
    if not samples or not complete or int(complete.split("SOAK_COMPLETE ")[1].split()[0]) != len(samples):
        raise ValueError(f"{path} incomplete or interrupted capture, {len(samples)} windows")
    for row in samples:
        if (row["site"] != "STACK YARD" or row["graphics"] != samples[0]["graphics"]
                or row["retired"] != 37 or row["detached"] != 37 or row["escaped"]
                or row["peak_active"] > 24 or row["pending_end"] or row["active_end"]):
            raise ValueError(f"Failed collapse check {row}")
    print(path, samples[0]["graphics"], len(samples), "windows",
          round(1000 * sum(r["sample_count"] for r in samples) / sum(r["window_ms"] for r in samples), 2), "fps")
    for measure in ["p50_ms", "p95_ms", "p99_ms", "max_ms", "draw_peak", "peak_active"]:
        values = [row[measure] for row in samples]
        print(measure, "median", round(statistics.median(values), 2), "worst", max(values))


if __name__ == "__main__":
    for filename in sys.argv[1:]:
        report(filename)
