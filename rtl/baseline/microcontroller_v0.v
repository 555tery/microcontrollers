// Independently reconstructed eight-cycle baseline; see docs/baseline.md.
module microcontroller_v0 #(
    parameter MEM_INIT_FILE = "",
    parameter integer ADC_ADDR = -1
)(
    input wire clk, rst,
    input wire [15:0] adc,
    output reg [15:0] vga,
    output reg [2:0] clock_cycle,
    output reg [11:0] MAR,
    output reg [15:0] IR,
    output reg [4:0] OPC,
    output reg [6:0] OPR,
    output reg IRE, DWE, DRE,
    output reg [15:0] reg1,
    output reg halt_flag
);
    reg [5:0] PC;
    reg [15:0] mem [0:127];
    reg [15:0] instr_latch, operand_latch;

    initial begin
        if (MEM_INIT_FILE != "") $readmemh(MEM_INIT_FILE, mem);
    end

    // Shared single-port synchronous memory: capture on enabled edges.
    always @(posedge clk) begin
        if (!rst && !halt_flag) begin
            if (DWE) mem[MAR[6:0]] <= reg1;
            else if (IRE) instr_latch <= mem[MAR[6:0]];
            else if (DRE)
                operand_latch <= (ADC_ADDR >= 0 && {25'b0,MAR[6:0]} == ADC_ADDR)
                                 ? adc : mem[MAR[6:0]];
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            PC <= 0; clock_cycle <= 0; MAR <= 0; IR <= 0;
            OPC <= 0; OPR <= 0; IRE <= 0; DWE <= 0; DRE <= 0;
            reg1 <= 0; vga <= 0; halt_flag <= 0;
        end else if (!halt_flag) begin
            clock_cycle <= clock_cycle + 3'd1;
            case (clock_cycle)
                3'd0: begin MAR <= {6'b0,PC}; IRE <= 1; DWE <= 0; DRE <= 0; end
                3'd1: IRE <= 0;
                3'd2: begin
                    IR <= instr_latch;
                    // Decode the newly fetched word, not the previous IR.
                    OPC <= instr_latch[11:7];
                    OPR <= instr_latch[6:0];
                end
                3'd3: begin MAR <= {5'b0,OPR}; DRE <= 1; end
                3'd4: DRE <= 0;
                3'd5: begin
                    case (OPC)
                        5'h01: reg1 <= reg1 + 16'd1;
                        5'h02: reg1 <= reg1 - 16'd1;
                        5'h03: reg1 <= operand_latch;
                        5'h04: DWE <= 1;
                        5'h05: reg1 <= reg1 + operand_latch;
                        5'h06: reg1 <= reg1 - operand_latch;
                        5'h07: reg1 <= reg1 << 1;
                        5'h08: reg1 <= reg1 >> 1;
                        5'h09: reg1 <= ~reg1;
                        5'h0a: reg1 <= reg1 & operand_latch;
                        5'h0b: reg1 <= reg1 | operand_latch;
                        5'h0c: reg1 <= reg1 ^ operand_latch;
                        default: ; // NOP, HALT and unspecified codes.
                    endcase
                end
                3'd6: DWE <= 0;
                3'd7: begin
                    if (OPC == 5'h1f) begin halt_flag <= 1; vga <= reg1; end
                    else if (PC == 6'd3) begin PC <= 0; vga <= reg1; end
                    else PC <= PC + 6'd1;
                end
            endcase
        end
    end
endmodule
