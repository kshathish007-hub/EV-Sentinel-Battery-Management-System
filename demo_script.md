# EV-Sentinel 5-Minute Live Demo Script

This script matches `faultctl demo` and demonstrates the full safety lifecycle using the 3S Li-ion physics simulation (`--hal=sim`) with no hardware attached.

## Setup (0:00 – 0:30)
Build and launch the 4-process stack (or run `sh scripts/run_demo.sh`):
```bash
make all
./build/ev_sentinel --hal=sim --bms-bin ./build/main_bms &
./build/main_bms &
./build/dashboard --port 8080 &
```
Open `http://localhost:8080` in a browser (or run `./build/dashboard --tui`), then run:
```bash
./build/faultctl demo
```

---

## Automated `faultctl demo` Sequence (with PASS/FAIL checks)

1. **Step 1 — Normal Operation (10 s)**:
   - State is `NORMAL`, contactor `CLOSED`, `SUPERVISED` mode, `main_bms` heartbeat alive.
2. **Step 2 — Voltage Spike (`spike-v`)**:
   - `faultctl` injects a 1.5 V spike; `ev_sentinel` logs a rate-limited (1/s per sensor) `"sensor spike rejected: V_ina219"` event, then clears.
3. **Step 3 — Cross-Sensor Drift (`drift-v`)**:
   - INA219 and ADS1115 divider diverge by 0.75 V -> FSM transitions to `DEGRADED`, then clears back to `NORMAL`.
4. **Step 4 — Thermal Runaway Ramp -> Isolation (`overtemp`)**:
   - `faultctl` injects a 320 W heating ramp and polls every 0.5 s until state is `EMERGENCY` (or `FAULT_ISOLATED`) with contactor `OPEN`.
5. **Step 5 — Clear & Manual Reset**:
   - `faultctl` clears faults, waits for `active_faults == 0`, sends `reset`, and verifies `NORMAL`.
6. **Step 6 — `kill-bms --hold 6` -> AUTONOMOUS Isolation -> Respawn**:
   - `faultctl kill-bms --hold 6` kills `main_bms` and suppresses respawn for 6 s.
   - `ev_sentinel` enters `AUTONOMOUS (BMS LOST)` mode; `faultctl` injects `overcurrent` (28 A) and verifies contactor `OPEN` with `auto=YES`.
   - After the 6 s hold expires, `ev_sentinel` respawns `main_bms` and heartbeat returns.
7. **Step 7 — Final Clear & Reset**:
   - `faultctl` clears faults, waits for `active_faults == 0`, sends `reset`, and verifies `NORMAL` with `main_bms` alive.

## Evidence Report
```bash
./build/faultctl report evsentinel_report.md
```
Generates a Markdown report with active HAL/profile, loop jitter (max & p99), overall & per-fault-type detection latency, `main_bms` loss-to-takeover time, and the event timeline.
