class rv_test extends uvm_test;
    `uvm_component_utils(rv_test)
    rv_env m_env;
    rv_v_seq m_seq;
    virtual rv_inf vif;

    function new(string name = "rv_test", uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        
        super.build_phase(phase);
        if(!uvm_config_db#(virtual rv_inf)::get(this, "", "rv_inf", vif))
            begin
                `uvm_fatal("Test", "Failed to fetch Virtual interface")
            end
        uvm_config_db#(virtual rv_inf)::set(this, "m_env", "rv_inf", vif);
        m_env   = rv_env::type_id::create("m_env", this);
        m_seq   = rv_v_seq::type_id::create("m_seq");
    endfunction

    task run_phase(uvm_phase phase);
        phase.raise_objection(this);
        m_seq.start(m_env.p_sequencer);
        phase.drop_objection(this);
    endtask

endclass