import json
from pathlib import Path
from statistics import median
p = Path("results")
f = {}
for v in (0,1):
    f[v] = []
    for s in (1,2,3):
        d = json.loads((p/f"v{v}-s{s}.json").read_text())
        clocks = d["fmax"]
        if len(clocks) != 1:
            raise RuntimeError(f"Expected one clock domain, found {clocks}")
        mhz = next(iter(clocks.values()))["achieved"]
        f[v].append(mhz)
        util = {k:x["used"] for k,x in d["utilization"].items() if k in ("TRELLIS_COMB","TRELLIS_FF","DP16KD","TRELLIS_IO","MULT18X18D")}
        print(f"V{v} seed={s}: Fmax={mhz:.3f} MHz {util}")
    m=median(f[v])
    print(f"V{v} median Fmax={m:.3f} MHz; benchmark throughput={m/(8 if v==0 else 2.5):.3f} MIPS")
print(f"BENCHMARK_ROUTED_SPEEDUP_MEDIANS={3.2*median(f[1])/median(f[0]):.6f}")
