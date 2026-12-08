#!/bin/bash
# Build or run the level 3 UVM testbench on one simulator.
#   usage:  scripts/run_l3.sh build|run
#   env:    SIM=verilator|xcelium|questa|vcs   TEST=riscv_test_isa   SEED=1
#           PROG=<dir with instr.mem and data.mem>   (default build/isa/add, from make isa)
#           UVM_HOME=<uvm-core checkout>             (Verilator only; make uvm-core)
set -u
MODE=${1:?build or run}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
SIM=${SIM:-verilator}
TEST=${TEST:-riscv_test_isa}
SEED=${SEED:-1}
PROG=$(cd "${PROG:-$ROOT/build/isa/add}" && pwd) || exit 2
UVM_HOME=${UVM_HOME:-$ROOT/build/uvm-core}
L3=$ROOT/testbench/level3_tb
OUT=$ROOT/build/l3/$SIM
mkdir -p "$OUT"

build() {
    # files.f is relative to the repo root; an absolute copy lets every tool run inside $OUT
    awk -v r="$ROOT" 'NF { if (sub(/^\+incdir\+/, "")) print "+incdir+" r "/" $0; else print r "/" $0 }' \
        "$L3/files.f" > "$OUT/files.f"
    cd "$OUT" || exit 2
    case $SIM in
    verilator)
        if [ -x obj_dir/Vtb_top ] && [ -z "$(find "$ROOT/src" "$L3" -type f -newer obj_dir/Vtb_top)" ]; then
            echo "== verilator build up to date =="; return 0
        fi
        [ -f "$UVM_HOME/src/uvm_pkg.sv" ] || { echo "no UVM at $UVM_HOME; run make uvm-core"; exit 2; }
        verilator --binary --timing -j 0 -Wno-fatal -Wno-lint -Wno-style --timescale 1ns/1ps \
            +define+UVM_NO_DPI +incdir+"$UVM_HOME/src" "$UVM_HOME/src/uvm_pkg.sv" \
            -f files.f --top-module tb_top -Mdir obj_dir ;;
    xcelium)
        xrun -elaborate -uvm -uvmhome CDNS-IEEE-31 -timescale 1ns/1ps -f files.f -top tb_top ;;
    questa)
        qrun -optimize -uvm -uvmhome uvm-1800.2-2020.3.1 -timescale 1ns/1ps -f files.f -top tb_top -outdir qrun.out ;;
    vcs)
        vcs -full64 -sverilog -ntb_opts uvm-ieee-2020-3.1 -timescale=1ns/1ps -f files.f -top tb_top -o simv ;;
    *)  echo "unknown SIM=$SIM"; exit 2 ;;
    esac > build.log 2>&1
    rc=$?
    [ $rc -eq 0 ] || { echo "$SIM build FAILED; see $OUT/build.log"; tail -20 build.log; exit 2; }
    echo "== $SIM build done =="
}

run() {
    RUN=$OUT/$TEST/$(basename "$PROG")
    mkdir -p "$RUN" && cd "$RUN" || exit 2
    ARGS="+UVM_TESTNAME=$TEST +imem=$PROG/instr.mem +dmem=$PROG/data.mem"
    case $SIM in
    verilator) "$OUT/obj_dir/Vtb_top" $ARGS +verilator+seed+$SEED ;;
    xcelium)   xrun -R -xmlibdirname "$OUT/xcelium.d" $ARGS -svseed $SEED ;;
    questa)    cd "$OUT" && qrun -simulate -outdir qrun.out -top tb_top $ARGS -sv_seed $SEED ;;
    vcs)       "$OUT/simv" $ARGS +ntb_random_seed=$SEED -no_save ;;
    *)         echo "unknown SIM=$SIM"; exit 2 ;;
    esac > "$RUN/sim.log" 2>&1
    rc=$?
    # a UVM_FATAL exits 0, so the log must also say TEST PASSED
    if [ $rc -eq 0 ] && grep -q 'TEST PASSED' "$RUN/sim.log"; then
        echo "PASS  $TEST $(basename "$PROG")"
    else
        echo "FAIL  $TEST $(basename "$PROG") (exit $rc); see $RUN/sim.log"
        grep -E 'UVM_(ERROR|FATAL) .*@|TEST FAILED' "$RUN/sim.log" | head -5
        exit 1
    fi
}

case $MODE in
build) build ;;
run)   run ;;
*)     echo "usage: $0 build|run"; exit 2 ;;
esac
