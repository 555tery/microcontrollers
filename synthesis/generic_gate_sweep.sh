#!/usr/bin/env bash
set -euo pipefail
python3 synthesis/audit_programs.py
python3 synthesis/generic_gate.py
lib=/usr/share/yosys/ecp5
for v in 25 37; do
  tag="results/generic/v$v"
  yosys -p "read_verilog results/generic/cpu$v.v results/generic/top$v.v; synth_ecp5 -nobram -top audit_top -json $tag.json; check -assert; rename audit_top audit_gate; write_verilog -noattr $tag-gate.v" > "$tag-synth.log" 2>&1 || { tail -100 "$tag-synth.log"; exit 1; }
  sha256sum "$tag.json"
  for p in arithmetic logic shifts data_hazard code_write mixed; do
    for s in 90210 193841 791923; do
      iverilog -g2012 -I "$lib" -s tb_generic_gate -Ptb_generic_gate.IMAGE=\"results/audit/$p.hex\" -Ptb_generic_gate.SEED=$s -o /tmp/gate "$lib/cells_sim.v" rtl/baseline/microcontroller_v0.v "results/generic/cpu$v.v" "results/generic/top$v.v" "$tag-gate.v" tests/tb_generic_gate.v
      vvp /tmp/gate | tee "$tag-$p-$s.txt"
    done
  done
  for s in 1 2 3 4; do
    nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "$tag.json" --freq 200 --seed "$s" --lpf-allow-unconstrained --timing-allow-fail --report "$tag-s$s.json" --textcfg "$tag-s$s.config" > "$tag-s$s.log" 2>&1 || { tail -30 "$tag-s$s.log"; exit 1; }
  done
done
python3 synthesis/generic_gate_summary.py | tee results/generic-summary.txt
