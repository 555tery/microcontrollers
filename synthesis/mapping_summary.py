import json
from statistics import median
from pathlib import Path
rank=[]
for v in (8,11,12,16):
    cpi=(257 if v==8 else 258)/256
    for mapping in ("auto","lut","ff"):
        fs=[]
        util=None
        for s in range(1,9):
            p=Path(f"results/m-v{v}-{mapping}-s{s}")
            if p.with_suffix(".failed").exists(): continue
            d=json.loads(p.with_suffix(".json").read_text())
            assert len(d["fmax"])==1
            assert all(x["used"]<=x["available"] for x in d["utilization"].values())
            fs.append(next(iter(d["fmax"].values()))["achieved"])
            util={k:x["used"] for k,x in d["utilization"].items() if k in ("TRELLIS_COMB","TRELLIS_FF","DP16KD")}
        if not fs:
            print(f"MAPPING V{v} {mapping} infeasible/no successful route")
            continue
        m=median(fs)
        print(f"MAPPING V{v} {mapping} successful={len(fs)}/8 median={m:.3f} MIPS={m/cpi:.3f} best={max(fs)/cpi:.3f} {util}")
        if len(fs)==8: rank.append((m/cpi,v,mapping))
if not rank: raise RuntimeError("No configuration routed for every seed")
print("MAPPING_RANK",sorted(rank,reverse=True))
