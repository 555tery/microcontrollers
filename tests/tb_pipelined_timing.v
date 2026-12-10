`timescale 1ns/1ps
module tb_pipelined_timing;
    parameter SHARED=0;
    parameter PREDECODE=0;
    reg clk=0,rst=1;
    reg [15:0] adc=0;
    wire [15:0] vga,acc;
    wire halted,retired;
    microcontroller_v7 #(.MEM_INIT_FILE("benchmarks/timing.hex"),.ADC_ADDR(127),.SHARED_ALU(SHARED),.PREDECODE(PREDECODE))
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
        if(cycles!=257) $fatal(1,"unexpected cycles %d",cycles);
        $display("PASS PIPE shared=%0d predecode=%0d instructions=256 cycles=%0d",SHARED,PREDECODE,cycles);
        $finish;
    end
endmodule
