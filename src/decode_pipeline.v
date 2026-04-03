`timescale 1ns / 1ps


module decode_pipeline(
input clk,
input rst,
input [31:0]reg_pc,
input [31:0]instruction,

// hazard inputs
input ex_mem,
input [4:0]ex_rd,

// writeback inputs
input wb_RegWrite,
input [4:0] wb_rd,
input [31:0] wb_write_data,

// outputs to next stage
output reg [31:0]reg_dec_pc,
output reg RegDst,
output reg ALUSrc,
output reg MemtoReg,
output reg RegWrite,
output reg MemRead,
output reg MemWrite,
output reg Branch,
output reg Jump,
output reg [3:0] ALUControl,

output reg [4:0]reg_dec_rd,
output reg [4:0]reg_dec_rs1,
output reg [4:0]reg_dec_rs2,
output reg [4:0]reg_dec_shift,

output reg [31:0]Src_A,
output reg [31:0]Src_B,

// hazard outputs
output reg stall,
output reg pcwrite,
output reg IF_ID_Write,

// control hazard outputs
output BranchTaken,
output [31:0]branch_addr,
output [31:0]jump_addr,
output IF_flush
);

//////////////////////////////////////////////////////
// Instruction fields
//////////////////////////////////////////////////////
wire [5:0]opcode;
wire [4:0]dec_rd;
wire [4:0]dec_rs1;
wire [4:0]dec_rs2;
wire [4:0]dec_shift;

assign opcode    = instruction[31:26];
assign dec_rd    = instruction[25:21];
assign dec_rs1   = instruction[20:16];
assign dec_rs2   = instruction[15:11];
assign dec_shift = instruction[10:6];

//////////////////////////////////////////////////////
// Register File
//////////////////////////////////////////////////////
wire [31:0]read_data1;
wire [31:0]read_data2;

register_file RF(
.dec_rd(wb_rd),
.dec_rs1(dec_rs1),
.dec_rs2(dec_rs2),
.clk(clk),
.rst(rst),
.RegWrite(wb_RegWrite),
.write_data(wb_write_data),
.read_data1(read_data1),
.read_data2(read_data2)
);

//////////////////////////////////////////////////////
// Immediate Extend
//////////////////////////////////////////////////////
wire [31:0]extend_imm;
assign extend_imm = {{16{instruction[15]}},instruction[15:0]};

//////////////////////////////////////////////////////
// Load-use Hazard Detection
//////////////////////////////////////////////////////
wire load_use_hazard;
assign load_use_hazard =
        ex_mem &&
        ((ex_rd==dec_rs1) || (ex_rd==dec_rs2));

//////////////////////////////////////////////////////
// Branch Comparator
//////////////////////////////////////////////////////
wire zero;
assign zero = (read_data1 == read_data2);

//////////////////////////////////////////////////////
// Branch / Jump Decision
//////////////////////////////////////////////////////
assign BranchTaken = Branch & zero;
assign branch_addr = reg_pc + (extend_imm << 2);
assign jump_addr   = {reg_pc[31:28], instruction[25:0], 2'b00};
assign IF_flush    = BranchTaken | Jump;

//////////////////////////////////////////////////////
// ALU Source
//////////////////////////////////////////////////////
wire [31:0]imm;
assign imm = ALUSrc ? extend_imm : read_data2;

//////////////////////////////////////////////////////
// Control Unit
//////////////////////////////////////////////////////
reg c_RegDst,c_ALUSrc,c_MemtoReg,c_RegWrite;
reg c_MemRead,c_MemWrite,c_Branch,c_Jump;
reg [3:0]c_ALUControl;

always @(*) begin
    // default zero
    c_RegDst    = 0;
    c_ALUSrc    = 0;
    c_MemtoReg  = 0;
    c_RegWrite  = 0;
    c_MemRead   = 0;
    c_MemWrite  = 0;
    c_Branch    = 0;
    c_Jump      = 0;
    c_ALUControl= 4'b0000;

    case(opcode)
    // R-type instructions
    6'b000000, // Add
    6'b000001: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b0000; end
    6'b000010, // Sub
    6'b000011: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b0001; end
    6'b000100: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b0010; end // And
    6'b000101: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b0011; end // Or
    6'b000110: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b0100; end // Xor
    6'b000111: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b0101; end // Nor
    6'b010010: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b0110; end // Sll
    6'b010011: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b0111; end // Srl
    6'b010100: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b1000; end // Sra
    6'b010010: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b1011; end // Sllv
    6'b010011: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b1101; end // Srlv
    6'b010100: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b1110; end // Srav
    6'b010000: begin c_RegDst=1; c_RegWrite=1; c_ALUControl=4'b1001; end // Slt
    6'b010111: begin c_Branch=1; c_ALUControl=4'b1101; end // Bltz
    6'b010101: begin c_Branch=1; c_ALUControl=4'b1100; end // Beq
    6'b010110: begin c_Branch=1; c_ALUControl=4'b1100; end // Bne
    6'b111111: begin c_Jump=1; c_RegWrite=1; end // Jal
    6'b000111: begin c_Jump=1; end // Jr
    // I-type instructions
    6'b001000: begin c_ALUSrc=1; c_RegWrite=1; c_ALUControl=4'b0000; end // Addi
    6'b001001: begin c_ALUSrc=1; c_RegWrite=1; c_ALUControl=4'b0001; end // Subi
    6'b001010: begin c_ALUSrc=1; c_RegWrite=1; c_ALUControl=4'b0010; end // Andi
    6'b001011: begin c_ALUSrc=1; c_RegWrite=1; c_ALUControl=4'b0011; end // Ori
    6'b001100: begin c_ALUSrc=1; c_RegWrite=1; c_ALUControl=4'b0100; end // Xori
    6'b001101: begin c_ALUSrc=1; c_RegWrite=1; c_ALUControl=4'b0101; end // Nori
    6'b010001: begin c_ALUSrc=1; c_RegWrite=1; c_ALUControl=4'b1001; end // Slti
    6'b011000: begin c_ALUSrc=1; c_RegWrite=1; c_ALUControl=4'b1010; end // Lui
    6'b011100,6'b011110,6'b011111: begin c_ALUSrc=1; c_MemtoReg=1; c_RegWrite=1; c_MemRead=1; c_ALUControl=4'b0000; end // Lw,Lb,Lbu
    6'b011101,6'b100000: begin c_ALUSrc=1; c_MemWrite=1; c_ALUControl=4'b0000; end // Sw,Sb
    6'b010001: begin c_ALUSrc=1; c_RegWrite=1; c_ALUControl=4'b1001; end // Stli
    default: begin c_ALUControl=4'b0000; end
    endcase
end

//////////////////////////////////////////////////////
// Hazard Stall Control
//////////////////////////////////////////////////////
always@(*)begin
if(load_use_hazard)begin
stall=1; pcwrite=0; IF_ID_Write=0;
end
else begin
stall=0; pcwrite=1; IF_ID_Write=1;
end
end

//////////////////////////////////////////////////////
// ID/EX PIPELINE REGISTER
//////////////////////////////////////////////////////
always@(posedge clk)begin
if (rst || load_use_hazard)begin
RegDst<=0; ALUSrc<=0; MemtoReg<=0; RegWrite<=0;
MemRead<=0; MemWrite<=0; Branch<=0; Jump<=0; ALUControl<=0;
reg_dec_pc<=0; Src_A<=0; Src_B<=0;
reg_dec_rd<=0; reg_dec_rs1<=0; reg_dec_rs2<=0; reg_dec_shift<=0;
end
else begin
reg_dec_pc<=reg_pc;
Src_A<=read_data1;
Src_B<=imm;
reg_dec_rd<=dec_rd;
reg_dec_rs1<=dec_rs1;
reg_dec_rs2<=dec_rs2;
reg_dec_shift<=dec_shift;
RegDst<=c_RegDst; ALUSrc<=c_ALUSrc; MemtoReg<=c_MemtoReg; RegWrite<=c_RegWrite;
MemRead<=c_MemRead; MemWrite<=c_MemWrite; Branch<=c_Branch; Jump<=c_Jump; ALUControl<=c_ALUControl;
end
end

endmodule


module register_file(dec_rd,dec_rs1,dec_rs2,clk,rst,RegWrite,write_data,read_data1,read_data2);
input [4:0]dec_rd;
input [4:0]dec_rs1;
input [4:0]dec_rs2;
input clk,rst;
input RegWrite;
input [31:0]write_data;
output [31:0]read_data1;
output [31:0]read_data2;
integer i;

reg [31:0]register_mem[0:31];

assign read_data1=(RegWrite&&dec_rd!=0&&dec_rd==dec_rs1)?write_data:register_mem[dec_rs1];
assign read_data2=(RegWrite&&dec_rd!=0&&dec_rd==dec_rs2)?write_data:register_mem[dec_rs2];

always@(posedge clk)begin
if (rst)begin
for(i=0;i<32;i=i+1)
register_mem[i]<=0;
end
else if(RegWrite==1&&dec_rd!=0)begin
register_mem[dec_rd]<=write_data;
end
end
endmodule