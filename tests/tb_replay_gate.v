`timescale 1ns/1ps
module tb_replay_gate;
    parameter IMAGE="";
    parameter SEED=90210;
    parameter CODE_INPUT=0;
    reg c0=0,clk=0,rst=1,load_we=0;
    reg [6:0] load_addr=0;
    reg [15:0] load_data=0,adc=0;
    reg [15:0] image[0:127];
    wire [15:0] a0,v0,ir0,a1,v1,ir1,ag,vg,irg,d1,dg;
    wire h0,h1,hg,r1,rg,w1,wg;
    wire [4:0] op0,op1,opg;
    wire [6:0] adr0,adr1,adrg,wa1,wag;
    wire [5:0] pc1,pcg;
    wire [2:0] phase0;
    microcontroller_v0 #(.ADC_ADDR(127)) base(.clk(c0),.rst(rst),.adc(adc),
      .reg1(a0),.vga(v0),.halt_flag(h0),.clock_cycle(phase0),.IR(ir0),.OPC(op0),.OPR(adr0));
    audit_top rtl(.clk(clk),.rst(rst),.adc(adc),.load_we(load_we),.load_addr(load_addr),
      .load_data(load_data),.vga(v1),.acc(a1),.ir(ir1),.halted(h1),.retired(r1),
      .op(op1),.opr(adr1),.pc(pc1),.write_valid(w1),.write_addr(wa1),.write_data(d1));
    audit_gate gate(.clk(clk),.rst(rst),.adc(adc),.load_we(load_we),.load_addr(load_addr),
      .load_data(load_data),.vga(vg),.acc(ag),.ir(irg),.halted(hg),.retired(rg),
      .op(opg),.opr(adrg),.pc(pcg),.write_valid(wg),.write_addr(wag),.write_data(dg));
    task tick0; begin #5;c0=1;#5;c0=0;end endtask
    task tick;
      begin
        #5;
        if(w1!==wg || (w1===1 && {wa1,d1} !== {wag,dg}))
          $fatal(1,"gate write trace mismatch");
        clk=1;#5;clk=0;#1;
        if({a1,v1,ir1,h1,r1,op1,adr1,pc1} !== {ag,vg,irg,hg,rg,opg,adrg,pcg})
          $fatal(1,"gate vs RTL state divergence");
      end
    endtask
    integer seed=SEED,n,j,k,cycles,total=0,opcode;
    initial begin
      $readmemh(IMAGE,image);
      tick0;tick;
      for(k=0;k<128;k=k+1) begin
        base.mem[k]=image[k];
        load_we=1;load_addr=k;load_data=image[k];tick;
      end
      load_we=0;rst=0;
      for(n=0;n<256;n=n+1) begin
        adc=$random(seed);
        if(CODE_INPUT==1) begin
          opcode=(n/4)%12;
          if(opcode>=4) opcode=opcode+1;
          adc=(opcode<<7)|(adc&16'h007f);
        end else if(CODE_INPUT==2) adc=adc&16'h007f;
        if(h0 || h1) $fatal(1,"unexpected halt");
        for(j=0;j<8;j=j+1) tick0;
        if(phase0!==0) $fatal(1,"baseline phase");
        cycles=0;
        begin : wait_retire
          for(j=0;j<4;j=j+1) begin
            tick;cycles=cycles+1;
            if(r1===1) disable wait_retire;
          end
        end
        if(r1!==1) $fatal(1,"no retirement");
        total=total+cycles;
        if({a0,v0,h0,base.PC,ir0,op0,adr0} !== {a1,v1,h1,pc1,ir1,op1,adr1})
          $fatal(1,"reference divergence n=%0d",n);
        for(k=0;k<128;k=k+1)
          if(base.mem[k]!==rtl.cpu.mem[k]) $fatal(1,"RTL memory divergence n=%0d addr=%0d",n,k);
      end
      $display("GENERIC_GATE_PASS instructions=256 cycles=%0d seed=%0d image=%s",total,SEED,IMAGE);
      $finish;
    end
endmodule
