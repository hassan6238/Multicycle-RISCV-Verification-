class rv_agent extends uvm_agent;
    `uvm_component_utils(rv_agent)

    rv_driver drv;
    rv_monitor mon;
    rv_seqr seqr;
    virtual rv_inf vif;
    uvm_active_passive_enum active_passive;
    
    function new(string name , uvm_component parent);
        super.new(name , parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if(!uvm_config_db#(virtual rv_inf)::get(this,"", "rv_inf", vif))
            begin
                `uvm_fatal("Agent", "Failed to fetch Virtual interface")
            end

        uvm_config_db#(virtual rv_inf)::set(this, "drv", "rv_inf", vif);
        uvm_config_db#(virtual rv_inf)::set(this, "mon", "rv_inf", vif);

        if(!uvm_config_db#(uvm_active_passive_enum)::get(this,"", "active_agent", active_passive)) begin
            active_passive = UVM_ACTIVE;
        end

        if(active_passive == UVM_ACTIVE) begin
            seqr = rv_seqr::type_id::create("seqr", this);
            drv  = rv_driver::type_id::create("drv", this);
            uvm_config_db#(monitor_type_e)::set(this, "mon", "monitor_type", INPUT_MONITOR);

        end
        else begin
            uvm_config_db#(monitor_type_e)::set(this, "mon", "monitor_type", OUTPUT_MONITOR);
        end
        
        mon  = rv_monitor::type_id::create("mon", this);

    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        if(active_passive == UVM_ACTIVE) begin
            drv.seq_item_port.connect(seqr.seq_item_export);
        end
    endfunction
endclass