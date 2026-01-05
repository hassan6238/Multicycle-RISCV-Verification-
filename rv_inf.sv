// Interface for RISC-V verification
interface rv_inf(input logic clk);

    // Reset signal
    logic reset_n;

    // Instruction inputs (driven by driver)
    logic [31:0] instr;
    logic        instr_valid;
    logic [2:0]  func3;
    logic [6:0]  func7;
    logic [4:0]  rd;
    logic [4:0]  rs1;
    logic [4:0]  rs2;
    logic [6:0]  opcode;
    logic [31:0] imm;

    // Instruction type information (for debug/monitoring)
    // Note: Enum types defined in rv_pkg
    rv_pkg::instr_type_e instr_type;
    rv_pkg::instr_name_e instr_name;

    // Output signals (monitored from DUT)
    logic [31:0] pc;        // Current PC (from DUT, used by reference model)
    logic [31:0] pc_next;
    logic [31:0] rd_value;
    logic [31:0] mem_address;
    logic [31:0] mem_data;
    logic        mem_read;
    logic        mem_write;
    logic        reg_write;

    // FSM state signals (from controller module)
    // Using logic to avoid enum type mismatch between RTL and UVM
    logic [2:0] current_state_logic;
    logic [2:0] next_state_logic;

    // Cast to enum for waveform viewing (named states in waveform)
    rv_pkg::fsm_state_t current_state;
    rv_pkg::fsm_state_t next_state;

    assign current_state = rv_pkg::fsm_state_t'(current_state_logic);
    assign next_state    = rv_pkg::fsm_state_t'(next_state_logic);

    // Control signals from controller module
    logic       branch;
    logic [1:0] result_mux;    // ALU = 2'b00, PC+4 = 2'b01, DATA_MEM = 2'b10
    logic [2:0] branch_op;
    logic       alu_src_a;     // 1'b0 = REG_A, 1'b1 = PC
    logic       alu_src_b;     // 1'b0 = REG_B, 1'b1 = IMME
    logic [5:0] alu_op;
    logic       stall;

    // Signals for PC update verification (from top.v)
    logic        take_branch;   // Branch decision from branch_unit
    logic [31:0] c;             // ALU output (branch/jump target address)

endinterface
