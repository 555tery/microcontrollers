import json
from pathlib import Path
from statistics import median
p=Path("results")
summary={}
for v in range(3):
    for target in (100,150):
        values=[]
        area=None
        for seed in range(1,9):
            d=json.loads((p/f"v{v}-f{target}-s{seed}.json").read_text())
            assert len(d["fmax"])==1,d["fmax"]
            f=next(iter(d["fmax"].values()))["achieved"]
            a={k:x["used"] for k,x in d["utilization"].items() if k in ("TRELLIS_COMB","TRELLIS_FF","DP16KD")}
            if area is None: area=a
            assert area==a,(area,a)
            values.append(f)
        summary[v,target]=median(values)
        print(f"V{v} target={target} MHz seeds="+",".join(f"{x:.3f}" for x in values)+f" min={min(values):.3f} median={median(values):.3f} max={max(values):.3f} {area}")
for target in (100,150):
    for v in (1,2):
        print(f"V{v} target={target} benchmark_speedup={3.2*summary[v,target]/summary[0,target]:.6f}")
