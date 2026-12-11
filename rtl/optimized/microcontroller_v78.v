// Four-stage fetch / memory read / bank select / execute.
// All banks are views of the same writable architectural array.
module microcontroller_v78 #(
    parameter MEM_INIT_FILE="", parameter integer ADC_ADDR=-1,
    parameter integer MODE=1, parameter integer SHADOW=0,
    parameter integer ADDER=0, parameter integer TRUTH=1,
    parameter integer SKIP_SAME=0,
    parameter integer SPLIT=8, parameter integer CARRY_STYLE=0
)(
    input wire clk,rst, input wire [15:0] adc,
    output wire [15:0] vga, output reg [15:0] reg1, output reg halt_flag,
    output reg [15:0] IR, output reg [4:0] OPC,
    output reg [6:0] OPR, output reg retired
);
    reg [5:0] PC;
    reg [15:0] mem[0:127];
    reg [1:0] fetch_pc,fpc,rpc;
    reg fvalid,rvalid,evalid;
    reg [15:0] fword,rword,eword;
    reg [15:0] rdata0,rfwd,edata,prep;
    reg esub,eunary;
    reg [3:0] truth;
    reg eexternal,earith,ehold,epos,eneg;
    reg [15:0] vga_direct,vga_saved;
    reg vga_live;
    assign vga=SHADOW ? (vga_live ? reg1 : vga_saved) : vga_direct;
    reg rfwd_valid,eadc;
    reg [31:0] flags;
    wire [6:0] faddr=fword[6:0],raddr=rword[6:0],addr=eword[6:0];
    wire wr=evalid && flags[4];
    wire hit_r=wr && rvalid && addr=={5'b0,rpc} && (!SKIP_SAME || reg1!=rword);
    wire hit_f=wr && fvalid && addr=={5'b0,fpc} && (!SKIP_SAME || reg1!=fword);
    wire hit_fetch=wr && addr=={5'b0,fetch_pc};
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
    wire [15:0] sum;
    genvar g,l;
    // Split A+B+c into low and high parts; both high candidates can
    // be computed independently of the low carry.
    localparam integer HI=16-SPLIT;
    wire [SPLIT+1:0] low_ext={1'b0,reg1[SPLIT-1:0],1'b1}+
                              {1'b0,bx[SPLIT-1:0],esub};
    wire low_carry=low_ext[SPLIT+1];
    wire [HI-1:0] high_a=reg1[15:SPLIT],high_b=bx[15:SPLIT];
    wire [HI:0] high_with_carry={high_a,1'b1}+{high_b,low_carry};
    wire [HI-1:0] high0=high_a+high_b;
    wire [HI:0] high1_ext={high_a,1'b1}+{high_b,1'b1};
    wire [HI-1:0] high1=high1_ext[HI:1];
    generate
        if(CARRY_STYLE==0) begin: parallel_select
            assign sum={low_carry?high1:high0,low_ext[SPLIT:1]};
        end else begin: independent_carry
            // A+B+c >= 2^S iff A > ~B or (A == ~B and c).
            // Lower sum and carry comparison are independent.
            wire [SPLIT-1:0] x=reg1[SPLIT-1:0], y=bx[SPLIT-1:0];
            wire cmp_c=(x>~y)|((x==~y)&esub);
            wire [HI:0] high_cmp={high_a,1'b1}+{high_b,cmp_c};
            assign sum={high_cmp[HI:1],low_ext[SPLIT:1]};
        end
    endgenerate
    wire [15:0] arith={16{arith_enable}} & sum;
    wire [15:0] logic_word;
    generate
        for(l=0;l<16;l=l+1) begin: truth_lut
            assign logic_word[l]=reg1[l] ? (operand[l]?truth[3]:truth[2]) :
                                            (operand[l]?truth[1]:truth[0]);
        end
    endgenerate
    wire [15:0] ordinary_logic=({16{flags[3]}}&operand) |
                         ({16{flags[9]}}&(~reg1)) |
                         ({16{flags[10]}}&(reg1&operand)) |
                         ({16{flags[11]}}&(reg1|operand)) |
                         ({16{flags[12]}}&(reg1^operand)) |
                         ({16{hold_enable}}&reg1);
    wire [15:0] next_acc=arith |
                         ({16{flags[7]}}&(reg1<<1)) |
                         ({16{flags[8]}}&(reg1>>1)) |
                         (TRUTH?logic_word:ordinary_logic);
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
            PC<=0; fetch_pc<=0; fpc<=0; rpc<=0; fvalid<=0; rvalid<=0; evalid<=0;
            fword<=0; rword<=0; eword<=0; edata<=0; flags<=0;
            rfwd_valid<=0; rfwd<=0; eadc<=0; prep<=0; esub<=0; eunary<=0;
            eexternal<=0; earith<=0; ehold<=0; epos<=0; eneg<=0; truth<=0;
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
                end else if(hit_r) begin
                    // Oldest younger instruction was overwritten: replay from fetch.
                    fword<=reg1; fpc<=rpc; fetch_pc<=rpc+2'd1;
                    fvalid<=1; rvalid<=0; evalid<=0;
                end else begin
                    if(hit_f) begin
                        // Preserve the older instruction, replay only the overwritten one.
                        fword<=reg1; fpc<=fpc; fetch_pc<=fpc+2'd1;
                    end else begin
                        fword<=hit_fetch ? reg1 : mem[{5'b0,fetch_pc}];
                        fpc<=fetch_pc; fetch_pc<=fetch_pc+2'd1;
                    end
                    fvalid<=1; rvalid<=fvalid && !hit_f; evalid<=rvalid;
                    if(fvalid && !hit_f) begin
                        rword<=fword; rpc<=fpc;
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
                        truth[0]<=rop==9;
                        truth[1]<=rop==3 || rop==9 || rop==11 || rop==12;
                        truth[2]<=rop==11 || rop==12 || !(rop==1 || rop==2 || rop==3 || (rop>=5 && rop<=12));
                        truth[3]<=rop==3 || rop==10 || rop==11 || !(rop==1 || rop==2 || rop==3 || (rop>=5 && rop<=12));
                    end
                end
            end
        end
    end
endmodule
