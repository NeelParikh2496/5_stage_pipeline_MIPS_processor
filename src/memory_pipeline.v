`timescale 1ns / 1ps

module memory_pipeline(
    input clk,
    input rst,

    // Control signals from EX stage
    input MemRead,
    input MemWrite,
    input MemtoReg,
    input RegWrite,

    // Inputs from EX/MEM register
    input [31:0] EX_MEM_ALU_result,
    input [31:0] EX_MEM_write_data,
    input [4:0]  EX_MEM_rd,

    // Outputs to MEM/WB register
    output [31:0] MEM_WB_mem_data,
    output [31:0] MEM_WB_ALU_result,
    output [4:0]  MEM_WB_rd,
    output MEM_WB_MemtoReg,
    output MEM_WB_RegWrite
);

wire [31:0] mem_data_out;

//////////////////////////////////////////////////
// DATA MEMORY
//////////////////////////////////////////////////

data_memory DM(
    .clk(clk),
    .rst(rst),
    .mem_read(MemRead),
    .mem_write(MemWrite),
    .addr(EX_MEM_ALU_result),
    .data_in(EX_MEM_write_data),
    .data_out(mem_data_out)
);

//////////////////////////////////////////////////
// MEM/WB PIPELINE REGISTER
//////////////////////////////////////////////////

MEM_WB_register MEMWB(
    .clk(clk),
    .rst(rst),

    .mem_data_in(mem_data_out),
    .alu_result_in(EX_MEM_ALU_result),
    .rd_in(EX_MEM_rd),
    .MemtoReg_in(MemtoReg),
    .RegWrite_in(RegWrite),

    .mem_data_out(MEM_WB_mem_data),
    .alu_result_out(MEM_WB_ALU_result),
    .rd_out(MEM_WB_rd),
    .MemtoReg_out(MEM_WB_MemtoReg),
    .RegWrite_out(MEM_WB_RegWrite)
);

endmodule

module MEM_WB_register(
    input clk,
    input rst,

    input [31:0] mem_data_in,
    input [31:0] alu_result_in,
    input [4:0] rd_in,
    input MemtoReg_in,
    input RegWrite_in,

    output reg [31:0] mem_data_out,
    output reg [31:0] alu_result_out,
    output reg [4:0] rd_out,
    output reg MemtoReg_out,
    output reg RegWrite_out
);

always @(posedge clk or posedge rst)
begin
    if(rst) begin
        mem_data_out   <= 0;
        alu_result_out <= 0;
        rd_out         <= 0;
        MemtoReg_out   <= 0;
        RegWrite_out   <= 0;
    end
    else begin
        mem_data_out   <= mem_data_in;
        alu_result_out <= alu_result_in;
        rd_out         <= rd_in;
        MemtoReg_out   <= MemtoReg_in;
        RegWrite_out   <= RegWrite_in;
    end
end

endmodule

module data_memory(clk,rst,mem_read,mem_write,addr,data_in,data_out);
input clk,rst;
input mem_read;
input mem_write;
input [31:0]addr;
input [31:0]data_in;
output reg [31:0]data_out;

reg [31:0]data_memory[0:1023];


always@(posedge clk)begin
if(rst)begin
data_out<=32'b0;
end
if(mem_write==1)begin
data_memory[addr[11:2]]<=data_in;
end
if(mem_read==1)begin
data_out<=data_memory[addr[11:2]];
end
end
endmodule
  
