class rv_v_seqr extends uvm_sequencer#(rv_seq_item);
    `uvm_component_utils(rv_v_seqr)
    
    rv_seqr seqr;

    function new(string name = "rv_v_seqr", uvm_component parent);
        super.new(name, parent);
    endfunction

endclass