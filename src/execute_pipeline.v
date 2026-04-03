`timescale 1ns / 1ps


module execute_pipeline(

input [31:0]reg_dec_pc,

input [31:0]Src_A,
input [31:0]Src_B,
input [31:0]Imm,

input [4:0]reg_dec_rs1,
input [4:0]reg_dec_rs2,
input [4:0]reg_dec_rd,
input [4:0]reg_dec_shift,

input RegDst,
input ALUSrc,
input MemtoReg,
input RegWrite,
input MemRead,
input MemWrite,
input Branch,
input Jump,

input [3:0]ALUControl,

input [31:0]jump_target,
input [31:0]jump_reg_target,

// forwarding inputs
input [31:0]ex_mem_result,
input [31:0]mem_wb_result,
input ex_mem_regwrite,
input mem_wb_regwrite,
input [4:0]ex_mem_rd,
input [4:0]mem_wb_rd,

// outputs to MEM stage
output [31:0]alu_result,
output [31:0]write_data,
output [4:0]write_reg,

output [31:0]branch_target,
output branch_taken,

output [31:0]jump_addr,
output jump_taken,

output Zero,
output Negative
);

////////////////////////////////////////////////////////////
//// Forwarding Unit
////////////////////////////////////////////////////////////

wire [31:0]forwardA;
wire [31:0]forwardB;

forwarding_unit FU(

.alu_src_a(Src_A),
.alu_src_b(Src_B),

.ex_mem_result(ex_mem_result),
.mem_wb_result(mem_wb_result),

.register_write(ex_mem_regwrite),
.mem_regwrite(mem_wb_regwrite),

.exe_rd(ex_mem_rd),
.mem_rd(mem_wb_rd),

.dec_rs1(reg_dec_rs1),
.dec_rs2(reg_dec_rs2),

.alu_a(forwardA),
.alu_b(forwardB)

);

////////////////////////////////////////////////////////////
//// ALUSrc MUX
////////////////////////////////////////////////////////////

wire [31:0]alu_B;

assign alu_B = (ALUSrc==1)?Imm:forwardB;

////////////////////////////////////////////////////////////
//// ALU
////////////////////////////////////////////////////////////

ALU alu_unit(

.A(forwardA),
.B(alu_B),
.shift(reg_dec_shift),
.ALUControl(ALUControl),

.Result(alu_result),
.Zero(Zero),
.Carry(),
.Overflow(),
.Negative(Negative)

);

////////////////////////////////////////////////////////////
//// Branch Logic
////////////////////////////////////////////////////////////

wire branch_eq;
wire branch_ne;
wire branch_lt;

assign branch_eq = (forwardA == forwardB);
assign branch_ne = (forwardA != forwardB);
assign branch_lt = ($signed(forwardA) < 0);

assign branch_taken =
        (Branch && ALUControl==4'b1100 && branch_eq) ||   // BEQ
        (Branch && ALUControl==4'b1101 && branch_ne) ||   // BNE
        (Branch && ALUControl==4'b1110 && branch_lt);     // BLTZ

assign branch_target =
        reg_dec_pc + 4 + (Imm << 2);

////////////////////////////////////////////////////////////
//// Destination Register Selection
////////////////////////////////////////////////////////////

assign write_reg = (RegDst==1)?reg_dec_rd:reg_dec_rs2;

////////////////////////////////////////////////////////////
//// Store Data Forwarding
////////////////////////////////////////////////////////////

assign write_data = forwardB;

////////////////////////////////////////////////////////////
//// Jump Logic
////////////////////////////////////////////////////////////

assign jump_taken = Jump;

assign jump_addr =
        (ALUControl==4'b1011)?jump_reg_target:jump_target;

endmodule
module ALU(
input [31:0] A,
input [31:0] B,
input [4:0] shift,
input [3:0] ALUControl,
output reg [31:0] Result,
output Zero,
output reg Carry,
output reg Overflow,
output Negative
);

reg [32:0] temp;

always @(*) begin

Carry = 0;
Overflow = 0;
Result = 0;

case(ALUControl)

// ADD
4'b0000: begin
temp = {1'b0,A} + {1'b0,B};
Result = temp[31:0];
Carry = temp[32];
Overflow = (A[31]==B[31]) && (Result[31]!=A[31]);
end

// SUB
4'b0001: begin
temp = {1'b0,A} - {1'b0,B};
Result = temp[31:0];
Carry = temp[32];
Overflow = (A[31]!=B[31]) && (Result[31]!=A[31]);
end

// AND
4'b0010: Result = A & B;

// OR
4'b0011: Result = A | B;

// XOR
4'b0100: Result = A ^ B;

// NOR
4'b0101: Result = ~(A | B);

// SLL
4'b0110: Result = B << shift;

// SRL
4'b0111: Result = B >> shift;

// SRA
4'b1000: Result = $signed(B) >>> shift;

// SLT
4'b1001: Result = ($signed(A) < $signed(B)) ? 32'd1 : 32'd0;

// LUI
4'b1010: Result = {B[15:0],16'b0};

// JR
4'b1011: Result = A;

// SUB for branch comparison
4'b1100: Result = A - B;

// BNE comparison
4'b1101: Result = A - B;

// BLTZ
4'b1110: Result = ($signed(A) < 0) ? 32'd1 : 32'd0;

default: Result = 0;

endcase

end

assign Zero = (Result==0);
assign Negative = Result[31];

endmodule

module forwarding_unit(alu_src_a,alu_src_b,ex_mem_result,mem_wb_result,register_write,mem_regwrite,exe_rd,mem_rd,dec_rs1,dec_rs2,alu_a,alu_b);
input [31:0]alu_src_a;
input [31:0]alu_src_b;
input [31:0]ex_mem_result;
input [31:0]mem_wb_result;
input register_write;
input mem_regwrite;
input [4:0]exe_rd;
input [4:0]mem_rd;
input [4:0]dec_rs1;
input [4:0]dec_rs2;
output reg [31:0]alu_a;
output reg [31:0]alu_b;
reg [1:0]forward_a;
reg [1:0]forward_b;
always@(*)begin
forward_a=2'b00;
forward_b=2'b00;
if (register_write && (exe_rd != 0) && (exe_rd == dec_rs1))
forward_a = 2'b01;
else if (mem_regwrite && (mem_rd != 0) && (mem_rd == dec_rs1))
forward_a = 2'b10;
if (register_write && (exe_rd != 0) && (exe_rd == dec_rs2))
forward_b = 2'b01;
else if (mem_regwrite && (mem_rd != 0) && (mem_rd == dec_rs2))
forward_b = 2'b10;
end

always@(*)begin
case(forward_a)
2'b00:alu_a=alu_src_a;
2'b01: alu_a=ex_mem_result;
2'b10:alu_a=mem_wb_result;
default:alu_a=alu_src_a;
endcase
case(forward_b)
2'b00:alu_b=alu_src_b;
2'b01: alu_b=ex_mem_result;
2'b10:alu_b=mem_wb_result;
default:alu_b=alu_src_b;
endcase

end
endmodule

