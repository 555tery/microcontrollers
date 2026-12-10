module timing_v17(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v17 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.BANKED(0),.PARALLEL_ALU(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v18(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v17 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.BANKED(1),.PARALLEL_ALU(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v19(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v17 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.BANKED(1),.PARALLEL_ALU(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v20(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v17 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.BANKED(0),.PARALLEL_ALU(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
