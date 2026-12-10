#!/usr/bin/env bash
set -euo pipefail
mkdir -p results
yosys -V | tee results/versions.txt
nextpnr-ecp5 --version 2>&1 | tee -a results/versions.txt
for v in 8 19 21 22 23 24; do
    flags="-nobram -nolutram"
    if [ "$v" = 8 ] || [ "$v" = 19 ]; then flags="-nobram"; fi
    tag="o-v${v}"
    yosys -p "read_verilog rtl/baseline/microcontroller_v0.v rtl/optimized/*.v synthesis/timing_top.v synthesis/banked_top.v synthesis/onehot_top.v; synth_ecp5 $flags -top timing_v${v} -json results/${tag}.json; check -assert; stat" > "results/${tag}-synth.log" 2>&1 || { tail -100 "results/${tag}-synth.log"; touch "results/${tag}.synth_failed"; }
done
route() {
  local v="$1" seed="$2" base="o-v$1" tag="o-v$1-s$2"
  if [ -f "results/${base}.synth_failed" ]; then touch "results/${tag}.failed"; return; fi
  nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "results/${base}.json" \
    --freq 100 --seed "$seed" --lpf-allow-unconstrained --timing-allow-fail \
    --report "results/${tag}.json" --textcfg "results/${tag}.config" > "results/${tag}.log" 2>&1 || { echo "ROUTE_FAILURE $tag"; tail -20 "results/${tag}.log"; touch "results/${tag}.failed"; }
}
export -f route
for v in 8 19 21 22 23 24; do for s in 1 2 3 4 5 6 7 8; do echo "$v $s"; done; done | xargs -n 2 -P 4 bash -c 'route "$@"' _
python3 synthesis/onehot_summary.py | tee results/onehot-summary.txt
