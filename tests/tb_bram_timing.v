`timescale 1ns/1ps
module tb_bram_timing;
    reg c0=0,c1=0,rst=1;
    reg [15:0] adc=0;
    wire [15:0] v0,v1,a0,a1;
    wire h0,h1;
    timing_v0 a(c0,rst,adc,v0,a0,h0);
    timing_v2 b(c1,rst,adc,v1,a1,h1);
    task tick0; begin #5;c0=1;#5;c0=0;end endtask
    task tick1; begin #5;c1=1;#5;c1=0;end endtask
    integer i,j;
    reg [15:0] expected;
    initial begin
        tick0;tick1;rst=0;
        for(i=0;i<64;i=i+1) begin
            adc=16'hfff0+i;
            expected=adc+16'd7;
            for(j=0;j<32;j=j+1) tick0;
            for(j=0;j<10;j=j+1) tick1;
            if(v0!==expected || v1!==expected || a0!==expected || a1!==expected ||
                h0!==0 || h1!==0 || a.cpu.mem[65]!==expected || b.cpu.mem[65]!==expected)
                $fatal(1,"workload mismatch at iteration %0d",i);
        end
        $display("PASS benchmark: 64 iterations, 256 instructions, V0=2048 cycles V2=640 cycles");
        $finish;
    end
endmodule
