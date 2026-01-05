class rv_ref_model extends uvm_component;
    
    `uvm_component_utils(rv_ref_model)

    uvm_analysis_port#(rv_seq_item) ap_exp;  // Output port for expected transactions

    bit [31:0] ref_model_reg [31:0];
    bit [31:0] ref_model_mem [4095:0];  // Increased to 4096 entries (16KB)

    function new(string name = "rv_ref_model", uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ap_exp = new("ap_exp", this); // Create output analysis port

        // Initialize register file (x0 = 0, others = 0)
        for(int i = 0; i < 32; i++) begin
            ref_model_reg[i] = 32'h0;
        end

        // Initialize memory to zero
        for(int i = 0; i < 4096; i++) begin
            ref_model_mem[i] = 32'h0;
        end
    endfunction

    // Function to process input transactions and generate expected output
    function void write_input(rv_seq_item t);

        rv_seq_item exp_t;
        bit [31:0] imm_extended;  // Properly sign-extended immediate

        exp_t = rv_seq_item::type_id::create("exp_t");

        // Sign-extend immediate based on instruction type (matches RTL extend module)
        case(t.instr_type)
            I_TYPE: imm_extended = {{20{t.imm[11]}}, t.imm[11:0]};  // 12-bit sign-extended
            S_TYPE: imm_extended = {{20{t.imm[11]}}, t.imm[11:5], t.imm[4:0]};  // 12-bit sign-extended
            B_TYPE: imm_extended = {{19{t.imm[12]}}, t.imm[12], t.imm[11], t.imm[10:5], t.imm[4:1], 1'b0};  // 13-bit sign-extended
            U_TYPE: imm_extended = {t.imm[31:12], 12'b0};  // Upper 20 bits
            J_TYPE: imm_extended = {{11{t.imm[20]}}, t.imm[20], t.imm[19:12], t.imm[11], t.imm[10:1], 1'b0};  // 21-bit sign-extended
            default: imm_extended = 32'b0;
        endcase

        if(t.instr_type == R_TYPE && t.rd != 0) begin
          `uvm_info("RV_REF_MODEL", $sformatf("Processing R-Type instruction: %s", t.sprint()), UVM_MEDIUM)
        case(t.instr_name)
              ADD: ref_model_reg[t.rd] = ref_model_reg[t.rs1] + ref_model_reg[t.rs2];
              SUB: ref_model_reg[t.rd] = ref_model_reg[t.rs1] - ref_model_reg[t.rs2];
              AND: ref_model_reg[t.rd] = ref_model_reg[t.rs1] & ref_model_reg[t.rs2];
              OR : ref_model_reg[t.rd] = ref_model_reg[t.rs1] | ref_model_reg[t.rs2];
              XOR: ref_model_reg[t.rd] = ref_model_reg[t.rs1] ^ ref_model_reg[t.rs2];
              SLL: ref_model_reg[t.rd] = ref_model_reg[t.rs1] << ref_model_reg[t.rs2][4:0];
              SRL: ref_model_reg[t.rd] = $unsigned(ref_model_reg[t.rs1]) >> ref_model_reg[t.rs2][4:0];
              SRA: ref_model_reg[t.rd] = $signed(ref_model_reg[t.rs1]) >>> ref_model_reg[t.rs2][4:0];
        endcase
            exp_t.pc_next = t.pc + 4;
            exp_t.reg_write = 1'b1;
            exp_t.expected_rd_value = ref_model_reg[t.rd];
        end
        else if(t.instr_type == I_TYPE && t.rd != 0) begin
        `uvm_info("RV_REF_MODEL", $sformatf("Processing I-Type instruction: %s", t.sprint()), UVM_MEDIUM)
        case(t.instr_name)
              ADDI:  ref_model_reg[t.rd] = ref_model_reg[t.rs1] + imm_extended;
              ANDI:  ref_model_reg[t.rd] = ref_model_reg[t.rs1] & imm_extended;
              ORI :  ref_model_reg[t.rd] = ref_model_reg[t.rs1] | imm_extended;
              XORI:  ref_model_reg[t.rd] = ref_model_reg[t.rs1] ^ imm_extended;
              SLLI:  ref_model_reg[t.rd] = ref_model_reg[t.rs1] << imm_extended[4:0];
              SRLI:  ref_model_reg[t.rd] = $unsigned(ref_model_reg[t.rs1]) >> imm_extended[4:0];
              SRAI:  ref_model_reg[t.rd] = $signed(ref_model_reg[t.rs1]) >>> imm_extended[4:0];
              LW:    begin
                       bit [31:0] addr = ref_model_reg[t.rs1] + imm_extended;
                       ref_model_reg[t.rd] = ref_model_mem[addr >> 2];
                     end
              JALR:  ref_model_reg[t.rd] = t.pc + 4;

            endcase
            exp_t.pc_next = (t.instr_name == JALR) ? (ref_model_reg[t.rs1] + imm_extended) : t.pc + 4;
            exp_t.reg_write = 1'b1;
            exp_t.expected_rd_value = ref_model_reg[t.rd];
            exp_t.mem_read = (t.instr_name inside {LW}) ? 1'b1 : 1'b0;
            exp_t.mem_write = 1'b0;
            end
        else if(t.instr_type == U_TYPE && t.rd != 0) begin
        case(t.instr_name)
              LUI:   ref_model_reg[t.rd] = imm_extended;
              AUIPC: ref_model_reg[t.rd] = t.pc + imm_extended;
        endcase
        exp_t.pc_next = t.pc + 4;
        exp_t.reg_write = 1'b1;
        exp_t.expected_rd_value = ref_model_reg[t.rd];
        exp_t.mem_read = 1'b0;
        exp_t.mem_write = 1'b0;
        end
        else if(t.instr_type == S_TYPE) begin
        case(t.instr_name)
                SW: begin
                      bit [31:0] addr = ref_model_reg[t.rs1] + imm_extended;
                      ref_model_mem[addr >> 2] = ref_model_reg[t.rs2];
                    end
        endcase
        exp_t.pc_next = t.pc + 4;
        exp_t.reg_write = 1'b0;
        exp_t.mem_address = ref_model_reg[t.rs1] + imm_extended;
        exp_t.mem_data = ref_model_reg[t.rs2];
        exp_t.mem_write = 1'b1;
        exp_t.mem_read = 1'b0;
        end
        else if (t.instr_type == B_TYPE) begin
        case(t.instr_name)
                BEQ:  if(ref_model_reg[t.rs1] == ref_model_reg[t.rs2]) exp_t.pc_next = t.pc + imm_extended ; else exp_t.pc_next = t.pc + 4;
                BNE:  if(ref_model_reg[t.rs1] != ref_model_reg[t.rs2])  exp_t.pc_next = t.pc + imm_extended ; else exp_t.pc_next = t.pc + 4;
                BLT:  if($signed(ref_model_reg[t.rs1]) < $signed(ref_model_reg[t.rs2])) exp_t.pc_next = t.pc + imm_extended ; else exp_t.pc_next = t.pc + 4;
                BGE:  if($signed(ref_model_reg[t.rs1]) >= $signed(ref_model_reg[t.rs2])) exp_t.pc_next = t.pc + imm_extended ; else exp_t.pc_next = t.pc + 4;
        endcase
        exp_t.reg_write = 1'b0;
        exp_t.mem_read = 1'b0;
        exp_t.mem_write = 1'b0;
        end
        else if (t.instr_type == J_TYPE && t.rd != 0) begin
        case(t.instr_name)
                JAL: begin exp_t.pc_next = t.pc + imm_extended;
                           ref_model_reg[t.rd] = t.pc + 4;
                    end
        endcase
        exp_t.reg_write = 1'b1;
        exp_t.expected_rd_value = ref_model_reg[t.rd];
        exp_t.mem_read = 1'b0;
        exp_t.mem_write = 1'b0;
        end

        // Copy instruction information to expected transaction
        exp_t.instr_type = t.instr_type;
        exp_t.instr_name = t.instr_name;
        exp_t.instr = t.instr;
        exp_t.pc = t.pc;

        // Prepare expected transaction
        ap_exp.write(exp_t);

        `uvm_info("RV_REF_MODEL", $sformatf("Processed input: %s, Generated expected: %s", t.sprint(), exp_t.sprint()), UVM_MEDIUM)
    endfunction

endclass