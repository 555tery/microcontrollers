module timing_v29(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v29 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(1),.SHADOW(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v30(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v29 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(0),.SHADOW(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v31(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v29 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(1),.SHADOW(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v32(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v29 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(2),.SHADOW(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v33(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v29 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(2),.SHADOW(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
