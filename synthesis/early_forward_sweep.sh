#!/usr/bin/env bash
set -euo pipefail
python3 synthesis/audit_programs.py
python3 synthesis/replay_programs.py
python3 synthesis/early_forward_generic.py
lib=/usr/share/yosys/ecp5
for v in 72 75 94 95 96 97 98 99; do
  tag="results/generic/v$v"
  yosys -p "read_verilog results/generic/cpu$v.v results/generic/top$v.v; synth_ecp5 -nobram -abc9 -top audit_top -json $tag.json; check -assert; rename audit_top audit_gate; write_verilog -noattr $tag-gate.v" > "$tag-synth.log" 2>&1 || { tail -100 "$tag-synth.log"; exit 1; }
  sha256sum "$tag.json"
done
# All mapped netlists have been frozen before generating holdout inputs.
python3 synthesis/result_mux_holdout.py
for v in 72 75 94 95 96 97 98 99; do
  tag="results/generic/v$v"
  for p in arithmetic logic shifts data_hazard code_write mixed change_next change_two change_three change_self holdout0 holdout1 holdout2 holdout3; do
    code_input=0
    case "$p" in change_next|change_two) code_input=1;; change_three) code_input=2;; esac
    for s in 90210 193841 791923; do
      iverilog -g2012 -I "$lib" -s tb_replay_gate -Ptb_replay_gate.IMAGE=\"results/audit/$p.hex\" -Ptb_replay_gate.SEED=$s -Ptb_replay_gate.CODE_INPUT=$code_input -o /tmp/gate "$lib/cells_sim.v" rtl/baseline/microcontroller_v0.v "results/generic/cpu$v.v" "results/generic/top$v.v" "$tag-gate.v" tests/tb_replay_gate.v
      vvp /tmp/gate | tee "$tag-$p-$s.txt"
    done
  done
done
route() {
  local v="$1" w="$2" s="$3" tag="results/generic/v$1-w$2-s$3"
  if ! nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "results/generic/v$v.json" --freq 200 --seed "$s" --placer-heap-timingweight "$w" --lpf-allow-unconstrained --timing-allow-fail --report "$tag.json" --textcfg "$tag.config" > "$tag.log" 2>&1; then
    echo "EARLY_FORWARD_ROUTE_FAIL v$v weight=$w seed=$s"; tail -20 "$tag.log"; touch "$tag.failed"
  fi
}
export -f route
for v in 72 75 94 95 96 97 98 99; do for w in 30 50; do for s in $(seq 1 16); do echo "$v $w $s"; done; done; done | xargs -n3 -P4 bash -c 'route "$@"' _
python3 synthesis/early_forward_summary.py | tee results/early-forward-summary.txt
