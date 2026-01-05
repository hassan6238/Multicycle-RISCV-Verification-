class rv_seq_item extends uvm_sequence_item;

rand bit [4:0] rs1;           // register source 1
rand bit [4:0] rs2;           // register source 2
rand bit [4:0] rd;            // register destination
rand bit [6:0] opcode;  // operation code
rand bit [31:0] imm;    // immediate value
bit [31:0] pc;                // program counter (sampled from DUT, not randomized)
rand bit [2:0] funct3;  // function code 3 bits
rand bit [6:0] funct7;  // function code 7 bits
rand instr_type_e instr_type; // instruction type
rand instr_name_e instr_name; // specific operation

bit [31:0] instr;               // full instruction word
bit [31:0] pc_next;             // next program counter
bit [31:0] expected_rd_value;   // expected value in destination register
bit [31:0] mem_address;         // memory address for load/store operations
bit [31:0] mem_data;            // data for memory operations
bit        mem_read;            // memory read flag
bit        mem_write;           // memory write flag
bit        reg_write;           // register write flag

// FSM state information (type defined in rv_pkg)
fsm_state_t current_state;      // Current FSM state
fsm_state_t next_state;         // Next FSM state

// Control signals from controller (matching new RTL)
bit       branch;               // Branch control signal
bit [1:0] result_mux;           // Result multiplexer (ALU=00, PC+4=01, MEM=10)
bit [2:0] branch_op;            // Branch operation type
bit       alu_src_a;            // ALU source A (0=REG, 1=PC)
bit       alu_src_b;            // ALU source B (0=REG, 1=IMM)
bit [5:0] alu_op;               // ALU operation
bit       stall;                // Pipeline stall signal
bit       instr_valid;          // Instruction valid flag

// PC update verification signals
bit        take_branch;         // Branch decision (from branch_unit)
bit [31:0] alu_result;          // ALU output 'c' (branch/jump target)


