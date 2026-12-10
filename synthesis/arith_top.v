module timing_v13(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v13 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.ALU_MODE(0),.RETIME(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v14(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v13 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.ALU_MODE(1),.RETIME(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v15(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v13 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.ALU_MODE(2),.RETIME(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v16(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v13 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.ALU_MODE(0),.RETIME(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
