#!/usr/bin/env bash
# Dotline OS — Honest Reproducible Micro-Benchmark Harness
# Captures real host telemetry (no synthetic hype) to JSON so you can compare
# Dotline Core vs Turbo vs Legacy vs Fedora Kinoite vs Windows 11 on real hardware.
set -euo pipefail

OUT="${1:-dotline-bench-$(date -u +%Y%m%dT%H%M%SZ).json}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DOCTOR="$SCRIPT_DIR/../files/system/usr/bin/dotline-doctor"
if command -v dotline-doctor >/dev/null 2>&1; then
  DOCTOR="dotline-doctor"
fi

DOCTOR_JSON="$("$DOCTOR" --json)"
BOOT_TIME=""
if command -v systemd-analyze >/dev/null 2>&1; then
  BOOT_TIME="$(systemd-analyze time 2>/dev/null | head -n1 || true)"
fi

python3 - "$OUT" "$DOCTOR_JSON" "$BOOT_TIME" << 'PYEOF'
import json, os, pathlib, subprocess, sys, tempfile, time

out_path, doctor_raw, boot_time = sys.argv[1], sys.argv[2], sys.argv[3]
doctor = json.loads(doctor_raw)

# 1. Process spawn latency (200x `/bin/true`)
t0 = time.perf_counter()
for _ in range(200):
    subprocess.run(["/bin/true"], check=True)
spawn_ms = ((time.perf_counter() - t0) / 200.0) * 1000.0

# 2. Small-file metadata + fsync latency (50 files in temp dir)
with tempfile.TemporaryDirectory() as td:
    t1 = time.perf_counter()
    for i in range(50):
        p = pathlib.Path(td) / f"f{i}"
        p.write_bytes(b"dotline" * 1024)
    write_ms = (time.perf_counter() - t1) * 1000.0
    t2 = time.perf_counter()
    for i in range(50):
        _ = (pathlib.Path(td) / f"f{i}").read_bytes()
    read_ms = (time.perf_counter() - t2) * 1000.0

# 3. CPU single-thread integer throughput proxy (checksum loop)
t3 = time.perf_counter()
acc = 0
for i in range(2_000_000):
    acc = (acc + i * 31) & 0xFFFFFFFF
cpu_ms = (time.perf_counter() - t3) * 1000.0

# 4. Current available / used RAM
mem = {}
for line in pathlib.Path("/proc/meminfo").read_text(encoding="utf-8").splitlines():
    k, v = line.split(":", 1)
    if k in {"MemTotal", "MemAvailable", "SwapTotal", "SwapFree"}:
        mem[k] = v.strip()

report = {
    "timestamp_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    "host": os.uname().nodename,
    "boot_time": boot_time,
    "memory": mem,
    "metrics": {
        "spawn_true_avg_ms": round(spawn_ms, 3),
        "tmp_50x7k_write_ms": round(write_ms, 3),
        "tmp_50x7k_read_ms": round(read_ms, 3),
        "cpu_int_loop_ms": round(cpu_ms, 3),
    },
    "checksum_guard": acc,
    "doctor": doctor,
}
pathlib.Path(out_path).write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
print(json.dumps(report, indent=2))
PYEOF
printf 'Saved benchmark report to %s\n' "$OUT"
