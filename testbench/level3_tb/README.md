# Level 3 UVM Testbench

System-level testbench around `top`, written in UVM (IEEE 1800.2-2020, release 3.1).

## Simulators

| Simulator | Status | UVM |
| --- | --- | --- |
| Verilator 5.051+ | Supported and tested; the default | Accellera `uvm-core`, fetched by `make uvm-core`, compiled with `+define+UVM_NO_DPI` |
| Xcelium, Questa, VCS | Optional, for anyone with a license; `SIM=xcelium\|questa\|vcs` | The copy of UVM 2020-3.1 that ships with the simulator |

Everything needed for the Verilator flow is open source. The testbench avoids the parts of UVM that need its C library (`uvm_hdl` backdoor, regex paths, most `+UVM_*` options), so the same code runs on all four.

## Running

Programs come from `make isa`: each `build/isa/<test>/` holds an `instr.mem` and a `data.mem`.

```sh
make isa                                  # once; builds the riscv-tests images
make spike l3-spike                       # once; builds Spike, writes build/isa/*/spike.trace
make l3                                   # riscv_test_isa on build/isa/add, Verilator
make l3 PROG=build/isa/lw
make l3-isa                               # every image in build/isa, then passed/failed counts
make l3 SIM=xcelium                       # or questa, vcs
```

`make l3` builds first. A Verilator build takes about a minute and is skipped when nothing has changed.

Each run writes `build/l3/<sim>/<test>/<program>/sim.log` and prints `PASS` or `FAIL`. A run passes only if the simulator exits 0 **and** the log contains `TEST PASSED`. The log check is needed because a `UVM_FATAL` ends the run with a plain `$finish`, which exits 0.

To run on a machine without a RISC-V compiler or Spike, copy `build/isa/` (with the traces) over from one that has them.

## Checking against Spike

[Spike](https://github.com/riscv-software-src/riscv-isa-sim), the reference RISC-V simulator, runs each program before the simulation (`scripts/run_spike.sh`, with our memory map and `spike/core.dts`). `scripts/spike_trace.py` turns its commit log into `spike.trace`, one line per retired instruction. During the run, `rv_scoreboard` compares every instruction the core retires with the next line: PC, instruction word, register write, and store or load. The first mismatch is reported with the DUT and Spike versions and the instruction before it, and checking stops there.

`run_l3.sh` passes `+spike_trace=` when a program has a `spike.trace`. Without one the run checks only the verdict, and the log says `Spike check off`.

`make spike` builds Spike at a pinned commit with one change: its boot ROM moves from `0x1000` to `0x2000_0000`, out of our instruction memory.

## Tests

| Test | What it does |
| --- | --- |
| `riscv_test_isa` | Runs one riscv-tests image until it stores its verdict to I/O register 0 (`1` = pass, `(n<<1)\|1` = failed in test n), checking every instruction against Spike when a trace is given |
| `error_test` | Same, then reports a deliberate `uvm_error`. Must end in `TEST FAILED` and a nonzero exit |

Plusargs: `+UVM_TESTNAME=`, `+imem=`, `+dmem=`, `+spike_trace=`, `+max_cycles=` (default 200000), `+verbosity=LOW|MEDIUM|HIGH|FULL|DEBUG` (`HIGH` prints every retired instruction and I/O access).

## Layout

| Path | Purpose |
| --- | --- |
| `files.f` | Compile list, relative to the repo root. `run_l3.sh` turns it into absolute paths so every tool can run in `build/l3/<sim>/` |
| `tb_top.sv` | Clock, DUT, interfaces, backdoor program load, `run_test()`, exit code. The only file that names DUT internals |
| `if/io_if.sv` | The core's ports (including `reset`, driven by the test) and the I/O register bank that answers reads |
| `if/retire_if.sv` | One retired instruction per cycle, from DUT internals; read by the monitors |
| `rv_l3_pkg.sv` | The package that `include`s every class |
| `env/` | `rv_isa` (RV32I decoder and disassembler), `rv_cfg` (interfaces and settings), `rv_env`, the retire and I/O agents (monitors; the I/O agent will also get a driver), `verdict_checker`, `spike_trace_reader`, `rv_scoreboard` |
| `spike/core.dts` | Device tree for Spike: its defaults minus the UART that would overlap our RAM |
| `tests/` | `rv_base_test` (config, env, reset, objection, timeout; ends at the verdict) and the tests above |
