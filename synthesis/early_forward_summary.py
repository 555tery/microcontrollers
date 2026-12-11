import json,re
from pathlib import Path
from statistics import median
root=Path("results/generic")
programs=("arithmetic","logic","shifts","data_hazard","code_write","mixed","change_next","change_two","change_three","change_self","holdout0","holdout1","holdout2","holdout3")
rank=[]
for v in (72,75,94,95,96,97,98,99):
    for w in (30,50):
        fs=[]
        for s in range(1,17):
            p=root/f"v{v}-w{w}-s{s}.json"
            if p.with_suffix(".failed").exists(): continue
            d=json.loads(p.read_text())
            assert len(d["fmax"])==1
            assert all(x["used"]<=x["available"] for x in d["utilization"].values())
            fs.append((next(iter(d["fmax"].values()))["achieved"],s))
        if not fs:
            print(f"EARLY_FORWARD V{v} weight={w} no successful route")
            continue
        best,seed=max(fs); med=median(x for x,s in fs)
        print(f"EARLY_FORWARD V{v} weight={w} routes={len(fs)}/16 Fmax median={med:.3f} best={best:.3f} seed={seed}")
        report=json.loads((root/f"v{v}-w{w}-s{seed}.json").read_text())
        print("EARLY_FORWARD_RESOURCES",v,w,{k:x for k,x in report["utilization"].items() if x["used"]})
        for path in report.get("critical_paths",[]):
            if path.get("from")!=path.get("to") or not path.get("path"): continue
            entries=path["path"]
            if entries: print("EARLY_FORWARD_PATH",v,w,entries[0].get("from"),entries[-1].get("to"),sum(x.get("delay",0) for x in entries))
        for p in programs:
            cycles=[]
            for s in (90210,193841,791923):
                log=(root/f"v{v}-{p}-{s}.txt").read_text()
                cycles.append(int(re.search(r"GENERIC_GATE_PASS instructions=256 cycles=(\d+)",log)[1]))
            c=median(cycles)
            print(f"EARLY_FORWARD_PROGRAM V{v} weight={w} {p} cycles={cycles} MIPS_median={med*256/c:.3f} MIPS_best_route={best*256/c:.3f}")
            if p=="arithmetic": rank.append((best*256/c,med*256/c,v,w,seed,len(fs)))
assert rank
print("EARLY_FORWARD_ORDINARY_BEST_RANK",sorted(rank,reverse=True))
