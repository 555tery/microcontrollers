module timing_v25(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v25 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v26(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v25 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v27(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v25 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(2))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v28(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v25 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(3))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
