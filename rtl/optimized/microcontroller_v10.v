// Three-stage pipeline: fetch, operand read, execute/retire.
// Flush on writes to executable addresses; forward data writes to operand stage.
module microcontroller_v10 #(
    parameter MEM_INIT_FILE="", parameter integer ADC_ADDR=-1,
    parameter integer SHARED_ALU=0, parameter integer PREDECODE=0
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
    reg eadc;
    wire [4:0] op=eword[11:7];
    wire [6:0] addr=eword[6:0], faddr=fword[6:0];
    wire [31:0] flags=PREDECODE ? decoded : (32'b1<<op);
    wire wr=evalid && flags[4];
    wire flush=wr && addr<4;
    wire [15:0] operand=eadc ? adc : edata;
    wire sub=flags[2] || flags[6];
    wire [15:0] b=(flags[1] || flags[2]) ? 16'd1 : operand;
    wire [16:0] sum={reg1,1'b1}+{(b^{16{sub}}),sub};
    reg [15:0] next_acc;
    always @* begin
        next_acc=reg1;
        case(op)
            5'h01: next_acc=SHARED_ALU?sum[16:1]:reg1+16'd1;
            5'h02: next_acc=SHARED_ALU?sum[16:1]:reg1-16'd1;
            5'h03: next_acc=operand;
            5'h05: next_acc=SHARED_ALU?sum[16:1]:reg1+operand;
            5'h06: next_acc=SHARED_ALU?sum[16:1]:reg1-operand;
            5'h07: next_acc=reg1<<1;
            5'h08: next_acc=reg1>>1;
            5'h09: next_acc=~reg1;
            5'h0a: next_acc=reg1&operand;
            5'h0b: next_acc=reg1|operand;
            5'h0c: next_acc=reg1^operand;
            default: ;
        endcase
        if(PREDECODE) begin
            next_acc=({16{flags[1]}}&(reg1+16'd1)) |
                     ({16{flags[2]}}&(reg1-16'd1)) |
                     ({16{flags[3]}}&operand) |
                     ({16{flags[5]}}&(reg1+operand)) |
                     ({16{flags[6]}}&(reg1-operand)) |
                     ({16{flags[7]}}&(reg1<<1)) |
                     ({16{flags[8]}}&(reg1>>1)) |
                     ({16{flags[9]}}&(~reg1)) |
                     ({16{flags[10]}}&(reg1&operand)) |
                     ({16{flags[11]}}&(reg1|operand)) |
                     ({16{flags[12]}}&(reg1^operand)) |
                     ({16{!(|(flags&32'h00001fee))}}&reg1);
        end
    end
    initial if(MEM_INIT_FILE!="") $readmemh(MEM_INIT_FILE,mem);
    always @(posedge clk)
        if(!rst && !halt_flag && wr) mem[addr]<=reg1;
    always @(posedge clk) begin
        if(rst) begin
            PC<=0; fetch_pc<=0; fvalid<=0; evalid<=0;
            fword<=0; eword<=0; edata<=0; decoded<=0; eadc<=0;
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
                        edata<=(wr && addr==faddr)?reg1:mem[faddr];
                        eadc<=ADC_ADDR>=0 && {25'b0,faddr}==ADC_ADDR;
                    end
                end
            end
        end
    end
endmodule
