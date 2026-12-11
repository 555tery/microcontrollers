// Four-stage fetch / memory read / bank select / execute.
// All banks are views of the same writable architectural array.
module microcontroller_v95 #(
    parameter MEM_INIT_FILE="", parameter integer ADC_ADDR=-1,
    parameter integer MODE=1, parameter integer SHADOW=0,
    parameter integer ADDER=0, parameter integer TRUTH=1,
    parameter integer SKIP_SAME=0, parameter integer MASK_MODE=1, parameter integer EARLY_VGA=0,
    parameter integer OUTPUT_MUX=1, parameter integer ADC_PARALLEL=0,
    parameter integer CARRY_FORM=1,
    parameter integer BANK_BITS=1,
    parameter integer EARLY_MATCH=1, parameter integer FLAT_FORWARD=0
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
    wire [15:0] rdata0;
    reg [15:0] rfwd,edata,prep;
    reg esub,eunary;
    reg [3:0] truth;
    reg [15:0] lzero,lother;
    reg evga;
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
    // When both stages are valid, their addresses came from the
    // preceding R and F words on the same edge.
    reg adjacent_equal;
    always @(posedge clk) adjacent_equal<=raddr==faddr;
    wire new_forward=wr && (EARLY_MATCH?adjacent_equal:(addr==raddr));
    wire old_forward=!new_forward && rfwd_valid;
    wire use_ram=!new_forward && !rfwd_valid;
    wire [15:0] incoming;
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
    generate
        if(ADDER==0) begin: native
            if(CARRY_FORM==1) begin: natural_cin
                // Express the conventional 16-bit addition with carry-in.
                assign sum=reg1+bx+esub;
            end else if(CARRY_FORM==2) begin: explicit_low_bit
                // Compute the first bit and its carry directly with LUT logic;
                // use the native carry chain only for the remaining 15 bits.
                wire c1=(reg1[0]&bx[0])|(esub&(reg1[0]|bx[0]));
                wire [15:0] upper={reg1[15:1],1'b1}+{bx[15:1],c1};
                assign sum={upper[15:1],reg1[0]^bx[0]^esub};
            end else begin: extended_cin
                assign sum=mixed_sum[16:1];
            end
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
    // For each bit, express a Boolean operation as f(x,b)=L0(b) if x=0,
    // L1(b) if x=1. Prepare L0/L1 (or L0 and L0 XOR L1) before execute.
    wire rhold=!(rop==1 || rop==2 || rop==3 || (rop>=5 && rop<=12));
    wire [3:0] rt;
    assign rt[0]=rop==9;
    assign rt[1]=rop==3 || rop==9 || rop==11 || rop==12;
    assign rt[2]=rop==11 || rop==12 || rhold;
    assign rt[3]=rop==3 || rop==10 || rop==11 || rhold;
    wire [15:0] ram_zero=({16{rt[0]}}&~incoming)|({16{rt[1]}}&incoming);
    wire [15:0] ram_one=({16{rt[2]}}&~incoming)|({16{rt[3]}}&incoming);
    wire [15:0] ram_delta=({16{rt[0]^rt[2]}}&~incoming)|({16{rt[1]^rt[3]}}&incoming);
    wire [15:0] adc_zero=({16{truth[0]}}&~adc)|({16{truth[1]}}&adc);
    wire [15:0] adc_one=({16{truth[2]}}&~adc)|({16{truth[3]}}&adc);
    wire [15:0] adc_delta=({16{truth[0]^truth[2]}}&~adc)|({16{truth[1]^truth[3]}}&adc);
    wire [15:0] z=eadc?adc_zero:lzero;
    wire [15:0] o=eadc?(MASK_MODE==2?adc_delta:adc_one):lother;
    wire [15:0] logic_word=(MASK_MODE==2)?(z^(reg1&o)):((~reg1&z)|(reg1&o));
    wire [15:0] ordinary_logic=({16{flags[3]}}&operand) |
                         ({16{flags[9]}}&(~reg1)) |
                         ({16{flags[10]}}&(reg1&operand)) |
                         ({16{flags[11]}}&(reg1|operand)) |
                         ({16{flags[12]}}&(reg1^operand)) |
                         ({16{hold_enable}}&reg1);
    // The RAM path already has a prepared operand. An optional parallel
    // external path computes both polarities without placing esub before carry.
    wire [16:0] ram_sum={reg1,1'b1}+{prep,esub};
    wire [15:0] ext_add=reg1+adc;
    wire [15:0] ext_sub=reg1-adc;
    wire [15:0] arithmetic_result=ADC_PARALLEL ? (external_b ?
                                  (esub?ext_sub:ext_add):ram_sum[16:1]) : sum;
    wire [15:0] logical_result=TRUTH?logic_word:ordinary_logic;
    wire [15:0] non_arith_or=({16{flags[7]}}&(reg1<<1)) |
                             ({16{flags[8]}}&(reg1>>1)) | logical_result;
    wire [15:0] non_arith_mux=(flags[7] || flags[8]) ?
                             (flags[7]?(reg1<<1):(reg1>>1)) : logical_result;
    wire [15:0] next_acc=arith_enable ? arithmetic_result :
                                  (OUTPUT_MUX==2?non_arith_mux:non_arith_or);
    initial if(MEM_INIT_FILE!="") $readmemh(MEM_INIT_FILE,mem);
    always @(posedge clk)
        if(!rst && !halt_flag && wr) mem[addr]<=reg1;
    // Memory read registers do not have reset or clock enable.
    // Their values matter only when the associated valid bit is set.
    // Each bank reads a short local address; bank selection is deferred to R.
    localparam integer BANKS=1<<BANK_BITS;
    localparam integer LOW_BITS=7-BANK_BITS;
    reg [15:0] bank_q[0:BANKS-1];
    reg [BANKS-1:0] bank_sel;
    genvar bank;
    generate for(bank=0;bank<BANKS;bank=bank+1) begin: read_bank
        localparam [BANK_BITS-1:0] ID=bank;
        always @(posedge clk) bank_q[bank]<=mem[{ID,faddr[LOW_BITS-1:0]}];
    end endgenerate
    always @(posedge clk) bank_sel<= {{(BANKS-1){1'b0}},1'b1} << faddr[6:LOW_BITS];
    reg [15:0] selected_bank;
    integer b;
    always @* begin
        selected_bank=0;
        for(b=0;b<BANKS;b=b+1)
            selected_bank=selected_bank | (bank_q[b]&{16{bank_sel[b]}});
    end
    assign rdata0=selected_bank;
    generate if(FLAT_FORWARD) begin: flat_forward
        wire [15:0] masked_banks[0:BANKS-1];
        genvar f;
        for(f=0;f<BANKS;f=f+1) begin: mask_bank
            assign masked_banks[f]=bank_q[f]&{16{use_ram && bank_sel[f]}};
        end
        reg [15:0] bank_value;
        integer k;
        always @* begin
            bank_value=0;
            for(k=0;k<BANKS;k=k+1) bank_value=bank_value|masked_banks[k];
        end
        assign incoming=({16{new_forward}}&reg1) |
                        ({16{old_forward}}&rfwd) | bank_value;
    end else begin: priority_forward
        assign incoming=new_forward?reg1:(rfwd_valid?rfwd:rdata0);
    end endgenerate
    always @(posedge clk) begin
        if(rst) begin
            PC<=0; fetch_pc<=0; fpc<=0; rpc<=0; fvalid<=0; rvalid<=0; evalid<=0;
            fword<=0; rword<=0; eword<=0; edata<=0; flags<=0;
            rfwd_valid<=0; rfwd<=0; eadc<=0; prep<=0; esub<=0; eunary<=0;
            eexternal<=0; earith<=0; ehold<=0; epos<=0; eneg<=0; truth<=0;
            lzero<=0; lother<=0; evga<=0;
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
                    if(EARLY_VGA?evga:(flags[31] || PC==3)) vga_direct<=next_acc;
                    if(flags[31]) begin halt_flag<=1; end
                    else if(PC==3) begin PC<=0; end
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
                        lzero<=ram_zero; lother<=MASK_MODE==2?ram_delta:ram_one;
                        evga<=rpc==2'd3 || rop==5'd31;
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
