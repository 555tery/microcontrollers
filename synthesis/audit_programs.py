import random
from pathlib import Path
out=Path("results/audit")
out.mkdir(parents=True,exist_ok=True)
def ins(op,a=0): return (op<<7)|a
programs={
 "arithmetic":[ins(1),ins(5,64),ins(6,66),ins(2)],
 "logic":[ins(3,127),ins(12,64),ins(10,66),ins(11,67)],
 "shifts":[ins(3,127),ins(7),ins(8),ins(9)],
 "data_hazard":[ins(3,127),ins(4,64),ins(5,64),ins(6,64)],
 "code_write":[ins(3,64),ins(4,3),ins(5,65),ins(0)],
 "mixed":[ins(3,64),ins(6,127),ins(4,65),ins(12,65)],
}
for n,(name,code) in enumerate(programs.items()):
    rng=random.Random(74193+n)
    words=[rng.randrange(65536) for _ in range(128)]
    words[:4]=code
    if name=="code_write": words[64]=0 # writes a valid NOP to instruction address 3
    path=out/f"{name}.hex"
    path.write_text("".join(f"{word:04x}\n" for word in words))
    for v in (0,25):
        mode=", .MODE(0)" if v==25 else ""
        (out/f"{name}-v{v}.v").write_text(f'''module timing_audit(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v{v} #(.MEM_INIT_FILE("{path}"), .ADC_ADDR(127){mode})
       cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
''')
