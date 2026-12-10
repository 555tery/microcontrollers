module timing_v21(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v21 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.BANK_BITS(3),.PARALLEL_ALU(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v22(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v21 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.BANK_BITS(4),.PARALLEL_ALU(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v23(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v21 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.BANK_BITS(2),.PARALLEL_ALU(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v24(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v21 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.BANK_BITS(3),.PARALLEL_ALU(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
