import json
from statistics import median
from pathlib import Path
cpi={0:8,5:1,7:257/256,8:257/256,9:257/256}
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
    print(f"PIPE V{v}: seeds="+",".join(f"{x:.3f}" for x in fs)+f" median={m:.3f} MIPS={throughput[v]:.3f} speedup={throughput[v]/throughput[0]:.6f} {area}")
