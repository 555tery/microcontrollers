// Four-stage fetch / memory read / bank select / execute.
// All banks are views of the same writable architectural array.
module microcontroller_v29 #(
    parameter MEM_INIT_FILE="", parameter integer ADC_ADDR=-1,
    parameter integer MODE=0, parameter integer SHADOW=0
)(
    input wire clk,rst, input wire [15:0] adc,
    output wire [15:0] vga, output reg [15:0] reg1, output reg halt_flag,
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
    reg eexternal,earith,ehold,epos,eneg;
    reg [15:0] vga_direct,vga_saved;
    reg vga_live;
    assign vga=SHADOW ? (vga_live ? reg1 : vga_saved) : vga_direct;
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
    wire radc=ADC_ADDR>=0 && {25'b0,raddr}==ADC_ADDR;
    wire rexternal=radc && !runary;
    wire external_b=(MODE==0)?(eadc && !eunary):eexternal;
    wire [15:0] adc_bx=adc^{16{esub}};
    wire [15:0] bx=(MODE==2) ? (prep | ({16{epos}}&adc) | ({16{eneg}}&~adc)) : (external_b?adc_bx:prep);
    wire [16:0] mixed_sum={reg1,1'b1}+{bx,esub};
    wire arith_enable=(MODE==0)?(flags[1]|flags[2]|flags[5]|flags[6]):earith;
    wire hold_enable=(MODE==0)?!(|(flags&32'h00001fee)):ehold;
    wire [15:0] arith={16{arith_enable}} & mixed_sum[16:1];
    wire [15:0] next_acc=arith |
                         ({16{flags[3]}}&operand) |
                         ({16{flags[7]}}&(reg1<<1)) |
                         ({16{flags[8]}}&(reg1>>1)) |
                         ({16{flags[9]}}&(~reg1)) |
                         ({16{flags[10]}}&(reg1&operand)) |
                         ({16{flags[11]}}&(reg1|operand)) |
                         ({16{flags[12]}}&(reg1^operand)) |
                         ({16{hold_enable}}&reg1);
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
            eexternal<=0; earith<=0; ehold<=0; epos<=0; eneg<=0;
            vga_saved<=0; vga_live<=0;
            IR<=0; OPC<=0; OPR<=0; reg1<=0; vga_direct<=0; halt_flag<=0; retired<=0;
        end else begin
            retired<=0;
            if(vga_live) vga_saved<=reg1;
            if(!halt_flag) begin
                if(evalid) begin
                    IR<=eword; OPC<=eword[11:7]; OPR<=addr;
                    reg1<=next_acc; retired<=1;
                    vga_live<=flags[31] || PC==3;
                    if(flags[31]) begin halt_flag<=1; vga_direct<=next_acc; end
                    else if(PC==3) begin PC<=0; vga_direct<=next_acc; end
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
                        prep<=(MODE==2 && rexternal) ? 16'd0 : (raw_b^{16{rsub}});
                        eadc<=radc; eexternal<=rexternal;
                        earith<=rop==1 || rop==2 || rop==5 || rop==6;
                        ehold<=!(rop==1 || rop==2 || rop==3 || (rop>=5 && rop<=12));
                        epos<=rexternal && !rsub; eneg<=rexternal && rsub;
                    end
                end
            end
        end
    end
endmodule
