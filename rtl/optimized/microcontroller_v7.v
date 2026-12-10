module microcontroller_v7 #(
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
    reg [15:0] word;
    reg valid;
    reg [31:0] decoded;
    wire [5:0] next_pc=PC==3 ? 6'd0 : PC+6'd1;
    wire [6:0] fetch_addr=valid ? {1'b0,next_pc} : {1'b0,PC};
    wire [4:0] op=word[11:7];
    wire [6:0] addr=word[6:0];
    wire [31:0] flags=PREDECODE ? decoded : (32'b1 << op);
    wire write_now=valid && flags[4];
    wire [15:0] fetch_word=(write_now && addr==fetch_addr) ? reg1 : mem[fetch_addr];
    wire [15:0] operand=(ADC_ADDR>=0 && {25'b0,addr}==ADC_ADDR)?adc:mem[addr];
    wire sub=(flags[2] || flags[6]);
    wire [15:0] b=(flags[1] || flags[2])?16'd1:operand;
    wire [16:0] sum={reg1,1'b1}+{(b^{16{sub}}),sub};
    reg [15:0] next_acc;
    always @* begin
        next_acc=reg1;
        if(PREDECODE) begin
            next_acc = ({16{flags[1]}} & (reg1+16'd1)) |
                       ({16{flags[2]}} & (reg1-16'd1)) |
                       ({16{flags[3]}} & operand) |
                       ({16{flags[5]}} & (reg1+operand)) |
                       ({16{flags[6]}} & (reg1-operand)) |
                       ({16{flags[7]}} & (reg1<<1)) |
                       ({16{flags[8]}} & (reg1>>1)) |
                       ({16{flags[9]}} & (~reg1)) |
                       ({16{flags[10]}} & (reg1&operand)) |
                       ({16{flags[11]}} & (reg1|operand)) |
                       ({16{flags[12]}} & (reg1^operand)) |
                       ({16{!(| (flags & 32'h00001fee))}} & reg1);
        end else case(op)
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
        if(!rst && !halt_flag && write_now) mem[addr]<=reg1;
    always @(posedge clk) begin
        if(rst) begin
            valid<=0; word<=0; decoded<=0;
            PC<=0; IR<=0; OPC<=0; OPR<=0;
            reg1<=0; vga<=0; halt_flag<=0; retired<=0;
        end else begin
            retired<=0;
            if(!halt_flag) begin
                if(!valid || !flags[31]) begin
                    word<=fetch_word;
                    decoded<=32'b1 << fetch_word[11:7];
                end
                valid<=1;
                if(valid) begin
                IR<=word; OPC<=op; OPR<=addr;
                reg1<=next_acc; retired<=1;
                if(flags[31]) begin halt_flag<=1; vga<=next_acc; end
                else if(PC==3) begin PC<=0; vga<=next_acc; end
                else PC<=next_pc;
                end
            end
        end
    end
endmodule
