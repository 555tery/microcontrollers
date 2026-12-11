#!/usr/bin/env bash
set -euo pipefail
python3 synthesis/audit_programs.py
python3 synthesis/replay_programs.py
python3 synthesis/result_mux_generic.py
lib=/usr/share/yosys/ecp5
for v in 25 40 52 56 57 58 59; do
  tag="results/generic/v$v"
  yosys -p "read_verilog results/generic/cpu$v.v results/generic/top$v.v; synth_ecp5 -nobram -top audit_top -json $tag.json; check -assert; rename audit_top audit_gate; write_verilog -noattr $tag-gate.v" > "$tag-synth.log" 2>&1 || { tail -100 "$tag-synth.log"; exit 1; }
  sha256sum "$tag.json"
done
# All mapped netlists have been frozen before generating holdout inputs.
python3 synthesis/result_mux_holdout.py
for v in 25 40 52 56 57 58 59; do
  tag="results/generic/v$v"
  for p in arithmetic logic shifts data_hazard code_write mixed change_next change_two change_three change_self holdout0 holdout1 holdout2 holdout3; do
    code_input=0
    case "$p" in change_next|change_two) code_input=1;; change_three) code_input=2;; esac
    for s in 90210 193841 791923; do
      iverilog -g2012 -I "$lib" -s tb_replay_gate -Ptb_replay_gate.IMAGE=\"results/audit/$p.hex\" -Ptb_replay_gate.SEED=$s -Ptb_replay_gate.CODE_INPUT=$code_input -o /tmp/gate "$lib/cells_sim.v" rtl/baseline/microcontroller_v0.v "results/generic/cpu$v.v" "results/generic/top$v.v" "$tag-gate.v" tests/tb_replay_gate.v
      vvp /tmp/gate | tee "$tag-$p-$s.txt"
    done
  done
  for s in $(seq 1 8); do
    nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "$tag.json" --freq 200 --seed "$s" --lpf-allow-unconstrained --timing-allow-fail --report "$tag-s$s.json" --textcfg "$tag-s$s.config" > "$tag-s$s.log" 2>&1 || { tail -30 "$tag-s$s.log"; exit 1; }
  done
done
python3 synthesis/result_mux_summary.py | tee results/result-mux-summary.txt
