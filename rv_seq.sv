// ============================================================================
// Base Random Sequence - Tests all instructions randomly
// ============================================================================
class rv_seq extends uvm_sequence#(rv_seq_item);
    `uvm_object_utils(rv_seq)

    function new(string name = "rv_seq");
        super.new(name);
    endfunction

    task body();
        rv_seq_item req1;

        `uvm_info("RV_SEQ", "Starting Base Random Sequence - 100 random instructions", UVM_LOW);
        repeat (100) begin
            req1 = rv_seq_item::type_id::create("req1");
            start_item(req1);
            if(!req1.randomize()) begin
                `uvm_error("RV_SEQ", "Failed to randomize rv_seq_item")
            end
            finish_item(req1);
        end
        `uvm_info("RV_SEQ", "Completed Base Random Sequence", UVM_LOW);
    endtask
endclass

// ============================================================================
// R-Type Sequence - Tests all R-type arithmetic and logical instructions
// ============================================================================
class rv_r_type_seq extends uvm_sequence#(rv_seq_item);
    `uvm_object_utils(rv_r_type_seq)

    function new(string name = "rv_r_type_seq");
        super.new(name);
    endfunction

    task body();
        rv_seq_item req;

        `uvm_info("RV_R_TYPE_SEQ", "Starting R-Type Instruction Sequence", UVM_LOW);
        repeat (50) begin
            req = rv_seq_item::type_id::create("req");
            start_item(req);
            if(!req.randomize() with {
                instr_type == R_TYPE;
                instr_name inside {ADD, SUB, AND, OR, XOR, SLL, SRL, SRA};
            }) begin
                `uvm_error("RV_R_TYPE_SEQ", "Failed to randomize R-type instruction")
            end
            finish_item(req);
        end
        `uvm_info("RV_R_TYPE_SEQ", "Completed R-Type Instruction Sequence", UVM_LOW);
    endtask
endclass

// ============================================================================
// I-Type ALU Sequence - Tests all I-type immediate arithmetic instructions
// ============================================================================
class rv_i_type_alu_seq extends uvm_sequence#(rv_seq_item);
    `uvm_object_utils(rv_i_type_alu_seq)

    function new(string name = "rv_i_type_alu_seq");
        super.new(name);
    endfunction

    task body();
        rv_seq_item req;

        `uvm_info("RV_I_ALU_SEQ", "Starting I-Type ALU Instruction Sequence", UVM_LOW);
        repeat (50) begin
            req = rv_seq_item::type_id::create("req");
            start_item(req);
            if(!req.randomize() with {
                instr_type == I_TYPE;
                instr_name inside {ADDI, ANDI, ORI, XORI, SLLI, SRLI, SRAI};
            }) begin
                `uvm_error("RV_I_ALU_SEQ", "Failed to randomize I-type ALU instruction")
            end
            finish_item(req);
        end
        `uvm_info("RV_I_ALU_SEQ", "Completed I-Type ALU Instruction Sequence", UVM_LOW);
    endtask
endclass

// ============================================================================
// Branch Sequence - Tests all branch instructions
// ============================================================================
class rv_branch_seq extends uvm_sequence#(rv_seq_item);
    `uvm_object_utils(rv_branch_seq)

    function new(string name = "rv_branch_seq");
        super.new(name);
    endfunction

    task body();
        rv_seq_item req;

        `uvm_info("RV_BRANCH_SEQ", "Starting Branch Instruction Sequence", UVM_LOW);
        repeat (50) begin
            req = rv_seq_item::type_id::create("req");
            start_item(req);
            if(!req.randomize() with {
                instr_type == B_TYPE;
                instr_name inside {BEQ, BNE, BLT, BGE};
            }) begin
                `uvm_error("RV_BRANCH_SEQ", "Failed to randomize branch instruction")
            end
            finish_item(req);
        end
        `uvm_info("RV_BRANCH_SEQ", "Completed Branch Instruction Sequence", UVM_LOW);
    endtask
endclass

// ============================================================================
// Memory Sequence - Tests load and store instructions
// ============================================================================
class rv_memory_seq extends uvm_sequence#(rv_seq_item);
    `uvm_object_utils(rv_memory_seq)

    function new(string name = "rv_memory_seq");
        super.new(name);
    endfunction

    task body();
        rv_seq_item req;

        `uvm_info("RV_MEM_SEQ", "Starting Memory (Load/Store) Instruction Sequence", UVM_LOW);
        repeat (50) begin
            req = rv_seq_item::type_id::create("req");
            start_item(req);
            if(!req.randomize() with {
                instr_name inside {LW, SW};
            }) begin
                `uvm_error("RV_MEM_SEQ", "Failed to randomize memory instruction")
            end
            finish_item(req);
        end
        `uvm_info("RV_MEM_SEQ", "Completed Memory Instruction Sequence", UVM_LOW);
    endtask
endclass

// ============================================================================
// Jump Sequence - Tests JAL and JALR instructions
// ============================================================================
class rv_jump_seq extends uvm_sequence#(rv_seq_item);
    `uvm_object_utils(rv_jump_seq)

    function new(string name = "rv_jump_seq");
        super.new(name);
    endfunction

    task body();
        rv_seq_item req;

        `uvm_info("RV_JUMP_SEQ", "Starting Jump Instruction Sequence", UVM_LOW);
        repeat (30) begin
            req = rv_seq_item::type_id::create("req");
            start_item(req);
            if(!req.randomize() with {
                instr_name inside {JAL, JALR};
            }) begin
                `uvm_error("RV_JUMP_SEQ", "Failed to randomize jump instruction")
            end
            finish_item(req);
        end
        `uvm_info("RV_JUMP_SEQ", "Completed Jump Instruction Sequence", UVM_LOW);
    endtask
