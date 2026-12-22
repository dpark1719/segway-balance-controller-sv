# Self-Balancing Segway Controller (SystemVerilog)

SystemVerilog RTL design, self-checking verification suite, and Synopsys Design Compiler synthesis artifacts for a self-balancing Segway controller (ECE 551).

## Modules (`rtl/`)

- `balance_cntrl.sv` — Top-level balance controller combining fixed-point PID and motor mixing.
- `PID.sv` — Fixed-point proportional-integral-derivative balance controller.
- `SegwayMath.sv` — Signed fixed-point saturation, deadzone, and left/right motor torque computation.
- `SPI_main.sv` — SPI master interface for inertial sensor (iNEMO) telemetry reads.
- `Auth_blk.sv` — UART-driven authorization FSM governing rider enable/disable state.
- `UART_rx.sv` / `UART_tx.sv` — Serial transceiver modules.
- `steer_en.sv` / `steer_en_SM.sv` — Load-cell steering enable qualification FSM and timer logic.

## Verification (`tb/`)

- `balance_cntrl_chk_tb.sv` — Vector-checking testbench exercising `balance_cntrl_stim.hex` against `balance_cntrl_resp.hex` (1,500 vectors, including gate-level netlist checks without forcing internal state).
- `steer_en_tb.sv` / `steer_en_normal_tb.sv` — Exhaustive boundary sweeps and 5,000 seeded random inputs verifying steering enable qualification (629,785 checks, fault-injection rejection, and Verilator timer checks).
- `SPI_main_tb.sv` + `SPI_iNEMO1.sv` + `inert_data.hex` — Inertial sensor SPI protocol testbench.
- `Auth_blk_tb.sv` — Authorization FSM state transition and edge-case testbench.

## Synthesis (`syn/`)

- `balance_cntrl.dc` — Synopsys Design Compiler synthesis script.
- `balance_cntrl.vg` — Synthesized gate-level standard-cell netlist.
- `area.rpt`, `timing_max.rpt`, `timing_min.rpt` — Area, setup, and hold timing reports.

## Documentation & Waveforms

- `docs/Auth_blk_FSM.svg` & `docs/Auth_blk_FSM.md` — Authorization state machine diagram and notes.
- `waves/*.do` — QuestaSim/ModelSim waveform setup scripts.
