# CHANGES

Mapping of all 26 engineering fixes to modified files and verification tests.

| # | Item | Files Modified | Verification |
|---|---|---|---|
| 1 | Voltage divider `33k / 10k` (`VDIV_SCALE=4.3`, `VDIV_TRIM=1.0`) | `include/ev_sentinel/config.h`, `include/ev_sentinel/hal.h`, `src/hal/hal_mock.cpp`, `src/hal/hal_sim.cpp` | `test_detect.cpp`: `"Hardware scaling probes: 4.3x divider (12.00V)..."` |
| 2 | INA219 `0.1 ohm` shunt, `CAL=4096`, `LSB=0.0001 A`, `static_assert` | `include/ev_sentinel/config.h`, `include/ev_sentinel/hal.h`, `src/hal/hal_qnx.cpp` | Compile-time `static_assert`; `test_detect.cpp`: raw `3000` -> `0.300 A` |
| 3 | Updated GPIO pin mapping (`CONTACTOR=17`, `LED=5/6/13`, `BUZZER=22`, `BTN=23/24`) | `include/ev_sentinel/config.h` | Verified in `config.h` & `hal_qnx.cpp` |
| 4 | `EVS_PROFILE_BENCH` CMake option (default OFF) + startup/dashboard display | `CMakeLists.txt`, `include/ev_sentinel/config.h`, `include/ev_sentinel/types.h`, `src/supervisor/main.cpp`, `src/dashboard/main.cpp` | Native default profile test suite; dashboard `active_profile` |
| 5 | `main_bms` seeds SoC from supervisor's first telemetry reply | `src/main_bms/main.cpp` | Verified in `main_bms` startup & `selfcheck.sh` |
| 6 | ADS1115 `860 SPS` (`0xE3`) + OS bit polling in `300 us` steps up to `4 ms` | `src/hal/hal_qnx.cpp` | Needs verification on the Pi |
| 7 | `set_contactor()` 3x retry, `FAULT_ACTUATOR`, `tel.contactor_cmd_ok` | `include/ev_sentinel/types.h`, `include/ev_sentinel/fsm.h`, `src/supervisor/fsm.cpp`, `src/supervisor/main.cpp`, `src/dashboard/main.cpp` | `test_fsm.cpp`: `"FSM Tier 2: ... actuator fault"` |
| 8 | Async-signal-safe `IHal::emergency_open() noexcept`, `sigaction` crash handlers, `atexit`, `watchdog_active` | `include/ev_sentinel/hal.h`, `include/ev_sentinel/types.h`, `src/hal/hal_qnx.cpp`, `src/supervisor/main.cpp`, `src/dashboard/main.cpp` | Compiled & verified watchdog warning log on mock |
| 9 | No silent fallback from `--hal=qnx` (exit code 2 with exact error); `--allow-sim-fallback` + `"SIMULATED"` banner | `include/ev_sentinel/hal.h`, `src/hal/hal_qnx.cpp`, `src/supervisor/main.cpp`, `src/dashboard/main.cpp` | `hal_qnx.cpp` `last_init_error()` + `dashboard` banner |
| 10 | FSM: `FAULT_ISOLATED -> EMERGENCY`, consistent `DEGRADED`, rising-edge veto count | `include/ev_sentinel/fsm.h`, `src/supervisor/fsm.cpp` | `test_fsm.cpp`: `"FSM Tier 2..."` & rising-edge veto check |
| 11 | Range hysteresis (`V_HYST`, `I_HYST`, `T_HYST`) | `include/ev_sentinel/detect.h`, `src/supervisor/detect.cpp` | `test_detect.cpp`: `"Range hysteresis: V_HYST, I_HYST, T_HYST..."` |
| 12 | 1 s windowed `dT/dt` + `ambient + 5 C` gate for thermal runaway | `include/ev_sentinel/detect.h`, `src/supervisor/detect.cpp` | `test_detect.cpp`: Gaussian noise `0.25/0.5 mV` (<0.1% duty) + `1 C/s` ramp |
| 13 | QNX `name_attach` `_IO_CONNECT` / `_IO_BASE.._IO_MAX` / `_PULSE_CODE_UNBLOCK` handling + `static_assert` | `include/ev_sentinel/ipc.h`, `src/common/ipc_qnx.cpp` | Compile-time `static_assert`; QNX runtime needs Pi verification |
| 14 | `PeriodicTimer::wait_next_tick` `EINTR`-only loop, fatal on error, overrun counting | `include/ev_sentinel/ipc.h`, `include/ev_sentinel/types.h`, `src/common/ipc_qnx.cpp`, `src/common/ipc_posix.cpp`, `src/supervisor/main.cpp`, `src/main_bms/main.cpp` | Verified on POSIX timer & fatal exit paths |
| 15 | `IpcClient` closes/resets fd on `MsgSend`/connect failure to avoid stale `coid` | `src/common/ipc_qnx.cpp`, `src/common/ipc_posix.cpp` | Verified on `ipc_posix.cpp` & `ipc_qnx.cpp` |
| 16 | Confirmed `ev_sentinel` never blocks on `main_bms` (`MsgSend` never called from supervisor) | `src/supervisor/main.cpp` | Audited `src/supervisor/main.cpp` (read-only) |
| 17 | Optional single-channel blocking `MsgReceive` | Deferred (current non-blocking poll + pulse timer stays green) | N/A |
| 18 | Respawn `SIGKILL`s lingering `bms_pid`, max once per 2 s, logs old & new PID | `src/supervisor/main.cpp` | Audited `spawn_main_bms()` (read-only) |
| 19 | Lock-free 256x256 SPSC log ring + priority-10 worker thread, `tel.log_drops` | `include/ev_sentinel/logger.h`, `include/ev_sentinel/types.h`, `src/common/logger.cpp`, `src/supervisor/main.cpp` | `test_noalloc.cpp` + `test_suite` |
| 20 | Zero-allocation hot-loop test (`operator new`/`delete` & `malloc`/`free` overrides) | `tests/test_noalloc.cpp`, `CMakeLists.txt`, `Makefile` | `test_noalloc`: 2000 iterations, 0 allocations |
| 21 | Nanosecond `CLOCK_MONOTONIC` jitter/latency + 512-bin p99 histograms | `include/ev_sentinel/ipc.h`, `include/ev_sentinel/types.h`, `src/common/ipc_posix.cpp`, `src/common/ipc_qnx.cpp`, `src/supervisor/main.cpp`, `src/faultctl/main.cpp`, `src/dashboard/main.cpp` | `faultctl report` & `/api/state` |
| 22 | `run_demo.sh` defaults to `--hal=sim` unless `HAL=qnx`, `\|\| true` on `ifconfig`, idempotent cleanup | `scripts/run_demo.sh` | `sh -n` + CR check |
| 23 | `selfcheck.sh` uses `pidin -F '%n' \| grep -x` with `ps` fallback, `sleep 2` for CSV growth | `scripts/selfcheck.sh` | `sh -n` + CR check |
| 24 | `stop.sh` stops `ev_sentinel` first with `SIGTERM`, waits up to 2 s, then `dashboard` & `main_bms` | `scripts/stop.sh` | `sh -n` + CR check |
| 25 | `qnx_startup.sh` uses `/data/evsentinel`, `# VERIFY:` on i2c driver, skips if `/dev/i2c1` exists | `scripts/qnx_startup.sh` | `sh -n` + CR check |
| 26 | `.gitignore` for `build*/`, LF line endings on `scripts/*.sh`, remove `build/` artifacts | `.gitignore`, `scripts/*.sh` | `sh -n` + CR check; `build/` removed |
| 27 | Cap `runaway_confirm_ticks_` at `2 * RUNAWAY_CONFIRM_SAMPLES` | `src/supervisor/detect.cpp` | `test_detect.cpp`: `"Runaway confirm counter cap..."` |
| 28 | Pending `MANUAL_RESET` for 5 s (`reset pending` / `reset applied` logs) | `include/ev_sentinel/fsm.h`, `src/supervisor/fsm.cpp`, `src/supervisor/main.cpp` | `test_fsm.cpp`: `"FSM pending MANUAL_RESET..."` |
| 29 | `faultctl demo` PASS/FAIL assertions, `kill-bms --hold <s>`, `faultctl report` per-fault-type latency | `include/ev_sentinel/types.h`, `src/supervisor/main.cpp`, `src/faultctl/main.cpp`, `demo_script.md` | End-to-end `faultctl demo` & `faultctl report` run |
| 30 | Rate-limited (1/s per sensor) `"sensor spike rejected"` event | `src/supervisor/main.cpp` | Verified in `faultctl demo` Step 2 |
| 31 | Sim HAL reports `watchdog_active=false` and logs `"watchdog simulated"` | `src/hal/hal_sim.cpp` | `test_detect.cpp` (`!sim_hal->enable_watchdog(500)`) |

## Needs Verification on the Pi
- `src/hal/hal_qnx.cpp`: `/dev/i2c1` `DCMD_I2C_SEND` / `DCMD_I2C_SENDRECV` / `DCMD_I2C_SET_BUS_SPEED` ioctl/devctl payload layout on QNX SDP 7.1/8.0.
- `src/hal/hal_qnx.cpp`: ADS1115 `860 SPS` (`0xE3`) OS bit polling timing (< 8 ms total for 3 channels) and INA219 `CAL=4096` current scaling on physical hardware.
- `src/hal/hal_qnx.cpp`: `rpi_gpio` resource manager path (`/dev/gpio/<pin>`) and `/dev/watchdog` keepalive interface.
- `src/common/ipc_qnx.cpp`: `name_attach` / `MsgReceive` `_IO_CONNECT` & `_PULSE_CODE_UNBLOCK` and `timer_create` `SIGEV_PULSE` overrun draining on QNX Neutrino.
- `scripts/qnx_startup.sh`: `i2c-bcm2711` driver invocation flags for the target Raspberry Pi 4 QNX BSP.
