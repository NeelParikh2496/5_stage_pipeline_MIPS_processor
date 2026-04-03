`timescale 1ns / 1ps


module WB_stage(
    input MemtoReg,
    input RegWrite,
    input [31:0] MEM_WB_mem_data,
    input [31:0] MEM_WB_ALU_result,
    input [4:0]  MEM_WB_rd,

    output [31:0] WriteData,
    output [4:0]  WriteReg,
    output        RegWrite_out
);

    // Select data to write back to register file
    assign WriteData = (MemtoReg) ? MEM_WB_mem_data : MEM_WB_ALU_result;

    // Destination register
    assign WriteReg = MEM_WB_rd;

    // Control signal for register write
    assign RegWrite_out = RegWrite;

endmodule