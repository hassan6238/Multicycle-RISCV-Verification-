// RV32I UVM Verification Package
package rv_pkg;

    // Import UVM package
    import uvm_pkg::*;
    `include "uvm_macros.svh"

    // Enum type definitions
    typedef enum {INPUT_MONITOR, OUTPUT_MONITOR} monitor_type_e;

    // Instruction type enum
    typedef enum {R_TYPE, I_TYPE, S_TYPE, B_TYPE, U_TYPE, J_TYPE} instr_type_e;

    // Instruction name enum
    typedef enum {
        // R-type
        ADD, SUB, AND, OR, XOR, SLL, SRL, SRA,
        // I-type ALU
        ADDI, ANDI, ORI, XORI, SLLI, SRLI, SRAI,
        // I-type Load
        LW,
        // S-type Store
        SW,
        // B-type Branch
        BEQ, BNE, BLT, BGE,
        // U-type
        LUI, AUIPC,
        // J-type
        JAL, JALR,
        // Special
        NOP
    } instr_name_e;

    // FSM state enum - Matches new RTL 5-state FSM
    typedef enum logic [2:0] {
        RESET = 3'b111,
        IF    = 3'b000,  // Instruction Fetch
        ID    = 3'b001,  // Instruction Decode
        EX    = 3'b010,  // Execute
        MEM   = 3'b011,  // Memory Access
        WB    = 3'b100   // Write Back
    } fsm_state_t;

    // Include UVM components in compilation order
    `include "rv_seq_item.sv"
    `include "rv_seq.sv"
    `include "rv_seqr.sv"
    `include "rv_v_seqr.sv"
    `include "rv_v_seq.sv"
    `include "rv_driver.sv"
    `include "rv_monitor.sv"
    `include "rv_ref_model.sv"
    `include "rv_sb.sv"
    `include "rv_agent.sv"
    `include "rv_env.sv"
    `include "rv_test.sv"

endpackage
