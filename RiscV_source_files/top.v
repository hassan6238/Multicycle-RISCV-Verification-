
`include "definitions.vh"
`default_nettype none
`timescale 1ns/1ns

module top (
    input wire clk,
    input wire rst,
    // External instruction inputs (for UVM testbench)
    input wire [`INST_WIDTH-1:0] ext_instr,
    input wire ext_instr_valid,
    // Debug outputs
    output wire [`DATA_WIDTH-1:0] pc_debug,
    output wire [`INST_WIDTH-1:0] inst_debug,
    output wire [`DATA_WIDTH-1:0] rd_debug,
    output wire [`DATA_WIDTH-1:0] c_debug

);

// Signal Declarations
wire [`INST_WIDTH-1:0] inst_mem;  // Instruction from internal memory
wire [`INST_WIDTH-1:0] inst;      // Final instruction (muxed)
wire [`OPCODE-1:0] opcode;
wire branch;
wire [1:0] result_mux;  // ALU = 2'b00, PC+4 = 2'b01, DATA_MEM = 2'b10
wire [2:0] branch_op;
wire mem_write;
wire alu_src_a;         // 1'b0 = REG_A, 1'b1 = PC
wire alu_src_b;         // 1'b0 = REG_B, 1'b1 = IMME
wire reg_write;
wire [5:0] alu_op;
wire [$clog2(`NUM_REGISTER) - 1: 0] rs1_addr;
wire [$clog2(`NUM_REGISTER) - 1: 0] rs2_addr;
wire [$clog2(`NUM_REGISTER) - 1: 0] rd_addr;

// Decoded addresses - handle U-type and J-type specially
wire [$clog2(`NUM_REGISTER) - 1: 0] decoded_rs1_addr;
wire [$clog2(`NUM_REGISTER) - 1: 0] decoded_rs2_addr;
wire [`DATA_WIDTH-1:0] rs1;
wire [`DATA_WIDTH-1:0] rs2;
wire [`DATA_WIDTH-1:0] sel_alu_src_a;
wire [`DATA_WIDTH-1:0] sel_alu_src_b;
wire [`DATA_WIDTH-1:0] data;
wire take_branch;      // conditional branch signal
wire [`DATA_WIDTH-1:0] immediate;       // sign extended immediates
wire [`DATA_WIDTH-1:0] c;
wire stall;

reg [`DATA_WIDTH-1:0] rd;
reg [`DATA_WIDTH-1:0] pc;
reg [`DATA_WIDTH-1:0] result;

reg [`INST_WIDTH-1:0] if_id_inst;       // if -> id
reg [`DATA_WIDTH-1:0] id_ex_immediate;  // id -> ex
reg [`DATA_WIDTH-1:0] id_ex_rs1;        // id -> ex
reg [`DATA_WIDTH-1:0] id_ex_rs2;        // id -> ex
reg [5:0] id_ex_alu_op;                       // id -> ex
reg [`DATA_WIDTH-1:0] ex_mem_c;         // ex -> mem
reg [`DATA_WIDTH-1:0] mem_wb_data;      // mem -> wb

// Continuos Assignments
// Mux between external instruction (from UVM) and internal memory
assign inst = ext_instr_valid ? ext_instr : inst_mem;

// Properly decode register addresses for U-type (LUI, AUIPC) and J-type (JAL) instructions
// These instructions don't use source registers - bits [19:15] and [24:20] are part of immediate
assign decoded_rs1_addr = ((if_id_inst[6:0] == `OP_LUI) ||
                           (if_id_inst[6:0] == `OP_AUIPC) ||
                           (if_id_inst[6:0] == `OP_JAL)) ? 5'b00000 : if_id_inst[19:15];
assign decoded_rs2_addr = ((if_id_inst[6:0] == `OP_LUI) ||
                           (if_id_inst[6:0] == `OP_AUIPC) ||
                           (if_id_inst[6:0] == `OP_JAL)) ? 5'b00000 : if_id_inst[24:20];

