`timescale 1ns/1ps
module tb_program_audit;
    parameter IMAGE="";
    parameter SEED=90210;
    reg c0=0,c1=0,rst=1;
    reg [15:0] adc=0;
    wire [15:0] a0,a1,v0,v1,ir0,ir1;
    wire h0,h1,retire;
    wire [2:0] phase0;
    wire [4:0] op0,op1;
    wire [6:0] adr0,adr1;
    microcontroller_v0 #(.MEM_INIT_FILE(IMAGE),.ADC_ADDR(127)) base(
      .clk(c0),.rst(rst),.adc(adc),.reg1(a0),.vga(v0),.halt_flag(h0),
      .clock_cycle(phase0),.IR(ir0),.OPC(op0),.OPR(adr0));
    microcontroller_v25 #(.MEM_INIT_FILE(IMAGE),.ADC_ADDR(127),.MODE(0)) fast(
      .clk(c1),.rst(rst),.adc(adc),.reg1(a1),.vga(v1),.halt_flag(h1),
      .retired(retire),.IR(ir1),.OPC(op1),.OPR(adr1));
    task tick0; begin #5;c0=1;#5;c0=0;end endtask
    task tick1; begin #5;c1=1;#5;c1=0;end endtask
    integer seed=SEED, n,j,k,cycles,total=0;
    initial begin
      tick0;tick1;rst=0;
      for(n=0;n<256;n=n+1) begin
        adc=$random(seed);
        if(h0 || h1) $fatal(1,"unexpected halt");
        for(j=0;j<8;j=j+1) tick0;
        if(phase0!==0) $fatal(1,"baseline phase");
        cycles=0;
        begin : wait_retire
          for(j=0;j<4;j=j+1) begin
            tick1;cycles=cycles+1;
            if(retire===1) disable wait_retire;
          end
        end
        if(retire!==1) $fatal(1,"no retirement");
        total=total+cycles;
        if({a0,v0,h0,base.PC,ir0,op0,adr0} !== {a1,v1,h1,fast.PC,ir1,op1,adr1})
          $fatal(1,"state divergence n=%0d",n);
        for(k=0;k<128;k=k+1)
          if(base.mem[k]!==fast.mem[k]) $fatal(1,"memory divergence n=%0d address=%0d",n,k);
      end
      $display("AUDIT_PASS instructions=256 baseline_cycles=2048 optimized_cycles=%0d seed=%0d",total,SEED);
      $finish;
    end
endmodule
