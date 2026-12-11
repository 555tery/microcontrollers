import json
from pathlib import Path
from statistics import median
for v in (25,37):
    fs=[]
    for s in range(1,5):
        d=json.loads(Path(f"results/generic/v{v}-s{s}.json").read_text())
        assert len(d["fmax"])==1
        assert all(x["used"]<=x["available"] for x in d["utilization"].values())
        fs.append(next(iter(d["fmax"].values()))["achieved"])
    print(f"GENERIC V{v} Fmax median={median(fs):.3f} best={max(fs):.3f} MIPS ordinary={median(fs)*256/259:.3f} code_write={median(fs)*256/451:.3f}")
