`timescale 1ns/1ps
module tb_groupalu_timing;
    parameter MODE=0;
    parameter SHADOW=0;
    parameter ADDER=0;
    parameter TRUTH=0;
    reg clk=0,rst=1;
    reg [15:0] adc=0;
    wire [15:0] vga,acc;
    wire halted,retired;
    microcontroller_v34 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.MODE(MODE),.SHADOW(SHADOW),.ADDER(ADDER),.TRUTH(TRUTH))
      cpu(.clk(clk),.rst(rst),.adc(adc),.vga(vga),.reg1(acc),.halt_flag(halted),.retired(retired));
    task tick; begin #5;clk=1;#5;clk=0;end endtask
    integer i,j,cycles,count;
    reg [15:0] expected;
    initial begin
        tick;rst=0;cycles=0;
        for(i=0;i<64;i=i+1) begin
            adc=16'hfff0+i;expected=adc+16'd7;count=0;
            while(count<4) begin
                tick;cycles=cycles+1;
                if(retired) count=count+1;
                if(cycles>500) $fatal(1,"timeout");
            end
            if(vga!==expected || acc!==expected || halted!==0 || cpu.mem[65]!==expected)
                $fatal(1,"benchmark mismatch iteration %d",i);
        end
        if(cycles!=259) $fatal(1,"unexpected cycles %d",cycles);
        $display("PASS GROUPALU mode=%0d shadow=%0d adder=%0d truth=%0d instructions=256 cycles=%0d",MODE,SHADOW,ADDER,TRUTH,cycles);
        $finish;
    end
endmodule
