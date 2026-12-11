`timescale 1ns/1ps
module tb_split_carry;
    parameter MODE=0;
    parameter SHADOW=0;
    parameter ADDER=0;
    parameter TRUTH=1;
    parameter SKIP_SAME=0;
    parameter SPLIT=8;
    parameter CARRY_STYLE=0;
    reg c0=0,c1=0,rst=1;
    reg [15:0] adc=0;
    wire [15:0] a0,a1,v0,v1,ir0,ir1;
    wire h0,h1;
    wire [2:0] p0;
    wire retire;
    wire [4:0] op0,op1;
    wire [6:0] adr0,adr1;
    microcontroller_v0 #(.ADC_ADDR(126)) base(.clk(c0),.rst(rst),.adc(adc),.vga(v0),
       .reg1(a0),.halt_flag(h0),.clock_cycle(p0),.IR(ir0),.OPC(op0),.OPR(adr0));
    microcontroller_v78 #(.ADC_ADDR(126),.MODE(MODE),.SHADOW(SHADOW),.ADDER(ADDER),.TRUTH(TRUTH),.SKIP_SAME(SKIP_SAME),.SPLIT(SPLIT),.CARRY_STYLE(CARRY_STYLE)) fast(.clk(c1),.rst(rst),.adc(adc),.vga(v1),
       .reg1(a1),.halt_flag(h1),.retired(retire),.IR(ir1),.OPC(op1),.OPR(adr1));
    integer seed=1234567;
    integer retired=0,total0=0,total1=0,two=0,three=0;
    integer i,j,k,m,q,steps;
    function [15:0] ins;
        input [4:0] op; input [6:0] addr;
        begin ins={4'b0,op,addr}; end
    endfunction
    task tick0; begin #5;c0=1;#5;c0=0; end endtask
    task tick1; begin #5;c1=1;#5;c1=0; end endtask
    task poke;
        input integer addr; input [15:0] val;
        begin base.mem[addr]=val;fast.mem[addr]=val;end
    endtask
    task setup;
        integer n;
        begin
            rst=1;tick0;tick1;rst=0;
            for(n=0;n<128;n=n+1) poke(n,$random(seed));
        end
    endtask
    task compare_state;
        integer n;
        begin
            if ({a0,v0,h0,base.PC,ir0,op0,adr0} !== {a1,v1,h1,fast.PC,ir1,op1,adr1})
                $fatal(1,"state divergence after %0d retired instructions: pc %d/%d acc %h/%h op %h/%h",retired,base.PC,fast.PC,a0,a1,op0,op1);
            for(n=0;n<128;n=n+1)
                if(base.mem[n] !== fast.mem[n]) $fatal(1,"memory divergence at %0d",n);
        end
    endtask
    task step;
        integer n,cycles,expected;
        begin
            if(h0 || h1) $fatal(1,"unexpected halt before step");
            adc=$random(seed); // stable during both versions' instruction
            for(n=0;n<8;n=n+1) tick0;
            if(p0!==0) $fatal(1,"baseline did not retire after 8 cycles");
            cycles=1;
            begin : check_bubbles
                reg [15:0] previous_vga;
                previous_vga=v1;
                tick1;
                while(retire!==1 && cycles<4) begin
                    if(v1!==previous_vga) $fatal(1,"output changed without retirement");
                    tick1;cycles=cycles+1;
                end
            end
            if(retire!==1) $fatal(1,"instruction did not retire");
            retired=retired+1;total0=total0+8;total1=total1+cycles;
            compare_state;
        end
    endtask
    initial begin
        // Every opcode (including reserved) with every operand address.
        // Random initial data; upper instruction bits independently randomized.
        for(i=0;i<32;i=i+1) begin
            for(j=0;j<128;j=j+1) begin
                setup;
                poke(0,ins(3,127));
                poke(1,ins(i,j) | ($random(seed)&16'hf000));
                poke(2,ins(31,0));
                step;step;
                if(!h0) step;
            end
        end
        $display("EXHAUSTIVE_OPCODE_ADDRESS_PAIRS=4096");
        // Self-modifying code: replace the next instruction by HALT.
        setup;poke(0,ins(3,127));poke(127,ins(31,0));
        poke(1,ins(4,2));poke(2,ins(1,0));step;step;step;
        if(!h0) $fatal(1,"self modification did not halt");
        // Directed store/read hazards: write immediately preceding or two instructions before read.
        setup;poke(0,ins(3,127));poke(127,16'h1234);
        poke(1,ins(4,64));poke(2,ins(3,64));poke(3,ins(5,64));
        step;step;step;step;step;step;step;step;
        setup;poke(0,ins(3,127));poke(127,16'hfedc);
        poke(1,ins(4,64));poke(2,ins(1,0));poke(3,ins(3,64));
        step;step;step;step;step;step;step;step;
        // Code write at distances 1 and 2, including wrap; ensure fresh instruction is executed.
        setup;poke(0,ins(3,127));poke(127,ins(31,0));
        poke(1,ins(4,3));poke(2,ins(0,0));poke(3,ins(1,0));
        step;step;step;step;
        if(!h0) $fatal(1,"two-ahead code store failed");
        setup;poke(0,ins(3,127));poke(127,ins(31,0));
        poke(1,ins(0,0));poke(2,ins(0,0));poke(3,ins(4,0));
        step;step;step;step;step;
        if(!h0) $fatal(1,"wrap code store failed");
        // Explicit external ADC with each arithmetic/logical operand instruction.
        for(i=0;i<32;i=i+1) begin
            setup;poke(0,ins(3,127));poke(127,16'hffff);
            poke(1,ins(i,126));poke(2,ins(31,0));
            step;step;if(!h0) step;
        end
        // Carry chains crossing each nibble/byte boundary, and modulo overflow.
        for(i=1;i<=16;i=i+1) begin
            setup;poke(0,ins(3,127));poke(127,(16'h0001<<i)-1);
            poke(1,ins(5,125));poke(125,16'h0001);
            poke(2,ins(6,125));poke(3,ins(31,0));
            step;step;step;step;
            setup;poke(0,ins(3,127));poke(127,16'h0000);
            poke(1,ins(6,125));poke(125,(16'h0001<<i)-1);
            poke(2,ins(5,125));poke(3,ins(31,0));
            step;step;step;step;
        end
        // Overwrite each code location from every STORE PC, with both unchanged and changed words.
        for(i=0;i<4;i=i+1) begin
            for(j=0;j<4;j=j+1) begin
                setup;
                for(m=0;m<4;m=m+1) poke(m,ins(0,0));
                poke((i+3)%4,ins(3,125));
                poke(i,ins(4,j));
                poke(125,ins(1,0));
                for(q=0;q<32;q=q+1) begin
                    step;
                    if(h0) $fatal(1,"unexpected halt in directed replay");
                end
            end
        end
        // Exercise every possible position of a carry or borrow, including
        // all split boundaries, in RAM arithmetic and unary arithmetic.
        for(i=1;i<=16;i=i+1) begin
            setup;poke(0,ins(3,125));poke(125,(16'h0001<<i)-1);
            poke(1,ins(5,124));poke(124,16'h0001);
            poke(2,ins(6,124));poke(3,ins(31,0));
            step;step;step;step;
            setup;poke(0,ins(3,125));poke(125,16'h0000);
            poke(1,ins(6,124));poke(124,(16'h0001<<i)-1);
            poke(2,ins(5,124));poke(3,ins(31,0));
            step;step;step;step;
        end
        // Random instruction streams, including wrap and writes to program memory.
        for(k=0;k<200;k=k+1) begin
            setup;
            for(m=0;m<4;m=m+1) poke(m,$random(seed));
            begin : stream
                for(q=0;q<32;q=q+1) begin
                    step;
                    if(h0) disable stream;
                end
            end
        end
        // Verify stable halted state; then reset architectural state on both.
        setup;poke(0,ins(31,0));step;tick0;tick1;compare_state;
        rst=1;tick0;tick1;compare_state;
        $display("PASS retired=%0d baseline_cycles=%0d fast_cycles=%0d mode=%0d shadow=%0d adder=%0d truth=%0d",retired,total0,total1,MODE,SHADOW,ADDER,TRUTH);
        $display("SPEEDUP_AT_EQUAL_CLOCK=%f",1.0*total0/total1);
        $finish;
    end
    initial begin #20000000; $fatal(1,"timeout"); end
endmodule
