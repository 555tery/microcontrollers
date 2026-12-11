from pathlib import Path
import random
out=Path("results/audit")
def ins(op,a=0): return (op<<7)|a
# Each changes the executable word every iteration via runtime ADC input,
# except self-write, which deliberately uses a STORE instruction as data.
for name,code in {
 "change_next":[ins(3,127),ins(4,2),ins(0),ins(0)],
 "change_two":[ins(3,127),ins(4,3),ins(0),ins(0)],
 "change_three":[ins(3,127),ins(0),ins(0),ins(4,2)],
 "change_self":[ins(3,64),ins(4,1),ins(5,65),ins(0)],
}.items():
    rng=random.Random(38491+len(name))
    words=[rng.randrange(65536) for _ in range(128)]
    words[:4]=code
    if name=="change_self": words[64]=ins(4,1)
    (out/f"{name}.hex").write_text("".join(f"{word:04x}\n" for word in words))
