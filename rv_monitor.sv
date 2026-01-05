class rv_monitor extends uvm_monitor;
    
    uvm_analysis_port#(rv_seq_item) ap;
    monitor_type_e mon_type = INPUT_MONITOR;
    virtual rv_inf vif;
    
    `uvm_component_utils_begin(rv_monitor)
        `uvm_field_enum(monitor_type_e, mon_type, UVM_ALL_ON)
    `uvm_component_utils_end
    
    function new(string name = "rv_monitor", uvm_component parent);
        super.new(name,parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ap=new("monitor_ap",this);

        if(!uvm_config_db#(virtual rv_inf)::get(this,"","rv_inf", vif))
            begin
                `uvm_fatal("Monitor", "Failed to fetch Virtual interface")
            end

        if(!uvm_config_db#(monitor_type_e)::get(this,"","monitor_type", mon_type)) begin
            `uvm_info("Monitor", "Defaulting monitor type to INPUT_MONITOR", UVM_MEDIUM)
        end
    endfunction

    task run_phase(uvm_phase phase);
        rv_seq_item seq;
        forever begin
            @(posedge vif.clk);
            seq = rv_seq_item::type_id::create("seq_item", this);
            if(mon_type == INPUT_MONITOR) begin
                // Sample input signals
                seq.instr       = vif.instr;
                seq.pc          = vif.pc;
                seq.instr_valid = vif.instr_valid;

                // Sample decoded instruction fields (needed by reference model)
                seq.instr_type  = vif.instr_type;
                seq.instr_name  = vif.instr_name;
                seq.rs1         = vif.rs1;
                seq.rs2         = vif.rs2;
                seq.rd          = vif.rd;
                seq.funct3      = vif.func3;
                seq.funct7      = vif.func7;
                seq.opcode      = vif.opcode;
                seq.imm         = vif.imm;

                // Sample FSM state (to check if in IF state before processing)
                seq.current_state = vif.current_state;

            end
            else if(mon_type == OUTPUT_MONITOR) begin
                // Sample output signals  - NO logic, just monitor raw signals
                seq.expected_rd_value= vif.rd_value;
                seq.mem_address      = vif.mem_address;
                seq.mem_data         = vif.mem_data;
                seq.mem_read         = vif.mem_read;
                seq.mem_write        = vif.mem_write;
                seq.reg_write        = vif.reg_write;

                // Sample FSM state signals
                seq.current_state    = vif.current_state;
                seq.next_state       = vif.next_state;

                // Sample control signals from RTL
                seq.branch           = vif.branch;
                seq.result_mux       = vif.result_mux;
                seq.branch_op        = vif.branch_op;
                seq.alu_src_a        = vif.alu_src_a;
                seq.alu_src_b        = vif.alu_src_b;
                seq.alu_op           = vif.alu_op;
                seq.stall            = vif.stall;

                // Sample PC and PC update signals (scoreboard will compute pc_next from these)
                seq.pc               = vif.pc;           // Current PC
                seq.take_branch      = vif.take_branch;  // Branch decision
                seq.alu_result       = vif.c;            // ALU output (target address)
                // NOTE: pc_next NOT sampled here - computed in scoreboard
            end
            ap.write(seq);
        end
    endtask
endclass