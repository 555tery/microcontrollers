import json
from statistics import median
from pathlib import Path
best=[]
for v in (17,25,26,27,28):
    for freq in (150,200):
        fs=[]
        for s in range(1,9):
            p=Path(f"results/e-v{v}-f{freq}-s{s}")
            if p.with_suffix(".failed").exists(): continue
            d=json.loads(p.with_suffix(".json").read_text())
            assert len(d["fmax"])==1
            assert all(x["used"]<=x["available"] for x in d["utilization"].values())
            f=next(iter(d["fmax"].values()))["achieved"]
            fs.append((f,s))
            util={k:x["used"] for k,x in d["utilization"].items() if k in ("TRELLIS_COMB","TRELLIS_FF","DP16KD")}
        if not fs:
            print(f"EARLY V{v} target={freq} no successful route")
            continue
        f,s=max(fs); m=median(f for f,s in fs)
        print(f"EARLY V{v} target={freq} routes={len(fs)}/8 median={m*256/259:.3f} MIPS best={f*256/259:.3f} seed={s} {util}")
        best.append((f*256/259,v,freq,s))
        d=json.loads(Path(f"results/e-v{v}-f{freq}-s{s}.json").read_text())
        for path in d.get("critical_paths",[]):
            if path.get("from")!=path.get("to"): continue
            entries=path.get("path",[])
            if not entries: continue
            delays={}
            for e in entries: delays[e.get("type","unknown")]=delays.get(e.get("type","unknown"),0)+e.get("delay",0)
            print(f"EARLY_PATH V{v} target={freq} seed={s} first={entries[0].get('from')} last={entries[-1].get('to')} delays={delays}")
print("EARLY_RANK",sorted(best,reverse=True))
if not best: raise RuntimeError("No feasible placement")
