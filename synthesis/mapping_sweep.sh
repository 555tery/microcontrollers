#!/usr/bin/env bash
set -euo pipefail
mkdir -p results
yosys -V | tee results/versions.txt
nextpnr-ecp5 --version 2>&1 | tee -a results/versions.txt
for v in 8 11 12 16; do
  for mapping in auto lut ff; do
    flags=""
    case "$mapping" in lut) flags="-nobram";; ff) flags="-nobram -nolutram";; esac
    tag="m-v${v}-${mapping}"
    yosys -p "read_verilog rtl/baseline/microcontroller_v0.v rtl/optimized/microcontroller_v1.v rtl/optimized/microcontroller_v2.v rtl/optimized/microcontroller_v3.v rtl/optimized/microcontroller_v5.v rtl/optimized/microcontroller_v7.v rtl/optimized/microcontroller_v10.v rtl/optimized/microcontroller_v13.v synthesis/timing_top.v synthesis/arith_top.v; synth_ecp5 $flags -top timing_v${v} -json results/${tag}.json; check -assert; stat" > "results/${tag}-synth.log" 2>&1 || { tail -100 "results/${tag}-synth.log"; exit 1; }
  done
done
route() {
  local v="$1" mapping="$2" seed="$3" base="m-v$1-$2" tag="m-v$1-$2-s$3"
  nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "results/${base}.json" \
    --freq 100 --seed "$seed" --lpf-allow-unconstrained --timing-allow-fail \
    --report "results/${tag}.json" --textcfg "results/${tag}.config" > "results/${tag}.log" 2>&1 || { echo "ROUTE_FAILURE $tag"; touch "results/${tag}.failed"; }
}
export -f route
for v in 8 11 12 16; do for m in auto lut ff; do for s in 1 2 3 4 5 6 7 8; do echo "$v $m $s"; done; done; done | xargs -n 3 -P 4 bash -c 'route "$@"' _
python3 synthesis/mapping_summary.py | tee results/mapping-summary.txt
