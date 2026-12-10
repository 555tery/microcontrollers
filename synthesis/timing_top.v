// Identical external ports and initial program for both timing builds.
// Debug outputs excluded; accumulator is exposed to prevent dead logic.
module timing_v0(input clk, rst, input [15:0] adc,
                 output [15:0] vga, acc, output halted);
    microcontroller_v0 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
module timing_v1(input clk, rst, input [15:0] adc,
                 output [15:0] vga, acc, output halted);
    microcontroller_v1 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule

module timing_v2(input clk, rst, input [15:0] adc,
                 output [15:0] vga, acc, output halted);
    microcontroller_v2 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule

module timing_v3(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v3 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.SPLIT_ADC(0))
    cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule

module timing_v4(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v3 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.SPLIT_ADC(1))
    cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule

module timing_v5(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v5 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.SHARED_ALU(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule

module timing_v6(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v5 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.SHARED_ALU(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule

module timing_v7(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v7 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.SHARED_ALU(0),.PREDECODE(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule

module timing_v8(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v7 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.SHARED_ALU(1),.PREDECODE(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule

module timing_v9(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v7 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.SHARED_ALU(0),.PREDECODE(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule

module timing_v10(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v10 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.SHARED_ALU(0),.PREDECODE(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule

module timing_v11(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v10 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.SHARED_ALU(1),.PREDECODE(0))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule

module timing_v12(input clk,rst,input [15:0] adc,output [15:0] vga,acc,output halted);
    microcontroller_v10 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.SHARED_ALU(0),.PREDECODE(1))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted));
endmodule
