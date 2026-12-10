// Three-stage pipeline: fetch, operand read, execute/retire.
// Flush on writes to executable addresses; forward data writes to operand stage.
module microcontroller_v13 #(
    parameter MEM_INIT_FILE="", parameter integer ADC_ADDR=-1,
    parameter integer ALU_MODE=0, parameter integer RETIME=0
)(
    input wire clk,rst, input wire [15:0] adc,
    output reg [15:0] vga,reg1, output reg halt_flag,
    output reg [15:0] IR, output reg [4:0] OPC,
    output reg [6:0] OPR, output reg retired
);
    reg [5:0] PC;
    reg [15:0] mem[0:127];
    reg [1:0] fetch_pc;
    reg fvalid,evalid;
    reg [15:0] fword,eword,edata;
    reg [31:0] decoded;
    reg bypass_valid;
    reg [15:0] bypass_data;
    reg eadc;
    wire [4:0] op=eword[11:7];
    wire [6:0] addr=eword[6:0], faddr=fword[6:0];
    wire [31:0] flags=decoded;
    wire wr=evalid && flags[4];
    wire flush=wr && addr<4;
    wire [15:0] operand=eadc ? adc : ((RETIME && bypass_valid) ? bypass_data : edata);
    wire sub=flags[2] || flags[6];
    wire [15:0] b=(flags[1] || flags[2]) ? 16'd1 : operand;
    wire [15:0] bx=b^{16{sub}};
    wire [16:0] native_sum={reg1,1'b1}+{bx,sub};
    wire [15:0] arithmetic;
    genvar k;
    generate
        if(ALU_MODE==1) begin: cla4
            wire [3:0] p,g;
            wire [4:0] c;
            assign c[0]=sub;
            for(k=0;k<4;k=k+1) begin: group
                wire [3:0] x=reg1[4*k+:4], y=bx[4*k+:4];
                wire [4:0] raw={1'b0,x}+{1'b0,y};
                assign p[k]=&(x^y);
                assign g[k]=raw[4];
                assign arithmetic[4*k+:4]=x+y+c[k];
            end
            assign c[1]=g[0]|(p[0]&c[0]);
            assign c[2]=g[1]|(p[1]&g[0])|(p[1]&p[0]&c[0]);
            assign c[3]=g[2]|(p[2]&g[1])|(p[2]&p[1]&g[0])|(p[2]&p[1]&p[0]&c[0]);
            assign c[4]=g[3]|(p[3]&c[3]);
        end else if(ALU_MODE==2) begin: carry_select
            wire [8:0] low={1'b0,reg1[7:0]}+{1'b0,bx[7:0]}+sub;
            wire [7:0] high0=reg1[15:8]+bx[15:8];
            wire [7:0] high1=reg1[15:8]+bx[15:8]+8'd1;
            assign arithmetic={low[8]?high1:high0,low[7:0]};
        end else begin: native
            assign arithmetic=native_sum[16:1];
        end
    endgenerate
    wire arithmetic_op=flags[1]|flags[2]|flags[5]|flags[6];
    wire [15:0] next_acc=({16{arithmetic_op}}&arithmetic) |
                     ({16{flags[3]}}&operand) |
                     ({16{flags[7]}}&(reg1<<1)) |
                     ({16{flags[8]}}&(reg1>>1)) |
                     ({16{flags[9]}}&(~reg1)) |
                     ({16{flags[10]}}&(reg1&operand)) |
                     ({16{flags[11]}}&(reg1|operand)) |
                     ({16{flags[12]}}&(reg1^operand)) |
                     ({16{!(|(flags&32'h00001fee))}}&reg1);
    initial if(MEM_INIT_FILE!="") $readmemh(MEM_INIT_FILE,mem);
    always @(posedge clk)
        if(!rst && !halt_flag && wr) mem[addr]<=reg1;
    always @(posedge clk) begin
        if(rst) begin
            PC<=0; fetch_pc<=0; fvalid<=0; evalid<=0;
            fword<=0; eword<=0; edata<=0; decoded<=0; eadc<=0; bypass_valid<=0; bypass_data<=0;
            IR<=0; OPC<=0; OPR<=0; reg1<=0; vga<=0; halt_flag<=0; retired<=0;
        end else begin
            retired<=0;
            if(!halt_flag) begin
                if(evalid) begin
                    IR<=eword; OPC<=op; OPR<=addr; reg1<=next_acc; retired<=1;
                    if(flags[31]) begin halt_flag<=1; vga<=next_acc; end
                    else if(PC==3) begin PC<=0; vga<=next_acc; end
                    else PC<=PC+6'd1;
                end
                if(evalid && flags[31]) begin
                    fvalid<=0; evalid<=0;
                end else if(flush) begin
                    fetch_pc<=PC[1:0]+2'd1;
                    fvalid<=0; evalid<=0;
                end else begin
                    fword<=mem[{5'b0,fetch_pc}];
                    fetch_pc<=fetch_pc+2'd1;
                    fvalid<=1;
                    evalid<=fvalid;
                    if(fvalid) begin
                        eword<=fword;
                        decoded<=32'b1<<fword[11:7];
                        if(RETIME) begin
                            edata<=mem[faddr];
                            bypass_valid<=wr && addr==faddr;
                            bypass_data<=reg1;
                        end else edata<=(wr && addr==faddr)?reg1:mem[faddr];
                        eadc<=ADC_ADDR>=0 && {25'b0,faddr}==ADC_ADDR;
                    end
                end
            end
        end
    end
endmodule
