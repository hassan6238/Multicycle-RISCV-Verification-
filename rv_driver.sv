class rv_driver extends uvm_driver#(rv_seq_item);

    `uvm_component_utils(rv_driver)
    virtual rv_inf vif;

    function new(string name ,  uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if(!uvm_config_db#(virtual rv_inf)::get(this, "", "rv_inf", vif)) begin
            `uvm_fatal("RV_DRV", "Virtual interface not found")
        end
    endfunction

        task reset_dut();
            `uvm_info("RV_DRV", "Resetting RV Driver", UVM_MEDIUM);
            vif.reset_n = 1'b0;
            vif.instr_valid = 1'b0;
            repeat(5) begin
            @(posedge vif.clk);
            end
            vif.reset_n = 1'b1;

            `uvm_info("RV_DRV", "Reset complete", UVM_MEDIUM);
        endtask

        task run_phase(uvm_phase phase);
            rv_seq_item req;

            reset_dut();
            
             @(posedge vif.clk);
             
            `uvm_info("RV_DRV", "Starting RV Driver", UVM_MEDIUM);
            
            forever begin
                seq_item_port.get_next_item(req);
                // Drive the signals to the DUT
                virtual_drive(req);

                seq_item_port.item_done();
            end
        endtask

        task virtual_drive(rv_seq_item req);
        bit[31:0] enc_instruction;
        enc_instruction = encode_instruction(req);

        // Wait for IF (Instruction Fetch) state
        wait(vif.current_state == IF);

        // Drive instruction IMMEDIATELY (before next clock edge)
        // so it's stable when the RTL samples on posedge clk
        // Using blocking assignments (=) for immediate update in testbench
        
        // Drive decoded fields for monitoring/debug
        vif.func3 = req.funct3;
        vif.func7 = req.funct7;
        vif.rd = req.rd;
        vif.rs1 = req.rs1;
        vif.rs2 = req.rs2;
        vif.opcode = req.opcode;
        vif.imm = req.imm;
        vif.instr_type = req.instr_type;
        vif.instr_name = req.instr_name;
        vif.instr = enc_instruction;
        vif.instr_valid = 1'b1;
        
        // Keep instruction and instr_valid stable for entire instruction execution
        // Wait for instruction to complete (FSM returns to IF state)
        @(posedge vif.clk);
        wait(vif.current_state != IF);       // Wait to leave IF
        wait(vif.current_state == IF);       // Wait for completion (back to IF)

        // Deassert instr_valid after instruction completes
        vif.instr_valid = 1'b0;
        endtask

        function bit[31:0] encode_instruction(rv_seq_item req);
            bit[31:0] instruction;
            
            case(req.instr_type)
                R_TYPE: begin
                    instruction = {req.funct7[6:0], req.rs2[4:0], req.rs1[4:0], req.funct3, req.rd[4:0], req.opcode[6:0]};
                end
                I_TYPE: begin
                    instruction = {req.imm[11:0], req.rs1[4:0], req.funct3, req.rd[4:0], req.opcode[6:0]};
                end
                S_TYPE: begin
                    instruction = {req.imm[11:5], req.rs2[4:0], req.rs1[4:0], req.funct3, req.imm[4:0], req.opcode[6:0]};
                end
                B_TYPE: begin
                    instruction = {req.imm[12], req.imm[10:5], req.rs2[4:0], req.rs1[4:0], req.funct3, req.imm[4:1], req.imm[11], req.opcode[6:0]};
                end
                U_TYPE: begin
                    instruction = {req.imm[31:12], req.rd[4:0], req.opcode[6:0]};
                end
                J_TYPE: begin
                    instruction = {req.imm[20], req.imm[10:1], req.imm[11], req.imm[19:12], req.rd[4:0], req.opcode[6:0]};
                end
                default: begin
                    instruction = 32'b0;
                end
            endcase
            return instruction;
        endfunction

endclass