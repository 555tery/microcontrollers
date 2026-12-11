// Four-stage fetch / memory read / bank select / execute.
// All banks are views of the same writable architectural array.
module microcontroller_v44 #(
    parameter MEM_INIT_FILE="", parameter integer ADC_ADDR=-1,
    parameter integer MODE=1, parameter integer SHADOW=0,
    parameter integer ADDER=0, parameter integer TRUTH=1,
    parameter integer SKIP_SAME=0, parameter integer EARLY_PREP=0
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
    reg [3:0] rtruth;
    reg [31:0] rflags;
    reg rsub_q,runary_q,radc_q,rexternal_q,rarith_q,rhold_q,rpos_q,rneg_q;
    reg [15:0] rprepared,rfwd_prepared;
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
    wire [4:0] fop=fword[11:7];
    wire fsub=fop==2 || fop==6;
    wire funary=fop==1 || fop==2;
    wire fadc=ADC_ADDR>=0 && {25'b0,faddr}==ADC_ADDR;
    wire fexternal=fadc && !funary;
    wire fhold=!(fop==1 || fop==2 || fop==3 || (fop>=5 && fop<=12));
    wire rsub=rsub_q;
    wire runary=runary_q;
    wire [15:0] raw_b=runary?16'd1:incoming;
    wire [15:0] operand=eadc ? adc : edata;
    wire radc=radc_q;
    wire rexternal=rexternal_q;
    wire [15:0] prepared_late=raw_b^{16{rsub}};
    wire [15:0] prepared_early=(wr && addr==raddr) ? ((runary?16'd1:reg1)^{16{rsub}}) : (rfwd_valid?rfwd_prepared:rprepared);
    wire external_b=(MODE==0)?(eadc && !eunary):eexternal;
    wire [15:0] adc_bx=adc^{16{esub}};
    wire [15:0] bx=(MODE==2) ? (prep | ({16{epos}}&adc) | ({16{eneg}}&~adc)) : (external_b?adc_bx:prep);
    wire [16:0] mixed_sum={reg1,1'b1}+{bx,esub};
    wire arith_enable=(MODE==0)?(flags[1]|flags[2]|flags[5]|flags[6]):earith;
    wire hold_enable=(MODE==0)?!(|(flags&32'h00001fee)):ehold;
    wire [15:0] sum;
    genvar g,l;
    generate
        if(ADDER==0) begin: native
            assign sum=mixed_sum[16:1];
        end else if(ADDER==1) begin: select8
            wire [9:0] lower={1'b0,reg1[7:0],1'b1}+{1'b0,bx[7:0],esub};
            wire [7:0] hi0=reg1[15:8]+bx[15:8];
            wire [7:0] hi1=reg1[15:8]+bx[15:8]+8'd1;
            assign sum={lower[9]?hi1:hi0,lower[8:1]};
        end else begin: grouped4
            wire [3:0] p,gen_c;
            wire [3:0] c;
            assign c[0]=esub;
            assign c[1]=gen_c[0]|(p[0]&c[0]);
            assign c[2]=gen_c[1]|(p[1]&gen_c[0])|(p[1]&p[0]&c[0]);
            assign c[3]=gen_c[2]|(p[2]&gen_c[1])|(p[2]&p[1]&gen_c[0])|(p[2]&p[1]&p[0]&c[0]);
            for(g=0;g<4;g=g+1) begin: group
                wire [3:0] x=reg1[g*4+:4], y=bx[g*4+:4];
                wire [4:0] raw={1'b0,x}+{1'b0,y};
                assign gen_c[g]=raw[4];
                assign p[g]=&(x|y);
                if(ADDER==2) begin: local_carry
                    wire [4:0] local_sum={x,1'b1}+{y,c[g]};
                    assign sum[g*4+:4]=local_sum[4:1];
                end else begin: local_select
                    wire [3:0] plus_one=x+y+4'd1;
                    assign sum[g*4+:4]=c[g]?plus_one:raw[3:0];
                end
            end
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
        if(EARLY_PREP) rprepared<=(funary?16'd1:mem[faddr])^{16{fsub}};
    end
    always @(posedge clk) begin
        if(rst) begin
            PC<=0; fetch_pc<=0; fpc<=0; rpc<=0; fvalid<=0; rvalid<=0; evalid<=0;
            fword<=0; rword<=0; eword<=0; edata<=0; flags<=0;
            rfwd_valid<=0; rfwd<=0; eadc<=0; prep<=0; esub<=0; eunary<=0;
            eexternal<=0; earith<=0; ehold<=0; epos<=0; eneg<=0; truth<=0;
            rtruth<=0; rflags<=0; rsub_q<=0; runary_q<=0; radc_q<=0; rexternal_q<=0;
            rarith_q<=0; rhold_q<=0; rpos_q<=0; rneg_q<=0; rfwd_prepared<=0;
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
                        if(EARLY_PREP) rfwd_prepared<=(funary?16'd1:reg1)^{16{fsub}};
                        rflags<=32'b1<<fop;
                        rsub_q<=fsub; runary_q<=funary; radc_q<=fadc; rexternal_q<=fexternal;
                        rarith_q<=fop==1 || fop==2 || fop==5 || fop==6;
                        rhold_q<=fhold; rpos_q<=fexternal && !fsub; rneg_q<=fexternal && fsub;
                        rtruth[0]<=fop==9;
                        rtruth[1]<=fop==3 || fop==9 || fop==11 || fop==12;
                        rtruth[2]<=fop==11 || fop==12 || fhold;
                        rtruth[3]<=fop==3 || fop==10 || fop==11 || fhold;
                    end
                    if(rvalid) begin
                        eword<=rword;
                        flags<=rflags;
                        // Newer store overrides older forwarding.
                        edata<=incoming;
                        esub<=rsub; eunary<=runary;
                        prep<=(MODE==2 && rexternal) ? 16'd0 : (EARLY_PREP ? prepared_early : prepared_late);
                        eadc<=radc; eexternal<=rexternal;
                        earith<=rarith_q;
                        ehold<=rhold_q;
                        epos<=rpos_q; eneg<=rneg_q;
                        truth<=rtruth;
                    end
                end
            end
        end
    end
endmodule
