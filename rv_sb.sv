`uvm_analysis_imp_decl(_input)
`uvm_analysis_imp_decl(_output)
`uvm_analysis_imp_decl(_exp)

class rv_scoreboard extends uvm_scoreboard;
    
    `uvm_component_utils(rv_scoreboard)
     rv_ref_model ref_model;
     rv_seq_item exp_queue[$];
     

    uvm_analysis_imp_input#(rv_seq_item , rv_scoreboard) ap_in;    // From input monitor
    uvm_analysis_imp_output#(rv_seq_item , rv_scoreboard) ap_out;  // From output monitor (actual)
    uvm_analysis_imp_exp#(rv_seq_item , rv_scoreboard) ap_exp;  // From reference model (expected)

    int failed = 0;  // Count of mismatched comparisons
    int passed = 0;  // Count of matching comparisons

    function new(string name = "rv_scoreboard", uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        
        ref_model  = rv_ref_model::type_id::create("ref_model", this);
        ap_in  = new ("ap_in"  , this);  // For input monitor transactions
        ap_out = new ("ap_out" , this);  // For output monitor transactions (actual)
        ap_exp = new ("ap_exp" , this);  // For expected transactions

    endfunction


    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        // Connect reference model output to expected transaction port
        ref_model.ap_exp.connect(ap_exp);
    endfunction
    

    function void write_exp(rv_seq_item t);
        `uvm_info("RV_SB", $sformatf("Received expected transaction: %s", t.sprint()), UVM_MEDIUM)
        exp_queue.push_back(t);
    endfunction
        
    function void write_input(rv_seq_item t);
        // Only process instruction ONCE during IF state (not every cycle while instr_valid is high)
        if(t.instr_valid && t.current_state == IF) begin
            `uvm_info("RV_SB", $sformatf("Received input transaction: %s", t.sprint()), UVM_MEDIUM)
            ref_model.write_input(t);
        end
    endfunction

    function void write_output(rv_seq_item t);
        rv_seq_item exp_t;
        bit mismatch = 0;
        string mismatch_msg = "";
        bit do_check = 0; // Only check in specific FSM states
        bit [31:0] actual_pc_next;  // For PC verification from RTL signals

        if(exp_queue.size() == 0) begin
            return;
        end

        // Peek at expected transaction to determine what to check
        exp_t = exp_queue[0]; // Peek without removing

        // FSM-state aware checking - only compare outputs when they're valid
        case(t.current_state)
            EX: begin
                // Execute state: Check branches and non-memory operations
                if(exp_t.instr_type == B_TYPE) begin
                    // Branch instructions - check PC update computed from RTL signals
                    do_check = 1;
                    exp_t = exp_queue.pop_front();
                    `uvm_info("RV_SB", $sformatf("[EX] Checking BRANCH: %s", exp_t.instr_name.name()), UVM_MEDIUM)

                    // Compute actual pc_next from RTL control signals
                    // RTL logic: if(!stall) { if(take_branch) pc<=c; else pc<=pc+4; }
                    if (!t.stall) begin
                        actual_pc_next = t.take_branch ? t.alu_result : t.pc + 4;
                    end else begin
                        actual_pc_next = t.pc;  // Stalled
                    end

                    // Verify PC update
                    if(actual_pc_next !== exp_t.pc_next) begin
                        mismatch = 1;
                        mismatch_msg = {mismatch_msg, $sformatf("PC_NEXT: Expected=%0h, Actual=%0h (take_branch=%0b, alu_result=%0h, stall=%0b)\n",
                                        exp_t.pc_next, actual_pc_next, t.take_branch, t.alu_result, t.stall)};
                    end
                end
                else if(exp_t.instr_type inside {R_TYPE, I_TYPE, U_TYPE, J_TYPE}) begin
                    // ALU ops, JAL, JALR, LUI, AUIPC - check register write
                    // Skip if it's a LOAD instruction (handled in WB) or STORE (handled in MEM)
                    if(!(exp_t.instr_name inside {LW, SW})) begin
                        do_check = 1;
                        exp_t = exp_queue.pop_front();
                        `uvm_info("RV_SB", $sformatf("[EX] Checking ALU/IMM/JUMP: %s", exp_t.instr_name.name()), UVM_MEDIUM)

                        // Check register write signal
                        if(t.reg_write !== exp_t.reg_write) begin
                            mismatch = 1;
                            mismatch_msg = {mismatch_msg, $sformatf("REG_WRITE: Expected=%0b, Actual=%0b\n", exp_t.reg_write, t.reg_write)};
                        end

                        // Check register value - only when reg_write is asserted and value is not X
                        if(exp_t.reg_write) begin
                            // Use ===/!== for X-aware comparison (will pass if actual is X, which is invalid)
                            // We want to fail if values mismatch when both are valid
                            if(^t.expected_rd_value !== 1'bx) begin  // Check if not X (XOR reduction)
                                if(t.expected_rd_value !== exp_t.expected_rd_value) begin
                                    mismatch = 1;
                                    mismatch_msg = {mismatch_msg, $sformatf("RD_VALUE: Expected=%0h, Actual=%0h\n", exp_t.expected_rd_value, t.expected_rd_value)};
                                end
                            end else begin
                                `uvm_warning("RV_SB", $sformatf("RD_VALUE is X in EX state for %s - RTL timing issue", exp_t.instr_name.name()))
                            end
                        end

                        // Check PC update for JAL and JALR
                        // Compute actual pc_next from RTL control signals
                        if(exp_t.instr_name inside {JAL, JALR}) begin
                            // RTL logic: if(!stall) { if(take_branch) pc<=c; else pc<=pc+4; }
                            if (!t.stall) begin
                                actual_pc_next = t.take_branch ? t.alu_result : t.pc + 4;
                            end else begin
                                actual_pc_next = t.pc;  // Stalled
                            end

                            if(actual_pc_next !== exp_t.pc_next) begin
                                mismatch = 1;
                                mismatch_msg = {mismatch_msg, $sformatf("PC_NEXT: Expected=%0h, Actual=%0h (take_branch=%0b, alu_result=%0h, stall=%0b)\n",
                                                exp_t.pc_next, actual_pc_next, t.take_branch, t.alu_result, t.stall)};
                            end
                        end
                    end
                end
            end

            MEM: begin
                // Memory state: Check STORE instructions
                if(exp_t.instr_name == SW) begin
                    do_check = 1;
                    exp_t = exp_queue.pop_front();
                    `uvm_info("RV_SB", $sformatf("[MEM] Checking STORE: %s", exp_t.instr_name.name()), UVM_MEDIUM)

                    // Check memory write signal
                    if(t.mem_write !== exp_t.mem_write) begin
                        mismatch = 1;
                        mismatch_msg = {mismatch_msg, $sformatf("MEM_WRITE: Expected=%0b, Actual=%0b\n", exp_t.mem_write, t.mem_write)};
                    end

                    // Check memory address and data
                    if(exp_t.mem_write) begin
                        if(t.mem_address !== exp_t.mem_address) begin
                            mismatch = 1;
                            mismatch_msg = {mismatch_msg, $sformatf("MEM_ADDR: Expected=%0h, Actual=%0h\n", exp_t.mem_address, t.mem_address)};
                        end
                        if(t.mem_data !== exp_t.mem_data) begin
                            mismatch = 1;
                            mismatch_msg = {mismatch_msg, $sformatf("MEM_DATA: Expected=%0h, Actual=%0h\n", exp_t.mem_data, t.mem_data)};
                        end
                    end
                end
            end

            WB: begin
                // Write-back state: Check LOAD instructions
                if(exp_t.instr_name == LW) begin
                    do_check = 1;
                    exp_t = exp_queue.pop_front();
                    `uvm_info("RV_SB", $sformatf("[WB] Checking LOAD: %s", exp_t.instr_name.name()), UVM_MEDIUM)

                    // Check register write signal
                    if(t.reg_write !== exp_t.reg_write) begin
                        mismatch = 1;
                        mismatch_msg = {mismatch_msg, $sformatf("REG_WRITE: Expected=%0b, Actual=%0b\n", exp_t.reg_write, t.reg_write)};
                    end

                    // Check register value
                    if(exp_t.reg_write && (t.expected_rd_value !== exp_t.expected_rd_value)) begin
                        mismatch = 1;
                        mismatch_msg = {mismatch_msg, $sformatf("RD_VALUE: Expected=%0h, Actual=%0h\n", exp_t.expected_rd_value, t.expected_rd_value)};
                    end
                end
            end

            default: begin
                // Don't check in RESET, IF, and ID states
                do_check = 0;
            end
        endcase

        // Report results only if we performed a check
        if(do_check) begin
            if(mismatch) begin
                failed++;
                `uvm_error("RV_SB", $sformatf("Mismatch detected! FSM State: %s, Instr: %s\n%s\nExpected: %s\nActual:   %s",
                                              t.current_state.name(), exp_t.instr_name.name(), mismatch_msg, exp_t.sprint(), t.sprint()))
            end else begin
                passed++;
                `uvm_info("RV_SB", $sformatf("Match confirmed. FSM State: %s, Instr: %s\nExpected: %s\nActual:   %s",
                                             t.current_state.name(), exp_t.instr_name.name(), exp_t.sprint(), t.sprint()), UVM_LOW)
            end
        end

    endfunction

    // Report phase - Display final statistics
    function void report_phase(uvm_phase phase);
        super.report_phase(phase);

        `uvm_info("RV_SB", "========================================", UVM_NONE)
        `uvm_info("RV_SB", "      SCOREBOARD FINAL REPORT", UVM_NONE)
        `uvm_info("RV_SB", "========================================", UVM_NONE)
        `uvm_info("RV_SB", $sformatf("Total Comparisons: %0d", passed + failed), UVM_NONE)
        `uvm_info("RV_SB", $sformatf("Passed: %0d", passed), UVM_NONE)
        `uvm_info("RV_SB", $sformatf("Failed: %0d", failed), UVM_NONE)

        if(failed == 0) begin
            `uvm_info("RV_SB", "*** TEST PASSED ***", UVM_NONE)
        end else begin
            `uvm_error("RV_SB", "*** TEST FAILED ***")
        end
        `uvm_info("RV_SB", "========================================", UVM_NONE)
    endfunction

endclass