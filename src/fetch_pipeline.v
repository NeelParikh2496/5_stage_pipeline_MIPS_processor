`timescale 1ns / 1ps

module fetch_pipeline(
    input clk,
    input rst,
    input stall,
    input [31:0] Next_PC,   // next PC from branch/jump logic
    input IF_flush,         // flush signal from decode stage
    output reg [31:0] reg_PC_out,
    output reg [31:0] reg_instruction
);

    // Instruction memory (64 words, 32-bit each)
    reg [31:0] Instruction_mem[0:63];
    reg [31:0] PC;
    wire [31:0] inst_out;

    // Fetch instruction (word-aligned addressing)
    assign inst_out = Instruction_mem[PC[7:2]];

    // Initialize instruction memory (optional, for simulation)
    initial begin
        $readmemh("instructions.hex", Instruction_mem);
    end

    always @(posedge clk) begin
        if (rst) begin
            // reset PC and outputs
            PC <= 32'b0;
            reg_PC_out <= 32'b0;
            reg_instruction <= 32'b0;
        end
        else if (stall) begin
            // hold current values
            PC <= PC;
            reg_PC_out <= reg_PC_out;
            reg_instruction <= reg_instruction;
        end
        else if (IF_flush) begin
            // flush instruction (branch/jump taken)
            reg_instruction <= 32'b0;  // NOP
            reg_PC_out <= PC;           // still send current PC to decode
            PC <= Next_PC;              // jump to target PC
        end
        else begin
            // normal fetch
            reg_PC_out <= PC;
            reg_instruction <= inst_out;
            PC <= Next_PC;              // usually PC+4
        end
    end

endmodule
