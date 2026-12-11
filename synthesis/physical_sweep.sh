#!/usr/bin/env bash
set -euo pipefail
python3 synthesis/audit_programs.py
python3 synthesis/replay_programs.py
python3 synthesis/direct_repair_generic.py
mkdir -p results/physical
lib=/usr/share/yosys/ecp5
yosys -V | tee results/physical/versions.txt
nextpnr-ecp5 --version 2>&1 | tee -a results/physical/versions.txt
yosys -Q -T -p 'help synth_ecp5' > results/physical/yosys-help.txt
nextpnr-ecp5 --help > results/physical/nextpnr-help.txt 2>&1 || true
# Check the installed version, rather than assuming optional flags exist.
modes=(default)
for m in abc2 abc9 nowidelut; do
  if grep -Eq -- "(^|[[:space:]])-$m([[:space:]]|$)" results/physical/yosys-help.txt; then
    modes+=("$m")
  else echo "PHYSICAL_UNSUPPORTED_SYNTH $m"; fi
done
weights=(default)
if grep -q -- '--placer-heap-timingweight' results/physical/nextpnr-help.txt; then
  weights+=(30)
else echo "PHYSICAL_UNSUPPORTED_WEIGHT"; fi
: > results/physical/configs.txt
for v in 25 40; do
  for m in "${modes[@]}"; do
    tag="results/physical/v$v-$m"
    extra=""
    if [ "$m" != default ]; then extra="-$m"; fi
    if ! yosys -p "read_verilog results/generic/cpu$v.v results/generic/top$v.v; synth_ecp5 -nobram $extra -top audit_top -json $tag.json; check -assert; rename audit_top audit_gate; write_verilog -noattr $tag-gate.v" > "$tag-synth.log" 2>&1; then
      echo "PHYSICAL_SYNTH_FAIL v$v $m"; tail -40 "$tag-synth.log"
      if [ "$m" = default ]; then exit 1; fi
      continue
    fi
    sha256sum "$tag.json"
    ok=1
    for p in arithmetic logic shifts data_hazard code_write mixed change_next change_two change_three change_self; do
      code_input=0
      case "$p" in change_next|change_two) code_input=1;; change_three) code_input=2;; esac
      for s in 90210 193841 791923; do
        if ! iverilog -g2012 -I "$lib" -s tb_replay_gate -Ptb_replay_gate.IMAGE=\"results/audit/$p.hex\" -Ptb_replay_gate.SEED=$s -Ptb_replay_gate.CODE_INPUT=$code_input -o /tmp/physical-gate "$lib/cells_sim.v" rtl/baseline/microcontroller_v0.v "results/generic/cpu$v.v" "results/generic/top$v.v" "$tag-gate.v" tests/tb_replay_gate.v > "$tag-compile.log" 2>&1; then
          echo "PHYSICAL_GATE_COMPILE_FAIL v$v $m $p $s"; tail -30 "$tag-compile.log"; ok=0; break 2
        fi
        if ! vvp /tmp/physical-gate | tee "$tag-$p-$s.txt"; then
          echo "PHYSICAL_GATE_FAIL v$v $m $p $s"; ok=0; break 2
        fi
        if ! grep -q 'GENERIC_GATE_PASS instructions=256' "$tag-$p-$s.txt"; then
          echo "PHYSICAL_GATE_MISSING_PASS v$v $m $p $s"; ok=0; break 2
        fi
      done
    done
    if [ "$ok" != 1 ]; then
      if [ "$m" = default ]; then exit 1; fi
      continue
    fi
    echo "PHYSICAL_VALIDATED v$v $m 7680 retirements"
    for w in "${weights[@]}"; do echo "$v $m $w" >> results/physical/configs.txt; done
  done
done
route() {
  local v="$1" m="$2" w="$3" s="$4" tag="results/physical/v$1-$2-w$3-s$4"
  local -a extra=()
  if [ "$w" != default ]; then extra=(--placer-heap-timingweight "$w"); fi
  if ! nextpnr-ecp5 --25k --package CABGA381 --speed 6 --json "results/physical/v$v-$m.json" --freq 200 --seed "$s" --lpf-allow-unconstrained --timing-allow-fail "${extra[@]}" --report "$tag.json" --textcfg "$tag.config" > "$tag.log" 2>&1; then
    echo "PHYSICAL_ROUTE_FAIL v$v $m weight=$w seed=$s"; tail -15 "$tag.log"; touch "$tag.failed"
  fi
}
export -f route
while read -r v m w; do for s in $(seq 1 16); do echo "$v $m $w $s"; done; done < results/physical/configs.txt | xargs -r -n4 -P4 bash -c 'route "$@"' _
python3 synthesis/physical_summary.py | tee results/physical/summary.txt
