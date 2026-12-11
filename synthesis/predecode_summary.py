import json,re
from pathlib import Path
from statistics import median
programs=("arithmetic","logic","shifts","data_hazard","code_write","mixed","change_next","change_two","change_three","change_self")
for v in (25,37,44,45,46,47):
    fs=[]
    for s in range(1,9):
        d=json.loads(Path(f"results/generic/v{v}-s{s}.json").read_text())
        assert len(d["fmax"])==1
        assert all(x["used"]<=x["available"] for x in d["utilization"].values())
        fs.append((next(iter(d["fmax"].values()))["achieved"],s))
    best,seed=max(fs); med=median(x for x,s in fs)
    print(f"PREDECODE V{v} Fmax median={med:.3f} best={best:.3f} seed={seed}")
    report=json.loads(Path(f"results/generic/v{v}-s{seed}.json").read_text())
    print("PREDECODE_RESOURCES",v,{k:x for k,x in report["utilization"].items() if x["used"]})
    for path in report.get("critical_paths",[]):
        if path.get("from")!=path.get("to"): continue
        entries=path.get("path",[])
        if entries: print("PREDECODE_PATH",v,entries[0].get("from"),entries[-1].get("to"),sum(x.get("delay",0) for x in entries))
    for p in programs:
        cycles=[]
        for s in (90210,193841,791923):
            log=Path(f"results/generic/v{v}-{p}-{s}.txt").read_text()
            cycles.append(int(re.search(r"GENERIC_GATE_PASS instructions=256 cycles=(\d+)",log)[1]))
        c=median(cycles)
        print(f"PREDECODE_PROGRAM V{v} {p} cycles={cycles} MIPS_median={med*256/c:.3f} MIPS_best_route={best*256/c:.3f}")
