# ASSUMPTIONS

1. **Battery Pack Chemistry & Configuration**: Assumed a 3S Li-ion pack (3 cells in series, 9.0 V minimum cutoff, 12.6 V maximum charge, 5.0 Ah nominal capacity, ~45 mOhm pack internal resistance). All thresholds are centralized in `include/ev_sentinel/config.h`.
2. **Sensor Hardware**:
   - **INA219** at I2C address `0x40` on `/dev/i2c1` for primary pack bus voltage and current (`INA219_SHUNT_OHM = 0.1`, `INA219_CAL = 4096`, `INA219_CURRENT_LSB_A = 0.0001 A/bit`; saturates at ~3.2 A).
   - **ADS1115** 16-bit ADC at I2C address `0x48` on `/dev/i2c1`, configured in single-shot mode at **860 SPS** (`0xE3`) with PGA `+/- 4.096 V` and OS-bit polling (`300 us` steps up to `4 ms`):
     - `A0`: NTC1 (10 kOhm @ 25 C, Beta = 3950, 10 kOhm pull-up to 3.3 V)
     - `A1`: NTC2 (same thermistor curve)
     - `A2`: Independent resistor voltage divider (`33k / 10k`, `VDIV_SCALE = 4.3`, `VDIV_TRIM = 1.0`)
3. **Fail-Safe Contactor & GPIO**:
   - Contactor drive on BCM GPIO 17 is active-HIGH to close; LOW (or unpowered/crashed) opens the contactor. An open fd is retained for async-signal-safe `emergency_open()` in crash handlers.
   - LEDs on BCM GPIO 5 (Green), 6 (Yellow), 13 (Red); Buzzer on GPIO 22; Reset button on GPIO 23 (active-LOW, external pull-up); Optional fault-inject button on GPIO 24.
   - Assumed the QNX Raspberry Pi 4 BSP `rpi_gpio` resource manager exposes `/dev/gpio/<pin>` (marked `// VERIFY:` in `src/hal/hal_qnx.cpp`).
4. **Hardware Watchdog**: Assumed QNX BSP provides `/dev/watchdog` (marked `// VERIFY:` in `src/hal/hal_qnx.cpp`). On Linux/macOS mock builds, `enable_watchdog`/`kick_watchdog` are safe no-ops.
5. **Real-Time Scheduling**: `ev_sentinel` requests `SCHED_FIFO` priority 50. On unprivileged Linux hosts without `CAP_SYS_NICE`, it logs a warning and continues so `demo-mock` can run without `sudo`.
6. **QNX vs POSIX IPC**: On QNX (`__QNXNTO__`), IPC uses `name_attach`, `name_open`, `MsgSend`, `MsgReceive`, `MsgReply`, and a `SIGEV_PULSE` timer. On native Linux/macOS (`HAL_MOCK=ON`), `src/common/ipc_posix.cpp` provides an equivalent multi-process `AF_UNIX` datagram + `CLOCK_MONOTONIC` timer implementation.
7. **Zero Dynamic Allocation in Hot Loop**: All telemetry, event ring buffers, sliding-window arrays, and IPC payloads in `ev_sentinel`'s 20 Hz loop use fixed-size `std::array` and POD structs.
8. **Vendored Single-Header Dependencies**: `third_party/doctest.h` and `third_party/httplib.h` are self-contained C++17 single-header implementations included in the repo for offline, zero-dependency builds on both Linux/macOS and QNX.
