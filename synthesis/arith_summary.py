import json
from statistics import median
from pathlib import Path
cpi={0:8,8:257/256,10:258/256,11:258/256,12:258/256,13:258/256,14:258/256,15:258/256,16:258/256}
throughput={}
for v in cpi:
    fs=[]
    for s in range(1,9):
        d=json.loads(Path(f"results/p-v{v}-s{s}.json").read_text())
        assert len(d["fmax"])==1
        fs.append(next(iter(d["fmax"].values()))["achieved"])
        area={k:x["used"] for k,x in d["utilization"].items() if k in ("TRELLIS_COMB","TRELLIS_FF","DP16KD")}
    m=median(fs)
    throughput[v]=m/cpi[v]
    print(f"ARITH V{v}: seeds="+",".join(f"{x:.3f}" for x in fs)+f" median={m:.3f} MIPS={throughput[v]:.3f} speedup={throughput[v]/throughput[0]:.6f} {area}")

# Print post-route critical-path endpoint names and delay decomposition from report JSON.
for v in (8,10,11,12,13,14,15,16):
    for s in (1,):
        d=json.loads(Path(f"results/p-v{v}-s{s}.json").read_text())
        for path in d.get("critical_paths",[]):
            entries=path.get("path",[])
            if not entries: continue
            delays={}
            for e in entries: delays[e.get("type","unknown")]=delays.get(e.get("type","unknown"),0)+e.get("delay",0)
            print(f"CRITICAL V{v} from={path.get('from')} to={path.get('to')} first={entries[0].get('from')} last={entries[-1].get('to')} delays={delays}")
