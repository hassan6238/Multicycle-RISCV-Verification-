// Compilation file list for RV32I UVM Testbench
// Usage: <simulator> -f compile.f

// Timescale
+timescale+1ns/1ps

// Include UVM library
// For Questa/ModelSim: -uvmhome $UVM_HOME
// For VCS: -ntb_opts uvm-1.2
// For Xcelium: -uvm

// RTL Design (DUT)
top.sv

// Interface
rv_inf.sv

// UVM Package (contains all UVM components)
rv_pkg.sv

// Top-level Testbench
rv_uvm_tb.sv