// Factory registration
`uvm_object_utils_begin(rv_seq_item)
    `uvm_field_int(rs1 ,UVM_ALL_ON )
    `uvm_field_int(rs2 ,UVM_ALL_ON )
    `uvm_field_int(rd  ,UVM_ALL_ON )
    `uvm_field_int(opcode ,UVM_ALL_ON )
    `uvm_field_int(imm ,UVM_ALL_ON )
    `uvm_field_int(pc ,UVM_ALL_ON )
    `uvm_field_int(funct3 ,UVM_ALL_ON )
    `uvm_field_int(funct7 ,UVM_ALL_ON )
    `uvm_field_int(instr ,UVM_ALL_ON )
    `uvm_field_int(pc_next ,UVM_ALL_ON )
    `uvm_field_int(expected_rd_value ,UVM_ALL_ON )
    `uvm_field_int(mem_address ,UVM_ALL_ON )
    `uvm_field_int(mem_data ,UVM_ALL_ON )
    `uvm_field_int(mem_read ,UVM_ALL_ON )
    `uvm_field_int(mem_write ,UVM_ALL_ON )
    `uvm_field_int(reg_write ,UVM_ALL_ON )
    `uvm_field_enum(fsm_state_t, current_state, UVM_ALL_ON)
    `uvm_field_enum(fsm_state_t, next_state, UVM_ALL_ON)
    `uvm_field_int(branch ,UVM_ALL_ON )
    `uvm_field_int(result_mux ,UVM_ALL_ON )
    `uvm_field_int(branch_op ,UVM_ALL_ON )
    `uvm_field_int(alu_src_a ,UVM_ALL_ON )
    `uvm_field_int(alu_src_b ,UVM_ALL_ON )
    `uvm_field_int(alu_op ,UVM_ALL_ON )
    `uvm_field_int(stall ,UVM_ALL_ON )
    `uvm_field_int(instr_valid ,UVM_ALL_ON )
    `uvm_field_int(take_branch ,UVM_ALL_ON )
    `uvm_field_int(alu_result ,UVM_ALL_ON )
`uvm_object_utils_end

    function new(string name= " rv_seq_item");
        super.new(name);
    endfunction

    // Ensure instr_type and instr_name are consistent
    constraint type_name_consistency {
        if(instr_type == R_TYPE) {
            instr_name inside {ADD, SUB, AND, OR, XOR, SLL, SRL, SRA};
        }
        if(instr_type == I_TYPE) {
            instr_name inside {ADDI, ANDI, ORI, XORI, SLLI, SRLI, SRAI,
                              LW, JALR};
        }
        if(instr_type == S_TYPE) {
            instr_name inside {SW};
        }
        if(instr_type == B_TYPE) {
            instr_name inside {BEQ, BNE, BLT, BGE};
        }
        if(instr_type == U_TYPE) {
            instr_name inside {LUI, AUIPC};
        }
        if(instr_type == J_TYPE) {
            instr_name inside {JAL};
        }
    }

    // U-type instructions (LUI, AUIPC) don't use source registers
    constraint u_type_no_src_regs {
        if(instr_name inside {LUI, AUIPC}) {
            rs1 == 5'd0;
            rs2 == 5'd0;
        }
    }

    // J-type instructions (JAL) don't use source registers
    constraint j_type_no_src_regs {
        if(instr_name == JAL) {
            rs1 == 5'd0;
            rs2 == 5'd0;
        }
    }

    constraint no_write_0{
        if(instr_name inside {
            // R-type
            ADD, SUB, AND, OR, XOR, SLL, SRL, SRA,
            // I-type ALU
            ADDI, ANDI, ORI, XORI, SLLI, SRLI, SRAI,
            // Loads
            LW,
            // Jumps
            JAL, JALR,
            // U-type
            LUI, AUIPC
        }) {
            rd != 5'd0;
        }
    }
   
    // R-type instructions don't use immediate field
    constraint r_type_no_imm {
        if(instr_name inside {ADD, SUB, AND, OR, XOR, SLL, SRL, SRA}) {
            imm == 32'd0;
        }
    }

    constraint func3_encoding {
        // ALU operations
        if( instr_name inside { ADD, ADDI, SUB}) {
            funct3 == 3'b000;
        }
        if( instr_name inside { SLL, SLLI}) {
            funct3 == 3'b001;
        }
        if( instr_name inside { XOR, XORI}) {
            funct3 == 3'b100;
        }
        if( instr_name inside { SRL, SRLI, SRA, SRAI}) {
            funct3 == 3'b101;
        }
        if( instr_name inside { OR, ORI}) {
            funct3 == 3'b110;
        }
        if( instr_name inside { AND, ANDI}) {
            funct3 == 3'b111;
        }

        // Load instructions
        if(instr_name == LW) funct3 == 3'b010;

        // Store instructions
        if(instr_name == SW) funct3 == 3'b010;

        // Branch instructions
        if(instr_name == BEQ) funct3 == 3'b000;
        if(instr_name == BNE) funct3 == 3'b001;
        if(instr_name == BLT) funct3 == 3'b100;
        if(instr_name == BGE) funct3 == 3'b101;

        // JALR
        if(instr_name == JALR) funct3 == 3'b000;
    }

    constraint func7_encoding {
        if( instr_name inside { ADD, OR, XOR, AND, SLL, SRL, SLLI, SRLI}) {
            funct7 == 7'b0000000;
        }
        if( instr_name inside { SRAI, SRA, SUB}) {
            funct7 == 7'b0100000;
        }
    }



    constraint nop_instr {
        if( instr_name == NOP) {
            rd == 5'd0;
            rs1 == 5'd0;
            rs2 == 5'd0;
            opcode == 7'b0010011;
            funct3 == 3'b000;
            funct7 == 7'b0000000;
            imm == 32'd0;
        }
    }

    constraint imm_encoding {
        // I-type ALU and Load/Store (12-bit signed immediate)
        if( instr_name inside { ADDI, ANDI, ORI, XORI,
                                LW,
                                SW,
                                JALR}) {
            imm[31:12] == 20'd0;
        }

        // Shift immediate instructions (5-bit shift amount)
        if( instr_name inside { SLLI, SRLI}) {
            imm[31:5] == 27'd0;
        }

        // SRAI has special encoding in upper bits
        if ( instr_name == SRAI) {
            imm[11:5] == 7'b0100000;
            imm[31:12] == 20'd0;
        }

        // U-type (20-bit immediate in upper bits)
        if ( instr_name inside{ LUI, AUIPC}) {
            imm[11:0] == 12'd0;
        }

        // JAL (20-bit signed immediate, LSB always 0)
        if ( instr_name == JAL) {
            imm[0] == 1'b0;
            imm[31:21] == 11'd0;
        }

        // Branch instructions (12-bit signed immediate, LSB always 0)
        if (instr_name inside { BEQ, BNE, BLT, BGE}) {
            imm[0] == 1'b0;
            imm[31:13] == 19'd0;
        }
    }

    constraint opcode_encoding {
        if( instr_name inside { ADD, SUB, AND, OR, XOR, SLL, SRL, SRA}) {
            opcode == 7'b0110011;
        }
        if( instr_name inside { ADDI, ANDI, ORI, XORI, SLLI, SRLI, SRAI}) {
            opcode == 7'b0010011;
        }
        if( instr_name inside { LW}) {
            opcode == 7'b0000011;
        }
        if( instr_name inside { SW}) {
            opcode == 7'b0100011;
        }
        if( instr_name inside { BEQ, BNE, BLT, BGE}) {
            opcode == 7'b1100011;
        }
        if( instr_name inside { LUI}) {
            opcode == 7'b0110111;
        }
        if( instr_name inside { AUIPC}) {
            opcode == 7'b0010111;
        }
        if( instr_name inside { JAL}) {
            opcode == 7'b1101111;
        }
        if( instr_name inside { JALR}) {
            opcode == 7'b1100111;
        }
    }

    // Constrain memory addresses to stay within valid range (0 to 16KB)
    // Memory has 4096 entries, so addresses should be 0 to 16383 (4096*4-1)
    constraint valid_mem_address {
        if(instr_name inside {LW, SW}) {
            // Limit immediate to keep address within bounds
            // Assuming rs1 registers are small, limit immediate to avoid overflow
            imm[11:0] < 12'd4096;  // Max immediate value to stay in range
        }
    }



endclass