from pathlib import Path
out=Path("results/generic")
out.mkdir(parents=True,exist_ok=True)
for v, source, params in [
    (25,25,".ADC_ADDR(127),.MODE(0)"),
    (37,34,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1)"),
    (40,40,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0)"),
    (41,40,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(1)"),
    (42,40,".ADC_ADDR(127),.MODE(0),.SHADOW(0),.ADDER(0),.TRUTH(0),.SKIP_SAME(0)"),
    (43,40,".ADC_ADDR(127),.MODE(0),.SHADOW(0),.ADDER(0),.TRUTH(0),.SKIP_SAME(1)"),
    (48,48,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.REPAIR_PORT(0)"),
    (49,48,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.REPAIR_PORT(1)"),
    (50,48,".ADC_ADDR(127),.MODE(0),.SHADOW(0),.ADDER(0),.TRUTH(0),.SKIP_SAME(0),.REPAIR_PORT(0)"),
    (51,48,".ADC_ADDR(127),.MODE(0),.SHADOW(0),.ADDER(0),.TRUTH(0),.SKIP_SAME(0),.REPAIR_PORT(1)"),
    (52,52,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0)"),
    (53,52,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(2),.EARLY_VGA(0)"),
    (54,52,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(1)"),
    (55,52,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(2),.EARLY_VGA(1)"),
    (56,56,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0)"),
    (57,56,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(2),.ADC_PARALLEL(0)"),
    (58,56,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(1)"),
    (59,56,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(2),.ADC_PARALLEL(1)"),
    (60,60,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(1)"),
    (61,60,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(2)"),
    (62,60,".ADC_ADDR(127),.MODE(2),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(1)"),
    (63,60,".ADC_ADDR(127),.MODE(2),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(2)"),
    (64,64,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0)"),
    (65,65,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0)"),
    (66,66,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0)"),
    (67,67,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0)"),
    (68,68,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.UNIFIED(0)"),
    (69,68,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.UNIFIED(1)"),
    (70,68,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.UNIFIED(2)"),
    (71,68,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.UNIFIED(3)"),
    (72,72,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1)"),
    (73,72,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(2)"),
    (74,72,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(3)"),
    (75,75,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(1)"),
    (76,75,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(2),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(1)"),
    (77,75,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(3),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(1)"),
    (78,78,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.SPLIT(4),.CARRY_STYLE(0)"),
    (79,78,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.SPLIT(8),.CARRY_STYLE(0)"),
    (80,78,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.SPLIT(12),.CARRY_STYLE(0)"),
    (81,78,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.SPLIT(4),.CARRY_STYLE(1)"),
    (82,78,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.SPLIT(8),.CARRY_STYLE(1)"),
    (83,78,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.SPLIT(12),.CARRY_STYLE(1)"),
    (84,84,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.SPARSE(0),.FOLD(0)"),
    (85,84,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.SPARSE(1),.FOLD(0)"),
    (86,84,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.SPARSE(0),.FOLD(1)"),
    (87,84,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.SPARSE(1),.FOLD(1)"),
    (88,88,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_STORE(1),.DIRECT_BANK(0)"),
    (89,89,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_STORE(1),.DIRECT_BANK(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(1)"),
    (90,88,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_STORE(0),.DIRECT_BANK(1)"),
    (91,89,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_STORE(0),.DIRECT_BANK(1),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(1)"),
    (92,88,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_STORE(1),.DIRECT_BANK(1)"),
    (93,89,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_STORE(1),.DIRECT_BANK(1),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(1)"),
    (94,94,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_MATCH(1),.FLAT_FORWARD(0)"),
    (95,95,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_MATCH(1),.FLAT_FORWARD(0),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(1)"),
    (96,94,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_MATCH(0),.FLAT_FORWARD(1)"),
    (97,95,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_MATCH(0),.FLAT_FORWARD(1),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(1)"),
    (98,94,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_MATCH(1),.FLAT_FORWARD(1)"),
    (99,95,".ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1),.SKIP_SAME(0),.BANK_BITS(1),.EARLY_MATCH(1),.FLAT_FORWARD(1),.MASK_MODE(1),.EARLY_VGA(0),.OUTPUT_MUX(1),.ADC_PARALLEL(0),.CARRY_FORM(1)")
]:
    s=Path(f"rtl/optimized/microcontroller_v{source}.v").read_text()
    s=s.replace(f"module microcontroller_v{source} ", "module audit_cpu ",1)
    s=s.replace("input wire clk,rst, input wire [15:0] adc,",
      """input wire clk,rst, input wire [15:0] adc,
    input wire load_we, input wire [6:0] load_addr, input wire [15:0] load_data,
    output wire [5:0] audit_pc, output wire audit_write,
    output wire [6:0] audit_addr, output wire [15:0] audit_data,""",1)
    needle="    always @(posedge clk)\n        if(!rst && !halt_flag && wr) mem[addr]<=reg1;"
    assert s.count(needle)==1
    s=s.replace(needle,"""    assign audit_pc=PC;
    assign audit_write=rst ? load_we : (!halt_flag && wr);
    assign audit_addr=rst ? load_addr : addr;
    assign audit_data=rst ? load_data : reg1;
    always @(posedge clk)
        if(rst && load_we) mem[load_addr]<=load_data;
        else if(!rst && !halt_flag && wr) mem[addr]<=reg1;""")
    # No program or data image in the hardware synthesized by this test.
    s=s.replace('initial if(MEM_INIT_FILE!="") $readmemh(MEM_INIT_FILE,mem);','')
    assert '$readmemh' not in s
    (out/f"cpu{v}.v").write_text(s)
    (out/f"top{v}.v").write_text(f"""module audit_top(
    input clk,rst,input [15:0] adc,input load_we,input [6:0] load_addr,input [15:0] load_data,
    output [15:0] vga,acc,ir,output halted,retired,
    output [4:0] op,output [6:0] opr,output [5:0] pc,
    output write_valid,output [6:0] write_addr,output [15:0] write_data);
    audit_cpu #({params}) cpu(.clk(clk),.rst(rst),.adc(adc),.load_we(load_we),
      .load_addr(load_addr),.load_data(load_data),.vga(vga),.reg1(acc),.halt_flag(halted),
      .IR(ir),.OPC(op),.OPR(opr),.retired(retired),.audit_pc(pc),.audit_write(write_valid),
      .audit_addr(write_addr),.audit_data(write_data));
endmodule
""")
