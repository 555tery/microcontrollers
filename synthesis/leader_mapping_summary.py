import json,re
from statistics import median
from pathlib import Path
root=Path("results/physical")
programs=("arithmetic","logic","shifts","data_hazard","code_write","mixed","change_next","change_two","change_three","change_self","holdout0","holdout1","holdout2","holdout3")
rank=[]
for v,m,w in (line.split() for line in (root/"configs.txt").read_text().splitlines()):
    fs=[]
    for s in range(17,33):
        p=root/f"v{v}-{m}-w{w}-s{s}.json"
        if p.with_suffix(".failed").exists(): continue
        d=json.loads(p.read_text())
        assert len(d["fmax"])==1
        assert all(x["used"]<=x["available"] for x in d["utilization"].values())
        fs.append((next(iter(d["fmax"].values()))["achieved"],s))
    if not fs:
        print(f"LEADER V{v} {m} weight={w} no successful route")
        continue
    f,s=max(fs); med=median(x for x,s in fs)
    print(f"LEADER V{v} {m} weight={w} routes={len(fs)}/16 median_MHz={med:.3f} best_MHz={f:.3f} seed={s}")
    d=json.loads((root/f"v{v}-{m}-w{w}-s{s}.json").read_text())
    print("LEADER_RESOURCES",v,m,w,{k:x for k,x in d["utilization"].items() if x["used"]})
    for path in d.get("critical_paths",[]):
        if path.get("from")!=path.get("to") or not path.get("path"): continue
        entries=path["path"]
        print("LEADER_PATH",v,m,w,entries[0].get("from"),entries[-1].get("to"),sum(x.get("delay",0) for x in entries))
    ordinary=None
    for p in programs:
        cycles=[]
        for seed in (90210,193841,791923):
            log=(root/f"v{v}-{m}-{p}-{seed}.txt").read_text()
            cycles.append(int(re.search(r"GENERIC_GATE_PASS instructions=256 cycles=(\d+)",log)[1]))
        c=median(cycles)
        print(f"LEADER_PROGRAM V{v} {m} weight={w} {p} cycles={cycles} median_MIPS={med*256/c:.3f} best_MIPS={f*256/c:.3f}")
        if p=="arithmetic": ordinary=f*256/c
    rank.append((ordinary,v,m,w,s,len(fs)))
assert rank
print("LEADER_ORDINARY_BEST_RANK",sorted(rank,reverse=True))
