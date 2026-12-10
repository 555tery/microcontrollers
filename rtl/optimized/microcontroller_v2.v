// V2: V1 schedule, with external ADC selection after synchronous RAM read.
// Architectural state is equivalent at retirement, not cycle-by-cycle.
module microcontroller_v2 #(
    parameter MEM_INIT_FILE = "",
    parameter integer ADC_ADDR = -1
)(
    input wire clk, rst,
    input wire [15:0] adc,
    output reg [15:0] vga,
    output reg [15:0] reg1,
    output reg halt_flag,
    output reg [1:0] phase,
    output reg [15:0] IR,
    output reg [4:0] OPC,
    output reg [6:0] OPR
);
    reg [5:0] PC;
    reg [15:0] mem [0:127];
    reg [15:0] ram_q, adc_q;
    reg use_adc_q;
    wire [15:0] read_latch = use_adc_q ? adc_q : ram_q;
    wire [4:0] fetched_op = read_latch[11:7];
    wire [6:0] fetched_addr = read_latch[6:0];
    wire needs_read = fetched_op == 5'h03 || fetched_op == 5'h05 ||
                      fetched_op == 5'h06 || fetched_op == 5'h0a ||
                      fetched_op == 5'h0b || fetched_op == 5'h0c;
    wire [6:0] mem_addr = phase == 0 ? {1'b0,PC} : fetched_addr;
    wire adc_selected = ADC_ADDR >= 0 && {25'b0,mem_addr} == ADC_ADDR;
    wire [4:0] active_op = phase == 2 ? OPC : fetched_op;
    reg [15:0] next_acc;
    always @* begin
        next_acc = reg1;
        case (active_op)
            5'h01: next_acc = reg1 + 16'd1;
            5'h02: next_acc = reg1 - 16'd1;
            5'h03: next_acc = read_latch;
            5'h05: next_acc = reg1 + read_latch;
            5'h06: next_acc = reg1 - read_latch;
            5'h07: next_acc = reg1 << 1;
            5'h08: next_acc = reg1 >> 1;
            5'h09: next_acc = ~reg1;
            5'h0a: next_acc = reg1 & read_latch;
            5'h0b: next_acc = reg1 | read_latch;
            5'h0c: next_acc = reg1 ^ read_latch;
            default: ;
        endcase
    end
    initial begin
        if (MEM_INIT_FILE != "") $readmemh(MEM_INIT_FILE, mem);
    end

    // A single shared memory access per cycle. Fetch and data read share a latch.
    always @(posedge clk) begin
        if (!rst && !halt_flag) begin
            if (phase == 1 && fetched_op == 5'h04)
                mem[mem_addr] <= reg1;
            else if (phase == 0 || (phase == 1 && needs_read)) begin
                ram_q <= mem[mem_addr];
                adc_q <= adc;
                use_adc_q <= phase == 1 && adc_selected;
            end
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            PC <= 0; phase <= 0; IR <= 0; OPC <= 0; OPR <= 0;
            reg1 <= 0; vga <= 0; halt_flag <= 0;
        end else if (!halt_flag) begin
            if (phase == 0) phase <= 1;
            else begin
                if (phase == 1) begin
                    IR <= read_latch;
                    OPC <= fetched_op;
                    OPR <= fetched_addr;
                end
                if (phase == 1 && needs_read) phase <= 2;
                else begin
                    phase <= 0;
                    reg1 <= next_acc;
                    if (active_op == 5'h1f) begin
                        halt_flag <= 1;
                        vga <= next_acc;
                    end else if (PC == 6'd3) begin
                        PC <= 0;
                        vga <= next_acc;
                    end else PC <= PC + 6'd1;
                end
            end
        end
    end
endmodule
