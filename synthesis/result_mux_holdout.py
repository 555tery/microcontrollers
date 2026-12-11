import os,random
from pathlib import Path
# Chosen from the execution ID, not the fixed historical benchmark.
# Save exact seed and generated images for reproduction.
seed=int(os.environ.get("GITHUB_RUN_ID","4291341"))
rng=random.Random(seed)
out=Path("results/audit")
(out/"holdout-seed.txt").write_text(str(seed)+"\n")
for k in range(4):
    words=[rng.randrange(65536) for _ in range(128)]
    # Nonhalting programs for the 256-retirement harness. No code stores here;
    # dynamic code stores and HALT are covered by existing separate suites.
    for i in range(4):
        op=rng.randrange(13)
        addr=rng.randrange(4 if op==4 else 0,128)
        words[i]=(rng.randrange(16)<<12)|(op<<7)|addr
    (out/f"holdout{k}.hex").write_text("".join(f"{word:04x}\n" for word in words))
print("RESULT_MUX_HOLDOUT_SEED",seed)
