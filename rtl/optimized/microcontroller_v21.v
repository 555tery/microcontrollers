// Four-stage fetch / memory read / bank select / execute.
// All banks are views of the same writable architectural array.
module microcontroller_v21 #(
    parameter MEM_INIT_FILE="", parameter integer ADC_ADDR=-1,
    parameter integer BANK_BITS=3, parameter integer PARALLEL_ALU=0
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
    localparam LOW=7-BANK_BITS, WORDS=1<<LOW, BANKS=1<<BANK_BITS;
    reg [WORDS-1:0] fsel;
    reg [BANKS-1:0] fbank,rbank;
    reg [15:0] bank_q[0:BANKS-1];
    reg [15:0] rfwd,edata;
    wire [15:0] fetch_word=mem[{5'b0,fetch_pc}];
    reg rfwd_valid,eadc;
    reg [31:0] flags;
    wire [6:0] faddr=fword[6:0],raddr=rword[6:0],addr=eword[6:0];
    wire wr=evalid && flags[4];
    wire flush=wr && addr<4;
    // Balanced OR trees: predecode addresses in the fetch stage.
    // All leaves reference the one architectural array, including code words.
    genvar g,l,t,h,u;
    generate
        for(g=0;g<BANKS;g=g+1) begin: bank
            wire [15:0] tree[1:2*WORDS-1];
            for(l=0;l<WORDS;l=l+1) begin: leaf
                assign tree[WORDS+l]=mem[g*WORDS+l]&{16{fsel[l]}};
            end
            for(t=1;t<WORDS;t=t+1) begin: node
                assign tree[t]=tree[2*t]|tree[2*t+1];
            end
            always @(posedge clk) bank_q[g]<=tree[1];
        end
    endgenerate
    wire [15:0] bank_tree[1:2*BANKS-1];
    generate
        for(h=0;h<BANKS;h=h+1) begin: bank_leaf
            assign bank_tree[BANKS+h]=bank_q[h]&{16{rbank[h]}};
        end
        for(u=1;u<BANKS;u=u+1) begin: bank_node
            assign bank_tree[u]=bank_tree[2*u]|bank_tree[2*u+1];
        end
    endgenerate
    wire [15:0] selected=bank_tree[1];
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
    always @(posedge clk) begin
        if(rst) begin
            PC<=0; fetch_pc<=0; fvalid<=0; rvalid<=0; evalid<=0;
            fsel<=0; fbank<=0; rbank<=0;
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
                    fword<=fetch_word;
                    fsel<=({{(WORDS-1){1'b0}},1'b1} << fetch_word[LOW-1:0]);
                    fbank<=({{(BANKS-1){1'b0}},1'b1} << fetch_word[6:LOW]);
                    fetch_pc<=fetch_pc+2'd1;
                    fvalid<=1; rvalid<=fvalid; evalid<=rvalid;
                    if(fvalid) begin
                        rword<=fword;
                        rbank<=fbank;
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
