class rv_v_seq extends uvm_sequence#(rv_seq_item);
    `uvm_object_utils(rv_v_seq)
    `uvm_declare_p_sequencer(rv_v_seqr)

    function new(string name = "rv_v_seq");
        super.new(name);
    endfunction

    task body();
        // ====================================================================
        // SELECT WHICH TEST SEQUENCE TO RUN
        // Uncomment ONE of the following sequences:
        // ====================================================================

        // Option 1: Comprehensive test - Runs ALL test sequences (RECOMMENDED)
        begin
            rv_comprehensive_seq seq;
            seq = rv_comprehensive_seq::type_id::create("seq");
            seq.start(p_sequencer.seqr);
        end

        // Option 2: Base random test - 100 random instructions
        // begin
        //     rv_seq seq;
        //     seq = rv_seq::type_id::create("seq");
        //     seq.start(p_sequencer.seqr);
        // end

        //Option 3: R-Type only - Tests ADD, SUB, AND, OR, XOR, SLL, SRL, SRA
        // begin
        //     rv_r_type_seq seq;
        //     seq = rv_r_type_seq::type_id::create("seq");
        //     seq.start(p_sequencer.seqr);
        // end

        // Option 4: I-Type ALU only - Tests ADDI, ANDI, ORI, XORI, SLLI, SRLI, SRAI
        // begin
        //     rv_i_type_alu_seq seq;
        //     seq = rv_i_type_alu_seq::type_id::create("seq");
        //     seq.start(p_sequencer.seqr);
        // end

        // Option 5: Branch only - Tests BEQ, BNE, BLT, BGE
        // begin
        //     rv_branch_seq seq;
        //     seq = rv_branch_seq::type_id::create("seq");
        //     seq.start(p_sequencer.seqr);
        // end

        // Option 6: Memory only - Tests LW, SW
        // begin
        //     rv_memory_seq seq;
        //     seq = rv_memory_seq::type_id::create("seq");
        //     seq.start(p_sequencer.seqr);
        // end

        // Option 7: Jump only - Tests JAL, JALR
        // begin
        //     rv_jump_seq seq;
        //     seq = rv_jump_seq::type_id::create("seq");
        //     seq.start(p_sequencer.seqr);
        // end

        // Option 8: U-Type only - Tests LUI, AUIPC
        // begin
        //     rv_u_type_seq seq;
        //     seq = rv_u_type_seq::type_id::create("seq");
        //     seq.start(p_sequencer.seqr);
        // end

        // Option 9: Directed test - 5 instances of each instruction systematically
        // begin
        //     rv_directed_seq seq;
        //     seq = rv_directed_seq::type_id::create("seq");
        //     seq.start(p_sequencer.seqr);
        // end

        // ====================================================================
        // CUSTOM SEQUENCE: Run multiple sequences back-to-back
        // ====================================================================
        // Uncomment this section to create your own custom test flow:

        // begin
        //     rv_u_type_seq u_seq;
        //     rv_branch_seq b_seq;
        //     rv_memory_seq m_seq;
        //
        //     u_seq = rv_u_type_seq::type_id::create("u_seq");
        //     u_seq.start(p_sequencer.seqr);
        //
        //     b_seq = rv_branch_seq::type_id::create("b_seq");
        //     b_seq.start(p_sequencer.seqr);
        //
        //     m_seq = rv_memory_seq::type_id::create("m_seq");
        //     m_seq.start(p_sequencer.seqr);
        // end

    endtask

endclass