`timescale 1ns / 1ps



module Pipeline_processor_5_stage(
    input clk,
    input rst
);

    // ------------------------------
    // Fetch Stage Signals
    // ------------------------------
    wire [31:0] IF_PC;
    wire [31:0] IF_instruction;
    wire IF_flush;
    wire pcwrite;
    wire IF_ID_Write;

    // IF/ID pipeline registers
    reg [31:0] IF_ID_PC_reg;
    reg [31:0] IF_ID_instruction_reg;

    // ------------------------------
    // Decode Stage Outputs
    // ------------------------------
    wire [31:0] ID_PC;
    wire [31:0] ID_Src_A;
    wire [31:0] ID_Src_B;
    wire [31:0] ID_Imm;
    wire [4:0]  ID_rd;
    wire [4:0]  ID_rs1;
    wire [4:0]  ID_rs2;
    wire [4:0]  ID_shift;

    wire ID_RegDst, ID_ALUSrc, ID_MemtoReg, ID_RegWrite;
    wire ID_MemRead, ID_MemWrite, ID_Branch, ID_Jump;
    wire [3:0] ID_ALUControl;

    wire BranchTaken;
    wire [31:0] branch_addr;
    wire [31:0] jump_addr;

    // Hazard detection
    wire stall;

    // WB signals
    wire [31:0] WB_WriteData;
    wire [4:0]  WB_WriteReg;
    wire        WB_RegWrite;

    // ------------------------------
    // EX/MEM pipeline registers
    // ------------------------------
    reg [31:0] EX_MEM_alu_result_reg;
    reg [31:0] EX_MEM_write_data_reg;
    reg [4:0]  EX_MEM_rd_reg;
    reg        EX_MEM_MemRead_reg;
    reg        EX_MEM_MemWrite_reg;
    reg        EX_MEM_RegWrite_reg;
    reg        EX_MEM_MemtoReg_reg;
    reg [31:0] EX_MEM_branch_target_reg;
    reg        EX_MEM_branch_taken_reg;
    reg [31:0] EX_MEM_jump_addr_reg;
    reg        EX_MEM_jump_taken_reg;
    reg        EX_MEM_Zero_reg;
    reg        EX_MEM_Negative_reg;

    // ------------------------------
    // MEM/WB pipeline registers
    // ------------------------------
    wire [31:0] MEM_WB_mem_data;
    wire [31:0] MEM_WB_ALU_result;
    wire [4:0]  MEM_WB_rd;
    wire MEM_WB_MemtoReg;
    wire MEM_WB_RegWrite;

    // ------------------------------
    // Instantiate Fetch Stage
    // ------------------------------
    fetch_pipeline fetch_stage(
        .clk(clk),
        .rst(rst),
        .branch_taken(EX_MEM_branch_taken_reg),
        .branch_addr(EX_MEM_branch_target_reg),
        .jump_taken(EX_MEM_jump_taken_reg),
        .jump_addr(EX_MEM_jump_addr_reg),
        .pcwrite(pcwrite),
        .IF_flush(IF_flush),
        .IF_PC(IF_PC),
        .IF_instruction(IF_instruction)
    );

    // ------------------------------
    // Decode Stage
    // ------------------------------
    decode_pipeline ID_stage(
        .clk(clk),
        .rst(rst),
        .reg_pc(IF_ID_PC_reg),
        .instruction(IF_ID_instruction_reg),

        // Hazard inputs
        .ex_mem(EX_MEM_RegWrite_reg),
        .ex_rd(EX_MEM_rd_reg),

        // WB inputs
        .wb_RegWrite(WB_RegWrite),
        .wb_rd(WB_WriteReg),
        .wb_write_data(WB_WriteData),

        // Outputs to EX
        .reg_dec_pc(ID_PC),
        .Src_A(ID_Src_A),
        .Src_B(ID_Src_B),
        .reg_dec_rd(ID_rd),
        .reg_dec_rs1(ID_rs1),
        .reg_dec_rs2(ID_rs2),
        .reg_dec_shift(ID_shift),
        .RegDst(ID_RegDst),
        .ALUSrc(ID_ALUSrc),
        .MemtoReg(ID_MemtoReg),
        .RegWrite(ID_RegWrite),
        .MemRead(ID_MemRead),
        .MemWrite(ID_MemWrite),
        .Branch(ID_Branch),
        .Jump(ID_Jump),
        .ALUControl(ID_ALUControl),
        .stall(stall),
        .pcwrite(pcwrite),
        .IF_ID_Write(IF_ID_Write),
        .BranchTaken(BranchTaken),
        .branch_addr(branch_addr),
        .jump_addr(jump_addr),
        .IF_flush(IF_flush)
    );

    // ------------------------------
    // EX Stage
    // ------------------------------
    wire [31:0] EX_ALU_result;
    wire [31:0] EX_write_data;
    wire [4:0]  EX_write_reg;
    wire [31:0] EX_branch_target;
    wire        EX_branch_taken;
    wire [31:0] EX_jump_addr;
    wire        EX_jump_taken;
    wire EX_Zero, EX_Negative;

    execute_pipeline EX_stage(
        .reg_dec_pc(ID_PC),
        .Src_A(ID_Src_A),
        .Src_B(ID_Src_B),
        .Imm(ID_Imm),
        .reg_dec_rs1(ID_rs1),
        .reg_dec_rs2(ID_rs2),
        .reg_dec_rd(ID_rd),
        .reg_dec_shift(ID_shift),
        .RegDst(ID_RegDst),
        .ALUSrc(ID_ALUSrc),
        .MemtoReg(ID_MemtoReg),
        .RegWrite(ID_RegWrite),
        .MemRead(ID_MemRead),
        .MemWrite(ID_MemWrite),
        .Branch(ID_Branch),
        .Jump(ID_Jump),
        .ALUControl(ID_ALUControl),
        .jump_target(jump_addr),
        .jump_reg_target(ID_Src_A),

        // Forwarding inputs
        .ex_mem_result(EX_MEM_alu_result_reg),
        .mem_wb_result(WB_WriteData),
        .ex_mem_regwrite(EX_MEM_RegWrite_reg),
        .mem_wb_regwrite(WB_RegWrite),
        .ex_mem_rd(EX_MEM_rd_reg),
        .mem_wb_rd(WB_WriteReg),

        // Outputs
        .alu_result(EX_ALU_result),
        .write_data(EX_write_data),
        .write_reg(EX_write_reg),
        .branch_target(EX_branch_target),
        .branch_taken(EX_branch_taken),
        .jump_addr(EX_jump_addr),
        .jump_taken(EX_jump_taken),
        .Zero(EX_Zero),
        .Negative(EX_Negative)
    );

    // ------------------------------
    // EX/MEM pipeline registers logic
    // ------------------------------
    always @(posedge clk) begin
        if(rst) begin
            EX_MEM_alu_result_reg    <= 0;
            EX_MEM_write_data_reg    <= 0;
            EX_MEM_rd_reg            <= 0;
            EX_MEM_MemRead_reg       <= 0;
            EX_MEM_MemWrite_reg      <= 0;
            EX_MEM_RegWrite_reg      <= 0;
            EX_MEM_MemtoReg_reg      <= 0;
            EX_MEM_branch_target_reg <= 0;
            EX_MEM_branch_taken_reg  <= 0;
            EX_MEM_jump_addr_reg     <= 0;
            EX_MEM_jump_taken_reg    <= 0;
            EX_MEM_Zero_reg          <= 0;
            EX_MEM_Negative_reg      <= 0;
        end else begin
            EX_MEM_alu_result_reg    <= EX_ALU_result;
            EX_MEM_write_data_reg    <= EX_write_data;
            EX_MEM_rd_reg            <= EX_write_reg;
            EX_MEM_MemRead_reg       <= ID_MemRead;
            EX_MEM_MemWrite_reg      <= ID_MemWrite;
            EX_MEM_RegWrite_reg      <= ID_RegWrite;
            EX_MEM_MemtoReg_reg      <= ID_MemtoReg;
            EX_MEM_branch_target_reg <= EX_branch_target;
            EX_MEM_branch_taken_reg  <= EX_branch_taken;
            EX_MEM_jump_addr_reg     <= EX_jump_addr;
            EX_MEM_jump_taken_reg    <= EX_jump_taken;
            EX_MEM_Zero_reg          <= EX_Zero;
            EX_MEM_Negative_reg      <= EX_Negative;
        end
    end

    // ------------------------------
    // MEM Stage
    // ------------------------------
    memory_pipeline MEM_stage(
        .clk(clk),
        .rst(rst),
        .MemRead(EX_MEM_MemRead_reg),
        .MemWrite(EX_MEM_MemWrite_reg),
        .MemtoReg(EX_MEM_MemtoReg_reg),
        .RegWrite(EX_MEM_RegWrite_reg),
        .EX_MEM_ALU_result(EX_MEM_alu_result_reg),
        .EX_MEM_write_data(EX_MEM_write_data_reg),
        .EX_MEM_rd(EX_MEM_rd_reg),
        .MEM_WB_mem_data(MEM_WB_mem_data),
        .MEM_WB_ALU_result(MEM_WB_ALU_result),
        .MEM_WB_rd(MEM_WB_rd),
        .MEM_WB_MemtoReg(MEM_WB_MemtoReg),
        .MEM_WB_RegWrite(MEM_WB_RegWrite)
    );

    // ------------------------------
    // WB Stage
    // ------------------------------
    WB_stage WB_stage_inst(
        .MemtoReg(MEM_WB_MemtoReg),
        .RegWrite(MEM_WB_RegWrite),
        .MEM_WB_mem_data(MEM_WB_mem_data),
        .MEM_WB_ALU_result(MEM_WB_ALU_result),
        .MEM_WB_rd(MEM_WB_rd),
        .WriteData(WB_WriteData),
        .WriteReg(WB_WriteReg),
        .RegWrite_out(WB_RegWrite)
    );

    // ------------------------------
    // IF/ID pipeline registers
    // ------------------------------
    always @(posedge clk) begin
        if (rst || IF_flush) begin
            IF_ID_PC_reg <= 0;
            IF_ID_instruction_reg <= 0;
        end else if (IF_ID_Write) begin
            IF_ID_PC_reg <= IF_PC;
            IF_ID_instruction_reg <= IF_instruction;
        end
    end

endmodule