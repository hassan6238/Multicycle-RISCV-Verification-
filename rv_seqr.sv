class rv_seqr extends uvm_sequencer#(rv_seq_item);
    `uvm_component_utils(rv_seqr)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

endclass