#!/usr/bin/env bash
set -euo pipefail
mkdir -p results
yosys -V | tee results/versions.txt
nextpnr-ecp5 --version 2>&1 | tee -a results/versions.txt
for v in 25 29 32 34 35 36 37 38 39; do
    tag="g-v${v}"
    yosys -p "read_verilog rtl/baseline/microcontroller_v0.v rtl/optimized/*.v synthesis/timing_top.v synthesis/banked_top.v synthesis/earlyalu_top.v synthesis/feedback_top.v synthesis/groupalu_top.v; synth_ecp5 -nobram -top timing_v${v} -json results/${tag}.json; check -assert; stat" > "results/${tag}-synth.log" 2>&1 || { tail -100 "results/${tag}-synth.log"; touch "results/${tag}.synth_failed"; }
done
route() {
  local v="$1" freq="$2" seed="$3" base="g-v$1" tag="g-v$1-f$2-s$3"
  if [ -f "results/${base}.synth_failed" ]; then touch "results/${tag}.failed"; return; fi
  nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "results/${base}.json" \
    --freq "$freq" --seed "$seed" --lpf-allow-unconstrained --timing-allow-fail \
    --report "results/${tag}.json" --textcfg "results/${tag}.config" > "results/${tag}.log" 2>&1 || { echo "ROUTE_FAILURE $tag"; tail -20 "results/${tag}.log"; touch "results/${tag}.failed"; }
}
export -f route
for v in 25 29 32 34 35 36 37 38 39; do for f in 200; do for s in $(seq 1 16); do echo "$v $f $s"; done; done; done | xargs -n 3 -P 4 bash -c 'route "$@"' _
python3 synthesis/groupalu_summary.py | tee results/groupalu-summary.txt
