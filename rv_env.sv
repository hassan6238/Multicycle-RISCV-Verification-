class rv_env extends uvm_env;
    
    `uvm_component_utils(rv_env)
    
    rv_agent act_agent;
    rv_agent pas_agent;
    rv_v_seqr p_sequencer;
    rv_scoreboard scoreboard;
    virtual rv_inf vif;
    
    function new(string name , uvm_component parent);
        super.new(name , parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if(!(uvm_config_db#(virtual rv_inf)::get(this,"", "rv_inf", vif))) begin
            `uvm_fatal("Env", "Failed to fetch Virtual interface")
        end
        uvm_config_db#(virtual rv_inf)::set(this, "act_agent", "rv_inf", vif);
        uvm_config_db#(virtual rv_inf)::set(this, "pas_agent", "rv_inf", vif);
        uvm_config_db#(uvm_active_passive_enum)::set(this, "act_agent", "active_agent", UVM_ACTIVE);
        uvm_config_db#(uvm_active_passive_enum)::set(this, "pas_agent", "active_agent", UVM_PASSIVE);
        act_agent = rv_agent::type_id::create("act_agent", this);
        pas_agent = rv_agent::type_id::create("pas_agent", this);
        scoreboard = rv_scoreboard::type_id::create("scoreboard", this);
        p_sequencer = rv_v_seqr::type_id::create("p_sequencer", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        p_sequencer.seqr = act_agent.seqr;
        pas_agent.mon.ap.connect(scoreboard.ap_out);
        act_agent.mon.ap.connect(scoreboard.ap_in);
    endfunction
        
endclass