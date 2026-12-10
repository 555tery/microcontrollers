#!/usr/bin/env bash
set -euo pipefail
mkdir -p results
yosys -V | tee results/versions.txt
nextpnr-ecp5 --version 2>&1 | tee -a results/versions.txt
for v in 0 1; do
  yosys -p "read_verilog rtl/baseline/microcontroller_v0.v rtl/optimized/microcontroller_v1.v synthesis/timing_top.v; synth_ecp5 -top timing_v${v} -json results/v${v}.json; check -assert; stat" > "results/v${v}-synth.log" 2>&1
  for seed in 1 2 3; do
    nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "results/v${v}.json" \
      --freq 100 --seed "$seed" --lpf-allow-unconstrained --timing-allow-fail \
      --report "results/v${v}-s${seed}.json" --textcfg "results/v${v}-s${seed}.config" \
      > "results/v${v}-s${seed}.log" 2>&1
    grep -E 'Max frequency|Critical path' "results/v${v}-s${seed}.log" || true
  done
done
python3 synthesis/summarize.py | tee results/summary.txt
