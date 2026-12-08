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
make l3                                   # riscv_test_isa on build/isa/add, Verilator
make l3 PROG=build/isa/lw
make l3-isa                               # every image in build/isa, then passed/failed counts
make l3 SIM=xcelium                       # or questa, vcs
```

`make l3` builds first. A Verilator build takes about a minute and is skipped when nothing has changed.

Each run writes `build/l3/<sim>/<test>/<program>/sim.log` and prints `PASS` or `FAIL`. A run passes only if the simulator exits 0 **and** the log contains `TEST PASSED`. The log check is needed because a `UVM_FATAL` ends the run with a plain `$finish`, which exits 0.

To run on a machine without a RISC-V compiler, copy `build/isa/` over from one that has it.

## Tests

| Test | What it does |
| --- | --- |
| `riscv_test_isa` | Runs one riscv-tests image until it stores its verdict to I/O register 0 (`1` = pass, `(n<<1)\|1` = failed in test n) |
| `error_test` | Same, then reports a deliberate `uvm_error`. Must end in `TEST FAILED` and a nonzero exit |

Plusargs: `+UVM_TESTNAME=`, `+imem=`, `+dmem=`, `+max_cycles=` (default 200000), `+verbosity=LOW|MEDIUM|HIGH|FULL|DEBUG` (`HIGH` prints every retired instruction and I/O access).

## Layout

| Path | Purpose |
| --- | --- |
| `files.f` | Compile list, relative to the repo root. `run_l3.sh` turns it into absolute paths so every tool can run in `build/l3/<sim>/` |
| `tb_top.sv` | Clock, DUT, interfaces, backdoor program load, `run_test()`, exit code. The only file that names DUT internals |
| `if/io_if.sv` | The core's ports (including `reset`, driven by the test) and the I/O register bank that answers reads |
| `if/retire_if.sv` | One retired instruction per cycle, from DUT internals; read by the monitors |
| `rv_l3_pkg.sv` | The package that `include`s every class |
| `env/` | `rv_cfg` (interfaces and settings), `rv_env`, the retire and I/O agents (monitors; the I/O agent will also get a driver), `verdict_checker` |
| `tests/` | `rv_base_test` (config, env, reset, objection, timeout; ends at the verdict) and the tests above |
