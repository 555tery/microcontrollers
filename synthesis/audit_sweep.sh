#!/usr/bin/env bash
set -euo pipefail
python3 synthesis/audit_programs.py
for p in arithmetic logic shifts data_hazard code_write mixed; do
  for s in 90210 193841 791923; do
    iverilog -g2012 -s tb_program_audit -Ptb_program_audit.IMAGE=\"results/audit/$p.hex\" -Ptb_program_audit.SEED=$s -o /tmp/audit rtl/baseline/microcontroller_v0.v rtl/optimized/microcontroller_v25.v tests/tb_program_audit.v
    vvp /tmp/audit | tee "results/audit/$p-test-$s.txt"
  done
  for v in 0 25; do
    tag="results/audit/$p-v$v"
    flags=""
    if [ "$v" = 25 ]; then flags="-nobram"; fi
    yosys -p "read_verilog rtl/baseline/microcontroller_v0.v rtl/optimized/microcontroller_v25.v $tag.v; synth_ecp5 $flags -top timing_audit -json $tag.json; check -assert; stat" > "$tag-synth.log" 2>&1 || { tail -100 "$tag-synth.log"; exit 1; }
  done
done
route() {
  local p="$1" v="$2" s="$3" base="results/audit/$1-v$2" tag="results/audit/$1-v$2-s$3"
  nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "$base.json" --freq 200 --seed "$s" --lpf-allow-unconstrained --timing-allow-fail --report "$tag.json" --textcfg "$tag.config" > "$tag.log" 2>&1 || { tail -30 "$tag.log"; exit 1; }
}
export -f route
for p in arithmetic logic shifts data_hazard code_write mixed; do for v in 0 25; do for s in 1 2 3 4; do echo "$p $v $s"; done; done; done | xargs -n3 -P4 bash -c 'route "$@"' _
python3 synthesis/audit_summary.py | tee results/audit-summary.txt
