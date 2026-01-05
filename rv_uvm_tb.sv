// UVM Testbench for RISC-V Multi-cycle Processor
`timescale 1ns/1ps

module rv_uvm_tb;
    import uvm_pkg::*;
    `include "uvm_macros.svh"
    import rv_pkg::*;

    // Clock generation
    logic clk;
    logic reset;

    // Instantiate interface
    rv_inf vif(clk);

    // DUT signals
    logic [31:0] pc_debug, inst_debug, rd_debug, c_debug;

    // Instantiate DUT (top module)
    top dut(
        .clk(clk),
        .rst(reset),
        // Connect UVM-driven instructions
        .ext_instr(vif.instr),
        .ext_instr_valid(vif.instr_valid),
        // Debug outputs
        .pc_debug(pc_debug),
        .inst_debug(inst_debug),
        .rd_debug(rd_debug),
        .c_debug(c_debug)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;  // 10ns period (100MHz)
    end

    // Connect FSM state signals from DUT to interface
    // We use hierarchical references to access signals inside the DUT
    always_comb begin
        // Access FSM state from controller module
        vif.current_state_logic = dut.ctrl.current_state;
        vif.next_state_logic    = dut.ctrl.next_state;

        // Connect control signals from top-level wires
        vif.branch      = dut.branch;
        vif.result_mux  = dut.result_mux;
        vif.branch_op   = dut.branch_op;
        vif.alu_src_a   = dut.alu_src_a;
        vif.alu_src_b   = dut.alu_src_b;
        vif.alu_op      = dut.alu_op;
        vif.stall       = dut.stall;

        // Connect PC update related signals
        vif.take_branch = dut.take_branch;  // Branch decision
        vif.c           = dut.c;            // ALU output (target address)
    end

    // Connect output signals for monitoring
    // Testbench ONLY monitors - scoreboard decides what/when to check
    always_comb begin
        // Memory access signals
        vif.mem_address = dut.ex_mem_c;      // Address for memory access
        vif.mem_data    = dut.id_ex_rs2;     // Data to write to memory
        vif.mem_write   = dut.mem_write;     // Memory write enable

        // Register write signals
        vif.reg_write   = dut.reg_write;     // Register write enable
        vif.rd_value    = dut.rd;            // Monitor rd (may be X during early stages - scoreboard checks at correct FSM state)

        // PC signals
        vif.pc          = dut.pc;            // Current PC value
        // vif.pc_next is NOT connected - reference model computes expected value
    end

    // Connect reset
    assign reset = ~vif.reset_n;

    // Register interface with UVM config DB
    initial begin
        uvm_config_db#(virtual rv_inf)::set(null, "*", "rv_inf", vif);

        // Run the UVM test
        run_test("rv_test");
    end

    // Optional: Waveform dump
    initial begin
        $dumpfile("rv_uvm_tb.vcd");
        $dumpvars(0, rv_uvm_tb);
    end

    // Timeout watchdog
    initial begin
        #100000000; // 100ms timeout
        $display("ERROR: Simulation timeout!");
        $finish;
    end

endmodule
