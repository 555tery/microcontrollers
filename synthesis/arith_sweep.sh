#!/usr/bin/env bash
set -euo pipefail
mkdir -p results
yosys -V | tee results/versions.txt
nextpnr-ecp5 --version 2>&1 | tee -a results/versions.txt
for v in 0 8 10 11 12 13 14 15 16; do
  yosys -p "read_verilog rtl/baseline/microcontroller_v0.v rtl/optimized/microcontroller_v1.v rtl/optimized/microcontroller_v2.v rtl/optimized/microcontroller_v3.v rtl/optimized/microcontroller_v5.v rtl/optimized/microcontroller_v7.v rtl/optimized/microcontroller_v10.v rtl/optimized/microcontroller_v13.v synthesis/timing_top.v synthesis/arith_top.v; synth_ecp5 -top timing_v${v} -json results/p-v${v}.json; check -assert; stat" > "results/p-v${v}-synth.log" 2>&1 || { tail -100 "results/p-v${v}-synth.log"; exit 1; }
done
route() {
  local v="$1" seed="$2" tag="p-v$1-s$2"
  nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "results/p-v${v}.json" \
    --freq 100 --seed "$seed" --lpf-allow-unconstrained --timing-allow-fail \
    --report "results/${tag}.json" --textcfg "results/${tag}.config" > "results/${tag}.log" 2>&1
}
export -f route
for v in 0 8 10 11 12 13 14 15 16; do for s in 1 2 3 4 5 6 7 8; do echo "$v $s"; done; done | xargs -n 2 -P 4 bash -c 'route "$@"' _
python3 synthesis/arith_summary.py | tee results/arith-summary.txt
