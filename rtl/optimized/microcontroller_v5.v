module microcontroller_v5 #(
    parameter MEM_INIT_FILE="", parameter integer ADC_ADDR=-1,
    parameter integer SHARED_ALU=0
)(
    input wire clk,rst, input wire [15:0] adc,
    output reg [15:0] vga,reg1, output reg halt_flag,
    output reg [15:0] IR, output reg [4:0] OPC,
    output reg [6:0] OPR, output reg retired
);
    reg [5:0] PC;
    reg [15:0] mem[0:127];
    wire [15:0] word=mem[{1'b0,PC}];
    wire [4:0] op=word[11:7];
    wire [6:0] addr=word[6:0];
    wire [15:0] operand=(ADC_ADDR>=0 && {25'b0,addr}==ADC_ADDR)?adc:mem[addr];
    wire sub=(op==2 || op==6);
    wire [15:0] b=(op==1 || op==2)?16'd1:operand;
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
    end
    initial if(MEM_INIT_FILE!="") $readmemh(MEM_INIT_FILE,mem);
    always @(posedge clk)
        if(!rst && !halt_flag && op==4) mem[addr]<=reg1;
    always @(posedge clk) begin
        if(rst) begin
            PC<=0; IR<=0; OPC<=0; OPR<=0;
            reg1<=0; vga<=0; halt_flag<=0; retired<=0;
        end else begin
            retired<=0;
            if(!halt_flag) begin
                IR<=word; OPC<=op; OPR<=addr;
                reg1<=next_acc; retired<=1;
                if(op==31) begin halt_flag<=1; vga<=next_acc; end
                else if(PC==3) begin PC<=0; vga<=next_acc; end
                else PC<=PC+6'd1;
            end
        end
    end
endmodule