assign sel_alu_src_a = (alu_src_a) ? pc : id_ex_rs1;
assign sel_alu_src_b = (alu_src_b) ? id_ex_immediate : id_ex_rs2;
assign pc_debug = pc;
assign inst_debug = inst;
assign rd_debug = rd;
assign c_debug = c;

// Module Instantiations
instruction_memory imem(    // instruction memory module
    // INPUT
    .i_addr(pc),
    // OUTPUT
    .o_inst(inst_mem)  // Goes to mux, not directly to inst
);

controller ctrl(        // decoder module
    // INPUT
    .i_clk(clk),
    .i_rst(rst),
    .i_inst(if_id_inst),
    // OUTPUT
    .o_branch(branch),
    .o_result_mux(result_mux),  // ALU = 2'b00, PC+4 = 2'b01, DATA_MEM = 2'b10
    .o_branch_op(branch_op),
    .o_mem_write(mem_write),
    .o_alu_src_a(alu_src_a),         // 1'b0 = REG_A, 1'b1 = PC
    .o_alu_src_b(alu_src_b),         // 1'b0 = REG_B, 1'b1 = IMME
    .o_reg_write(reg_write),    
    .o_alu_op(alu_op),
    .o_stall(stall) 
);

// Result Multiplexer to decide which result to use
always @(*) begin
    casez (result_mux)                   // casez for wildcard matching
        2'b00 : rd = c;                  // result from ALU
        2'b01 : rd = pc + 4;             // incrementing pc to next address
        2'b1? : rd = mem_wb_data;        // data from data memory
        default: rd = 32'd0;             // default value
    endcase
end

register_file reg_file(     // register file module
    .i_clk(clk),
    .i_rst(rst),
    .i_we(reg_write),
    .i_rd(rd),
    .i_rd_addr(if_id_inst[11:7]),
    .i_rs1_addr(decoded_rs1_addr),     // Use decoded address (0 for LUI/AUIPC/JAL)
    .i_rs2_addr(decoded_rs2_addr),     // Use decoded address (0 for LUI/AUIPC/JAL)
    // OUTPUT
    .o_rs1(rs1),
    .o_rs2(rs2)
);

alu alu(        // alu unit module
    .i_alu_op(id_ex_alu_op),
    .i_a(sel_alu_src_a),
    .i_b(sel_alu_src_b),
    .o_c(c)
);

// (""")
sign_extension sign_ext(        // sign extension module
    .i_inst(if_id_inst),
    .i_opcode(if_id_inst[6:0]),
    .o_immediate_extended(immediate)
);

branch_unit b(
    .i_branch(branch),
    .i_branch_op(branch_op),
    .i_a(id_ex_rs1),
    .i_b(id_ex_rs2),
    .o_take(take_branch)
);

data_memory dmem(
    .i_clk(clk),
    .i_we(mem_write),
    .i_addr(ex_mem_c),
    .i_data(id_ex_rs2),     // will cause issue in pipelining
    .o_data(data)    
);

// Updating PC value (Procedural Assignment)
always@(posedge clk or posedge rst) begin 
    if(rst) begin
        pc <= 0;
    end 
    else if(!stall) begin
        if(take_branch) begin 
            pc <= c;
        end 
        else begin
            pc <= pc + 4;
        end
    end
    else pc <= pc;
end

/* 
if -> id register
id -> ex register
ex -> mem register
mem -> wb register
*/ 
always @(posedge clk or posedge rst) begin
    if(rst) begin
        if_id_inst <= 0;

        id_ex_rs1 <= 0;
        id_ex_rs2 <= 0;
        id_ex_immediate <= 0;
        id_ex_alu_op <= 0;

        ex_mem_c <= 0;

        mem_wb_data <= 0;
    end
    else begin
        if_id_inst <= inst;

        id_ex_rs1 <= rs1;
        id_ex_rs2 <= rs2;
        id_ex_immediate <= immediate;
        id_ex_alu_op <= alu_op;

        ex_mem_c <= c;

        mem_wb_data <= data;
    end
end


endmodule
