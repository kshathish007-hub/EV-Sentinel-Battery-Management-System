# EV-Sentinel — Independent Battery Safety Supervisor

EV-Sentinel is a real-time, independent battery safety supervisor designed for **QNX Neutrino (SDP 7.1 / 8.0)** on **Raspberry Pi 4 (`aarch64le`)**, with a native Linux/macOS simulation & mock build (`HAL_MOCK=ON`). When `--hal=qnx` fails to initialize hardware, it reports the exact failing subsystem and exits with code 2 (or falls back to `sim` only when `--allow-sim-fallback` is explicitly passed).

## Architecture

Four separate executables communicate over QNX message passing (`name_attach`/`name_open`/`MsgSend`/`MsgReply` + `SIGEV_PULSE` timer) or POSIX `AF_UNIX` IPC on native builds:

1. **`ev_sentinel`** (Supervisor): `SCHED_FIFO` priority 50, 20 Hz control loop, zero heap allocation in hot loop. Reads INA219 (`0x40`) & ADS1115 (`0x48`) directly via HAL, runs multi-fault detection + SoC estimation + table-driven Safety FSM, measures loop jitter & detection latency, and is the **only** process permitted to drive the fail-safe contactor GPIO.
2. **`main_bms`** (Simulated Main BMS): Normal priority, reads shared telemetry, computes its own SoC, sends 100 ms heartbeats, and requests contactor close/open (subject to supervisor veto).
3. **`faultctl`** (CLI): Injects faults, runs the automated `faultctl demo` sequence, and generates a Markdown evidence report (`faultctl report`).
4. **`dashboard`** (HTTP + TUI): Self-contained C++17 HTTP server (`0.0.0.0:8080`, zero external CDN/internet dependencies) with live HTML5 `<canvas>` charts for V/I/T/SoC, state banner, fault injection & reset buttons, and `--tui` ANSI fallback.

---

## Native Build & Test (`HAL_MOCK=ON`)

```bash
# Build & run all unit tests
./scripts/run_tests.sh
# Or: make all && make test

# Run full 4-process automated smoke demo
make demo-mock

# Run the scripted 8-step demo & generate Devpost evidence report
./build/faultctl demo
./build/faultctl report evsentinel_report.md
```

---

## QNX Neutrino on Raspberry Pi 4 (`aarch64le`) — Step-by-Step

### 1. Flash QNX Image & Configure Network
1. Build or obtain the Raspberry Pi 4 QNX BSP SD card image (SDP 7.1 or 8.0) with `i2c-bcm2711`, `rpi_gpio`, and networking (`io-sock` / `io-pkt`) enabled, and flash it to a microSD card:
   ```bash
   sudo dd if=rpi4-qnx-ifs.img of=/dev/sdX bs=4M status=progress conv=fsync
   ```
2. Boot the Raspberry Pi 4 and verify its IP address on the serial/HDMI console:
   ```sh
   ifconfig
   ```
3. Ensure `sshd` or `qconn` is running, and verify I2C sensors (if attached):
   ```sh
   ls /dev/i2c1
   ```

### 2. Cross-Compile on Host
```sh
sh scripts/build_qnx.sh
```
*(Sources `qnxsdp-env.sh`, configures CMake with `cmake/qnx.toolchain.cmake`, and outputs binaries to `build-qnx/`.)*

### 3. Deploy to Raspberry Pi 4
```sh
sh scripts/deploy.sh <pi-ip> qnxuser
```
*(Copies `ev_sentinel`, `main_bms`, `faultctl`, `dashboard`, `i2cscan`, and all POSIX `sh` scripts to `/data/evsentinel` or `/tmp/evsentinel`.)*

### 4. Run on the Raspberry Pi 4
```sh
ssh qnxuser@<pi-ip>
cd /data/evsentinel

# Optional: scan I2C bus for INA219 (0x40) and ADS1115 (0x48)
sh i2cscan.sh

# Start stack (--hal=qnx automatically falls back to --hal=sim if no sensors are attached)
sh run_demo.sh --hal=qnx
```
Open `http://<pi-ip>:8080` in your browser. In a second SSH session, you can run:
```sh
cd /data/evsentinel
sh selfcheck.sh          # Verify processes, HTTP API, heartbeat < 200ms, CSV growing
./faultctl demo          # Run scripted fault/takeover/isolation demo
./faultctl report        # Save evsentinel_report.md with jitter & latency metrics
sh stop.sh               # Cleanly stop all processes
```

---

## Troubleshooting

- **I2C not found (`/dev/i2c1` missing)**:
  - Ensure `i2c-bcm2711` is started in your QNX startup/IFS (`i2c-bcm2711 -p 0xfe804000 --u1 &`).
  - If running without sensors, `ev_sentinel --hal=qnx` automatically logs a warning and falls back to `--hal=sim` so the demo still runs.
- **Port `8080` already in use**:
  - Run `sh scripts/stop.sh` or pass a different port: `./dashboard --port 8081`.
- **Permissions (`SCHED_FIFO` or `/dev/i2c1` / `/dev/gpio`)**:
  - Run `ev_sentinel` as `root` on QNX for `SCHED_FIFO` priority 50 and hardware device access. On unprivileged Linux hosts, `ev_sentinel` logs a warning and continues at normal priority.
- **Wrong toolchain architecture**:
  - Ensure `qnxsdp-env.sh` is sourced before running `build_qnx.sh`, and verify `cmake/qnx.toolchain.cmake` uses `-Vgcc_ntoaarch64le` (64-bit ARMv8 little-endian for Raspberry Pi 4, not `armle-v7`).
