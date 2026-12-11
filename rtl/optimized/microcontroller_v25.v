// Four-stage fetch / memory read / bank select / execute.
// All banks are views of the same writable architectural array.
module microcontroller_v25 #(
    parameter MEM_INIT_FILE="", parameter integer ADC_ADDR=-1,
    parameter integer MODE=0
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
    reg [15:0] rdata0,rfwd,edata,prep;
    reg esub,eunary;
    reg rfwd_valid,eadc;
    reg [31:0] flags;
    wire [6:0] faddr=fword[6:0],raddr=rword[6:0],addr=eword[6:0];
    wire wr=evalid && flags[4];
    wire flush=wr && addr<4;
    wire [15:0] incoming=(wr && addr==raddr)?reg1:(rfwd_valid?rfwd:rdata0);
    wire [4:0] rop=rword[11:7];
    wire rsub=rop==2 || rop==6;
    wire runary=rop==1 || rop==2;
    wire [15:0] raw_b=runary?16'd1:incoming;
    wire [15:0] operand=eadc ? adc : edata;
    wire external_b=eadc && !eunary;
    wire [15:0] adc_bx=adc^{16{esub}};
    wire [15:0] bx=external_b?adc_bx:prep;
    wire [16:0] mixed_sum={reg1,1'b1}+{bx,esub};
    wire [16:0] data_sum={reg1,1'b1}+{prep,esub};
    wire [16:0] adc_sum={reg1,1'b1}+{adc_bx,esub};
    wire [15:0] arith_result;
    generate
        if(MODE==0) begin: mixed
            assign arith_result=mixed_sum[16:1];
        end else if(MODE==1) begin: parallel_adc
            assign arith_result=external_b?adc_sum[16:1]:data_sum[16:1];
        end else if(MODE==2) begin: negated
            wire [15:0] dsum=reg1+prep;
            wire [15:0] asum=esub?reg1-adc:reg1+adc;
            assign arith_result=external_b?asum:dsum;
        end else begin: select_operation
            wire [15:0] ds=({16{flags[1]}}&(reg1+16'd1)) |
                           ({16{flags[2]}}&(reg1-16'd1)) |
                           ({16{flags[5]}}&(reg1+edata)) |
                           ({16{flags[6]}}&(reg1-edata));
            wire [15:0] as=({16{flags[5]}}&(reg1+adc)) |
                           ({16{flags[6]}}&(reg1-adc));
            assign arith_result=external_b?as:ds;
        end
    endgenerate
    wire [15:0] arith={16{flags[1]|flags[2]|flags[5]|flags[6]}} & arith_result;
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
        rdata0<=mem[faddr];
    end
    always @(posedge clk) begin
        if(rst) begin
            PC<=0; fetch_pc<=0; fvalid<=0; rvalid<=0; evalid<=0;
            fword<=0; rword<=0; eword<=0; edata<=0; flags<=0;
            rfwd_valid<=0; rfwd<=0; eadc<=0; prep<=0; esub<=0; eunary<=0;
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
                        edata<=incoming;
                        esub<=rsub; eunary<=runary;
                        prep<=MODE==2 ? (rsub ? -raw_b : raw_b) : (raw_b^{16{rsub}});
                        eadc<=ADC_ADDR>=0 && {25'b0,raddr}==ADC_ADDR;
                    end
                end
            end
        end
    end
endmodule
