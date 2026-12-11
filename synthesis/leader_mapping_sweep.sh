#!/usr/bin/env bash
set -euo pipefail
python3 synthesis/audit_programs.py
python3 synthesis/replay_programs.py
python3 synthesis/early_forward_generic.py
mkdir -p results/physical
lib=/usr/share/yosys/ecp5
yosys -V | tee results/physical/versions.txt
nextpnr-ecp5 --version 2>&1 | tee -a results/physical/versions.txt
: > results/physical/mapped.txt
: > results/physical/configs.txt
for v in 40 72 75; do
  for m in abc9 abc9ff; do
    tag="results/physical/v$v-$m"
    extra=""
    if [ "$m" = abc9ff ]; then extra="-nolutram"; fi
    if ! yosys -p "read_verilog results/generic/cpu$v.v results/generic/top$v.v; synth_ecp5 -nobram -abc9 $extra -top audit_top -json $tag.json; check -assert; rename audit_top audit_gate; write_verilog -noattr $tag-gate.v" > "$tag-synth.log" 2>&1; then
      echo "LEADER_SYNTH_FAIL v$v $m"; tail -40 "$tag-synth.log"
      if [ "$m" = abc9 ]; then exit 1; fi
      continue
    fi
    sha256sum "$tag.json"
    echo "$v $m" >> results/physical/mapped.txt
  done
done
# Freeze all mapped designs before generating the extra random programs.
python3 synthesis/result_mux_holdout.py
while read -r v m; do
    tag="results/physical/v$v-$m"
    ok=1
    for p in arithmetic logic shifts data_hazard code_write mixed change_next change_two change_three change_self holdout0 holdout1 holdout2 holdout3; do
      code_input=0
      case "$p" in change_next|change_two) code_input=1;; change_three) code_input=2;; esac
      for s in 90210 193841 791923; do
        if ! iverilog -g2012 -I "$lib" -s tb_replay_gate -Ptb_replay_gate.IMAGE=\"results/audit/$p.hex\" -Ptb_replay_gate.SEED=$s -Ptb_replay_gate.CODE_INPUT=$code_input -o /tmp/leader-gate "$lib/cells_sim.v" rtl/baseline/microcontroller_v0.v "results/generic/cpu$v.v" "results/generic/top$v.v" "$tag-gate.v" tests/tb_replay_gate.v > "$tag-compile.log" 2>&1; then
          echo "LEADER_GATE_COMPILE_FAIL v$v $m $p $s"; tail -30 "$tag-compile.log"; ok=0; break 2
        fi
        if ! vvp /tmp/leader-gate | tee "$tag-$p-$s.txt"; then
          echo "LEADER_GATE_FAIL v$v $m $p $s"; ok=0; break 2
        fi
        if ! grep -q 'GENERIC_GATE_PASS instructions=256' "$tag-$p-$s.txt"; then
          echo "LEADER_GATE_MISSING_PASS v$v $m $p $s"; ok=0; break 2
        fi
      done
    done
    if [ "$ok" != 1 ]; then
      if [ "$m" = abc9 ]; then exit 1; fi
      continue
    fi
    echo "LEADER_VALIDATED v$v $m 10752 retirements"
    for w in 30 50 70; do echo "$v $m $w" >> results/physical/configs.txt; done
done < results/physical/mapped.txt
route() {
  local v="$1" m="$2" w="$3" s="$4" tag="results/physical/v$1-$2-w$3-s$4"
  if ! nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "results/physical/v$v-$m.json" --freq 200 --seed "$s" --placer-heap-timingweight "$w" --lpf-allow-unconstrained --timing-allow-fail --report "$tag.json" --textcfg "$tag.config" > "$tag.log" 2>&1; then
    echo "LEADER_ROUTE_FAIL v$v $m weight=$w seed=$s"; tail -15 "$tag.log"; touch "$tag.failed"
  fi
}
export -f route
while read -r v m w; do for s in $(seq 17 32); do echo "$v $m $w $s"; done; done < results/physical/configs.txt | xargs -r -n4 -P4 bash -c 'route "$@"' _
python3 synthesis/leader_mapping_summary.py | tee results/physical/summary.txt
