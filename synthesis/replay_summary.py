import json,re
from pathlib import Path
from statistics import median
programs=("arithmetic","logic","shifts","data_hazard","code_write","mixed","change_next","change_two","change_three","change_self")
for v in (25,37,40,41,42,43):
    fs=[]
    for s in range(1,9):
        d=json.loads(Path(f"results/generic/v{v}-s{s}.json").read_text())
        assert len(d["fmax"])==1
        assert all(x["used"]<=x["available"] for x in d["utilization"].values())
        fs.append((next(iter(d["fmax"].values()))["achieved"],s))
    best,seed=max(fs); med=median(x for x,s in fs)
    print(f"REPLAY V{v} Fmax median={med:.3f} best={best:.3f} seed={seed}")
    for p in programs:
        cycles=[]
        for s in (90210,193841,791923):
            log=Path(f"results/generic/v{v}-{p}-{s}.txt").read_text()
            cycles.append(int(re.search(r"GENERIC_GATE_PASS instructions=256 cycles=(\d+)",log)[1]))
        c=median(cycles)
        print(f"REPLAY_PROGRAM V{v} {p} cycles={cycles} MIPS_median={med*256/c:.3f} MIPS_best_route={best*256/c:.3f}")
