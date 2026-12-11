import json,re
from statistics import median
from pathlib import Path
root=Path("results/audit")
for p in ("arithmetic","logic","shifts","data_hazard","code_write","mixed"):
    cycles=set()
    for s in (90210,193841,791923):
        line=(root/f"{p}-test-{s}.txt").read_text()
        cycles.add(int(re.search(r"optimized_cycles=(\d+)",line)[1]))
    assert len(cycles)==1
    n=cycles.pop()
    for v in (0,25):
        fs=[]
        for s in range(1,5):
            d=json.loads((root/f"{p}-v{v}-s{s}.json").read_text())
            assert len(d["fmax"])==1
            assert all(x["used"]<=x["available"] for x in d["utilization"].values())
            fs.append(next(iter(d["fmax"].values()))["achieved"])
        c=2048 if v==0 else n
        print(f"AUDIT {p} V{v} cycles={c} Fmax_median={median(fs):.3f} MIPS_median={median(fs)*256/c:.3f} MIPS_best={max(fs)*256/c:.3f}")
