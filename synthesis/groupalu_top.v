module timing_v34(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v34 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(1),.TRUTH(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v35(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v34 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(2),.TRUTH(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v36(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v34 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(3),.TRUTH(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v37(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v34 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(0),.TRUTH(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v38(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v34 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(1),.SHADOW(0),.ADDER(2),.TRUTH(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v39(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v34 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(2),.SHADOW(0),.ADDER(0),.TRUTH(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