endclass

// ============================================================================
// U-Type Sequence - Tests LUI and AUIPC instructions
// ============================================================================
class rv_u_type_seq extends uvm_sequence#(rv_seq_item);
    `uvm_object_utils(rv_u_type_seq)

    function new(string name = "rv_u_type_seq");
        super.new(name);
    endfunction

    task body();
        rv_seq_item req;

        `uvm_info("RV_U_TYPE_SEQ", "Starting U-Type Instruction Sequence", UVM_LOW);
        repeat (30) begin
            req = rv_seq_item::type_id::create("req");
            start_item(req);
            if(!req.randomize() with {
                instr_type == U_TYPE;
                instr_name inside {LUI, AUIPC};
            }) begin
                `uvm_error("RV_U_TYPE_SEQ", "Failed to randomize U-type instruction")
            end
            finish_item(req);
        end
        `uvm_info("RV_U_TYPE_SEQ", "Completed U-Type Instruction Sequence", UVM_LOW);
    endtask
endclass

// ============================================================================
// Directed Sequence - Tests specific instruction in sequence
// ============================================================================
class rv_directed_seq extends uvm_sequence#(rv_seq_item);
    `uvm_object_utils(rv_directed_seq)

    function new(string name = "rv_directed_seq");
        super.new(name);
    endfunction

    task body();
        rv_seq_item req;

        `uvm_info("RV_DIRECTED_SEQ", "Starting Directed Test Sequence", UVM_LOW);

        // Test each instruction type systematically
        foreach_instr_name(ADD);
        foreach_instr_name(SUB);
        foreach_instr_name(AND);
        foreach_instr_name(OR);
        foreach_instr_name(XOR);
        foreach_instr_name(SLL);
        foreach_instr_name(SRL);
        foreach_instr_name(SRA);
        foreach_instr_name(ADDI);
        foreach_instr_name(ANDI);
        foreach_instr_name(ORI);
        foreach_instr_name(XORI);
        foreach_instr_name(SLLI);
        foreach_instr_name(SRLI);
        foreach_instr_name(SRAI);
        foreach_instr_name(LW);
        foreach_instr_name(SW);
        foreach_instr_name(BEQ);
        foreach_instr_name(BNE);
        foreach_instr_name(BLT);
        foreach_instr_name(BGE);
        foreach_instr_name(JAL);
        foreach_instr_name(JALR);
        foreach_instr_name(LUI);
        foreach_instr_name(AUIPC);

        `uvm_info("RV_DIRECTED_SEQ", "Completed Directed Test Sequence", UVM_LOW);
    endtask

    task foreach_instr_name(instr_name_e instr);
        rv_seq_item req;
        repeat(5) begin
            req = rv_seq_item::type_id::create("req");
            start_item(req);
            if(!req.randomize() with {instr_name == instr;}) begin
                `uvm_error("RV_DIRECTED_SEQ", $sformatf("Failed to randomize %s instruction", instr.name()))
            end
            finish_item(req);
        end
    endtask
endclass

// ============================================================================
// Comprehensive Sequence - Runs all specialized sequences
// ============================================================================
class rv_comprehensive_seq extends uvm_sequence#(rv_seq_item);
    `uvm_object_utils(rv_comprehensive_seq)

    function new(string name = "rv_comprehensive_seq");
        super.new(name);
    endfunction

    task body();
        rv_r_type_seq      r_seq;
        rv_i_type_alu_seq  i_seq;
        rv_branch_seq      b_seq;
        rv_memory_seq      m_seq;
        rv_jump_seq        j_seq;
        rv_u_type_seq      u_seq;
        rv_directed_seq    d_seq;
        rv_seq             rand_seq;

        `uvm_info("RV_COMP_SEQ", "========================================", UVM_NONE);
        `uvm_info("RV_COMP_SEQ", "Starting Comprehensive Test Sequence", UVM_NONE);
        `uvm_info("RV_COMP_SEQ", "========================================", UVM_NONE);

        // Run directed tests first
        d_seq = rv_directed_seq::type_id::create("d_seq");
        d_seq.start(m_sequencer);

        // Run specialized sequences
        r_seq = rv_r_type_seq::type_id::create("r_seq");
        r_seq.start(m_sequencer);

        i_seq = rv_i_type_alu_seq::type_id::create("i_seq");
        i_seq.start(m_sequencer);

        b_seq = rv_branch_seq::type_id::create("b_seq");
        b_seq.start(m_sequencer);

        m_seq = rv_memory_seq::type_id::create("m_seq");
        m_seq.start(m_sequencer);

        j_seq = rv_jump_seq::type_id::create("j_seq");
        j_seq.start(m_sequencer);

        u_seq = rv_u_type_seq::type_id::create("u_seq");
        u_seq.start(m_sequencer);

        // Run random tests
        rand_seq = rv_seq::type_id::create("rand_seq");
        rand_seq.start(m_sequencer);

        `uvm_info("RV_COMP_SEQ", "========================================", UVM_NONE);
        `uvm_info("RV_COMP_SEQ", "Comprehensive Test Sequence Completed", UVM_NONE);
        `uvm_info("RV_COMP_SEQ", "========================================", UVM_NONE);
    endtask
endclass