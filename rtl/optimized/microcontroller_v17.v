// Four-stage fetch / memory read / bank select / execute.
// All banks are views of the same writable architectural array.
module microcontroller_v17 #(
    parameter MEM_INIT_FILE="", parameter integer ADC_ADDR=-1,
    parameter integer BANKED=0, parameter integer PARALLEL_ALU=0
)(
    input wire clk,rst, input wire [15:0] adc,
    output reg [15:0] vga,reg1, output reg halt_flag,
    output reg [15:0] IR, output reg [4:0] OPC,
    output reg [6:0] OPR, output reg retired
);
    reg [5:0] PC;
    reg [15:0] mem[0:127];
    reg [1:0] fetch_pc;
    reg fvalid,rvalid,evalid;
    reg [15:0] fword,rword,eword;
    reg [15:0] rdata0,rdata1,rdata2,rdata3,rfwd,edata;
    reg rfwd_valid,eadc;
    reg [31:0] flags;
    wire [6:0] faddr=fword[6:0],raddr=rword[6:0],addr=eword[6:0];
    wire wr=evalid && flags[4];
    wire flush=wr && addr<4;
    reg [15:0] selected;
    always @* begin
        selected=rdata0;
        if(BANKED) case(raddr[6:5])
            2'd0:selected=rdata0;
            2'd1:selected=rdata1;
            2'd2:selected=rdata2;
            2'd3:selected=rdata3;
        endcase
    end
    wire [15:0] operand=eadc ? adc : edata;
    wire sub=flags[2]|flags[6];
    wire [15:0] b=(flags[1]|flags[2])?16'd1:operand;
    wire [16:0] shared_sum={reg1,1'b1}+{(b^{16{sub}}),sub};
    wire [15:0] arith;
    generate
        if(PARALLEL_ALU) begin: par
            assign arith=({16{flags[1]}}&(reg1+16'd1)) |
                         ({16{flags[2]}}&(reg1-16'd1)) |
                         ({16{flags[5]}}&(reg1+operand)) |
                         ({16{flags[6]}}&(reg1-operand));
        end else begin: shared
            assign arith={16{flags[1]|flags[2]|flags[5]|flags[6]}} & shared_sum[16:1];
        end
    endgenerate
    wire [15:0] next_acc=arith |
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
    // Memory read registers do not have reset or clock enable.
    // Their values matter only when the associated valid bit is set.
    always @(posedge clk) begin
        if(BANKED) begin
            rdata0<=mem[{2'd0,faddr[4:0]}];
            rdata1<=mem[{2'd1,faddr[4:0]}];
            rdata2<=mem[{2'd2,faddr[4:0]}];
            rdata3<=mem[{2'd3,faddr[4:0]}];
        end else rdata0<=mem[faddr];
    end
    always @(posedge clk) begin
        if(rst) begin
            PC<=0; fetch_pc<=0; fvalid<=0; rvalid<=0; evalid<=0;
            fword<=0; rword<=0; eword<=0; edata<=0; flags<=0;
            rfwd_valid<=0; rfwd<=0; eadc<=0;
            IR<=0; OPC<=0; OPR<=0; reg1<=0; vga<=0; halt_flag<=0; retired<=0;
        end else begin
            retired<=0;
            if(!halt_flag) begin
                if(evalid) begin
                    IR<=eword; OPC<=eword[11:7]; OPR<=addr;
                    reg1<=next_acc; retired<=1;
                    if(flags[31]) begin halt_flag<=1; vga<=next_acc; end
                    else if(PC==3) begin PC<=0; vga<=next_acc; end
                    else PC<=PC+6'd1;
                end
                if(evalid && flags[31]) begin
                    fvalid<=0; rvalid<=0; evalid<=0;
                end else if(flush) begin
                    fetch_pc<=PC[1:0]+2'd1;
                    fvalid<=0; rvalid<=0; evalid<=0;
                end else begin
                    fword<=mem[{5'b0,fetch_pc}];
                    fetch_pc<=fetch_pc+2'd1;
                    fvalid<=1; rvalid<=fvalid; evalid<=rvalid;
                    if(fvalid) begin
                        rword<=fword;
                        rfwd_valid<=wr && addr==faddr;
                        rfwd<=reg1;
                    end
                    if(rvalid) begin
                        eword<=rword;
                        flags<=32'b1<<rword[11:7];
                        // Newer store overrides older forwarding.
                        edata<=(wr && addr==raddr)?reg1:(rfwd_valid?rfwd:selected);
                        eadc<=ADC_ADDR>=0 && {25'b0,raddr}==ADC_ADDR;
                    end
                end
            end
        end
    end
endmodule
