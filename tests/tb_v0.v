`timescale 1ns/1ps
module tb_v0;
    reg clk=0, rst=1;
    reg [15:0] adc=0;
    wire [15:0] vga,reg1,IR;
    wire [2:0] clock_cycle;
    wire [11:0] MAR;
    wire [4:0] OPC;
    wire [6:0] OPR;
    wire IRE,DWE,DRE,halt_flag;
    microcontroller_v0 dut (clk,rst,adc,vga,clock_cycle,MAR,IR,OPC,OPR,IRE,DWE,DRE,reg1,halt_flag);
    always #5 clk=~clk;
    integer tests=0;
    function [15:0] ins;
        input [4:0] op;
        input [6:0] addr;
        begin ins={4'b0,op,addr}; end
    endfunction
    task tick;
        begin @(posedge clk); #1; end
    endtask
    task setup;
        integer i;
        begin
            @(negedge clk); rst=1;
            tick;
            @(negedge clk);
            for(i=0;i<128;i=i+1) dut.mem[i]=0;
            rst=0;
        end
    endtask
    task instruction;
        input [4:0] op;
        input [6:0] addr;
        input [5:0] pc_expected;
        integer k;
        begin
            for(k=0;k<8;k=k+1) begin
                tick;
                if(clock_cycle !== ((k+1)%8)) $fatal(1,"phase mismatch");
                if(IRE !== (k==0) || DRE !== (k==3) ||
                   DWE !== (k==5 && op==5'h04)) $fatal(1,"memory enable mismatch phase %0d",k);
                if(k==0 && MAR !== {6'b0,pc_expected}) $fatal(1,"fetch address");
                if(k==2 && (OPC !== op || OPR !== addr || IR !== ins(op,addr))) $fatal(1,"decode mismatch");
                if(k==3 && MAR !== {5'b0,addr}) $fatal(1,"data address");
            end
        end
    endtask
    task check_case;
        input [4:0] op;
        input [15:0] a,b,expected;
        begin
            setup;
            dut.mem[0]=ins(5'h03,7'd64);
            dut.mem[1]=ins(op,7'd65);
            dut.mem[2]=ins(5'h1f,7'd0);
            dut.mem[64]=a; dut.mem[65]=b;
            instruction(5'h03,7'd64,0);
            if(reg1 !== a) $fatal(1,"LOAD");
            instruction(op,7'd65,1);
            if(reg1 !== expected) $fatal(1,"ALU op %h expected %h got %h",op,expected,reg1);
            if(op==5'h04 && dut.mem[65] !== a) $fatal(1,"STORE");
            instruction(5'h1f,7'd0,2);
            if(!halt_flag || vga !== expected) $fatal(1,"HALT");
            tick;
            if(clock_cycle!==0 || !halt_flag || reg1!==expected) $fatal(1,"halt not stable");
            tests=tests+1;
        end
    endtask
    initial begin
        check_case(5'h00,10,35,10);
        check_case(5'h01,10,35,11);
        check_case(5'h02,10,35,9);
        check_case(5'h03,10,35,35);
        check_case(5'h04,10,35,10);
        check_case(5'h05,10,35,45);
        check_case(5'h06,10,35,16'hffe7);
        check_case(5'h07,10,35,20);
        check_case(5'h08,40,35,20);
        check_case(5'h09,16'h000a,0,16'hfff5);
        check_case(5'h0a,10,25,8);
        check_case(5'h0b,10,25,27);
        check_case(5'h0c,10,25,19);
        check_case(5'h01,16'hffff,0,0);
        check_case(5'h02,0,0,16'hffff);
        check_case(5'h05,16'hffff,1,0);
        check_case(5'h07,16'h8000,0,0);
        check_case(5'h08,16'h8000,0,16'h4000);
        check_case(5'h1e,123,0,123);
        setup;
        dut.mem[0]=ins(5'h03,64); dut.mem[64]=10;
        dut.mem[1]=ins(5'h07,0);
        dut.mem[2]=ins(5'h07,0);
        dut.mem[3]=ins(5'h00,0);
        instruction(5'h03,64,0); instruction(5'h07,0,1);
        instruction(5'h07,0,2); instruction(5'h00,0,3);
        if(dut.PC!==0 || vga!==40 || halt_flag) $fatal(1,"wrap");
        tests=tests+1;
        $display("PASS: %0d scenarios, all 14 documented opcodes exercised; 8 clocks/instruction",tests);
        $finish;
    end
    initial begin #100000; $fatal(1,"timeout"); end
endmodule
