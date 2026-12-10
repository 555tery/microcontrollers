import json
from statistics import median
from pathlib import Path
rank=[]
best=[]
for v in (8,19,21,22,23,24):
    cpi=(257 if v==8 else 259)/256
    fs=[]
    for s in range(1,9):
        p=Path(f"results/o-v{v}-s{s}")
        if p.with_suffix(".failed").exists(): continue
        d=json.loads(p.with_suffix(".json").read_text())
        assert len(d["fmax"])==1
        assert all(x["used"]<=x["available"] for x in d["utilization"].values())
        mhz=next(iter(d["fmax"].values()))["achieved"]
        fs.append((mhz,s))
        util={k:x["used"] for k,x in d["utilization"].items() if k in ("TRELLIS_COMB","TRELLIS_FF","DP16KD")}
    if not fs:
        print(f"ONEHOT V{v} no successful route")
        continue
    m=median(f for f,s in fs)
    f,s=max(fs)
    print(f"ONEHOT V{v} successful={len(fs)}/8 median={m:.3f} MIPS={m/cpi:.3f} best={f/cpi:.3f} seed={s} {util}")
    best.append((f/cpi,v,s))
    if len(fs)==8: rank.append((m/cpi,v))
print("ONEHOT_MEDIAN_RANK",sorted(rank,reverse=True))
print("ONEHOT_BEST_RANK",sorted(best,reverse=True))
if not best: raise RuntimeError("No feasible placement")
