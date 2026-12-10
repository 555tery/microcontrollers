#!/usr/bin/env bash
set -euo pipefail
mkdir -p results
yosys -V | tee results/versions.txt
nextpnr-ecp5 --version 2>&1 | tee -a results/versions.txt
for v in 8 17 18 19 20; do
  for mapping in auto lut; do
    flags=""
    if [ "$mapping" = lut ]; then flags="-nobram"; fi
    tag="b-v${v}-${mapping}"
    yosys -p "read_verilog rtl/baseline/microcontroller_v0.v rtl/optimized/*.v synthesis/timing_top.v synthesis/banked_top.v; synth_ecp5 $flags -top timing_v${v} -json results/${tag}.json; check -assert; stat" > "results/${tag}-synth.log" 2>&1 || { tail -100 "results/${tag}-synth.log"; touch "results/${tag}.synth_failed"; }
  done
done
route() {
  local v="$1" mapping="$2" seed="$3" base="b-v$1-$2" tag="b-v$1-$2-s$3"
  if [ -f "results/${base}.synth_failed" ]; then touch "results/${tag}.failed"; return; fi
  nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "results/${base}.json" \
    --freq 100 --seed "$seed" --lpf-allow-unconstrained --timing-allow-fail \
    --report "results/${tag}.json" --textcfg "results/${tag}.config" > "results/${tag}.log" 2>&1 || { echo "ROUTE_FAILURE $tag"; tail -20 "results/${tag}.log"; touch "results/${tag}.failed"; }
}
export -f route
for v in 8 17 18 19 20; do for m in auto lut; do for s in 1 2 3 4 5 6 7 8; do echo "$v $m $s"; done; done; done | xargs -n 3 -P 4 bash -c 'route "$@"' _
python3 synthesis/banked_summary.py | tee results/banked-summary.txt
