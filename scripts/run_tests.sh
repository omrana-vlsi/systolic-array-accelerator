#!/bin/bash
# Compile and run every testbench. Usage: bash scripts/run_tests.sh
cd "$(dirname "$0")/.." || exit 1       # go to the project's main folder
mkdir -p sim && cd sim || exit 1
failed=0

run() {                                 # run <name> <verilog files...>
    name=$1; shift
    if iverilog -o "${name}_sim" "$@" && vvp "${name}_sim" > "$name.log" \
       && grep -q PASS "$name.log" && ! grep -qE "FAIL|ERROR" "$name.log"
    then echo "PASS  $name"
    else echo "FAIL  $name  (see sim/$name.log)"; failed=1
    fi
}

run pe    ../rtl/clk_gate.v ../rtl/pe.v ../tb/tb_pe.v
run array ../rtl/clk_gate.v ../rtl/pe.v ../rtl/skew.v ../rtl/systolic_array.v ../tb/tb_array.v
run relu  ../rtl/relu.v ../tb/tb_relu.v
run controller ../rtl/controller.v ../tb/tb_controller.v
run top ../rtl/*.v ../tb/tb_top.v
run verify ../rtl/*.v ../tb/tb_verify.v

exit $failed
