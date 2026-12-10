// One synchronous shared memory access per clock; prefetch overlaps retirement.
// ADC is assumed stable throughout each logical instruction when comparing to V0.
module microcontroller_v3 #(
    parameter MEM_INIT_FILE = "",
    parameter integer ADC_ADDR = -1,
    parameter integer SPLIT_ADC = 0
)(
    input wire clk,rst,
    input wire [15:0] adc,
    output reg [15:0] vga,reg1,
    output reg halt_flag,
    output reg [1:0] phase,
    output reg [15:0] IR,
    output reg [4:0] OPC,
    output reg [6:0] OPR,
    output reg retired
);
    localparam FETCH=2'd0, EXEC=2'd1, OPERAND=2'd2;
    reg [5:0] PC;
    reg [15:0] mem [0:127];
    reg [15:0] read_q,adc_q;
    reg select_adc_q;
    wire [15:0] read_word = (SPLIT_ADC && select_adc_q) ? adc_q : read_q;
    wire [4:0] op = read_word[11:7];
    wire [6:0] addr = read_word[6:0];
    wire need_read = op==3 || op==5 || op==6 || op==10 || op==11 || op==12;
    wire [5:0] next_pc = PC==3 ? 6'd0 : PC+6'd1;
    wire data_read = phase==EXEC && need_read;
    wire wr = phase==EXEC && op==4;
    wire rd = phase==FETCH || phase==OPERAND || (phase==EXEC && op!=4 && op!=31);
    wire [6:0] mem_addr = phase==FETCH ? {1'b0,PC} :
                      (data_read || wr) ? addr : {1'b0,next_pc};
    wire sample_adc = data_read && ADC_ADDR>=0 && {25'b0,mem_addr}==ADC_ADDR;
    wire [4:0] active_op = phase==OPERAND ? OPC : op;
    reg [15:0] next_acc;
    always @* begin
        next_acc=reg1;
        case(active_op)
            5'h01: next_acc=reg1+16'd1;
            5'h02: next_acc=reg1-16'd1;
            5'h03: next_acc=read_word;
            5'h05: next_acc=reg1+read_word;
            5'h06: next_acc=reg1-read_word;
            5'h07: next_acc=reg1<<1;
            5'h08: next_acc=reg1>>1;
            5'h09: next_acc=~reg1;
            5'h0a: next_acc=reg1&read_word;
            5'h0b: next_acc=reg1|read_word;
            5'h0c: next_acc=reg1^read_word;
            default: ;
        endcase
    end
    initial if(MEM_INIT_FILE!="") $readmemh(MEM_INIT_FILE,mem);
    always @(posedge clk) begin
        if(!rst && !halt_flag) begin
            if(wr) mem[mem_addr]<=reg1;
            else if(rd) begin
                if(SPLIT_ADC) begin
                    read_q<=mem[mem_addr];
                    adc_q<=adc;
                    select_adc_q<=sample_adc;
                end else read_q<=sample_adc ? adc : mem[mem_addr];
            end
        end
    end
    always @(posedge clk) begin
        if(rst) begin
            PC<=0; phase<=FETCH; IR<=0; OPC<=0; OPR<=0;
            reg1<=0; vga<=0; halt_flag<=0; retired<=0;
        end else begin
            retired<=0;
            if(!halt_flag) begin
                if(phase==FETCH) phase<=EXEC;
                else begin
                    if(phase==EXEC) begin
                        IR<=read_word; OPC<=op; OPR<=addr;
                    end
                    if(data_read) phase<=OPERAND;
                    else begin
                        retired<=1; reg1<=next_acc;
                        if(active_op==31) begin
                            halt_flag<=1; vga<=next_acc; phase<=FETCH;
                        end else begin
                            PC<=next_pc;
                            if(PC==3) vga<=next_acc;
                            phase<=wr ? FETCH : EXEC;
                        end
                    end
                end
            end
        end
    end
endmodule
