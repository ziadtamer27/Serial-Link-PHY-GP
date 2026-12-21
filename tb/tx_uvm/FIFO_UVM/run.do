# ==========================================================
# run.do — QuestaSim / ModelSim compile & run script
# ==========================================================

# 1. Clean and create the work library
if {[file exists work]} {
    vdel -lib work -all
}
vlib work

# 2. Compile RTL + UVM testbench in dependency order
#    +incdir+. lets vlog resolve `include "env/..." paths
vlog -sv +incdir+. \
    ../../../RTL/tx/Asynch_FIFO.sv \
    fifo_param_pkg.sv \
    fifo_write_intf.sv \
    fifo_read_intf.sv \
    fifo_pkg.sv \
    fifo_top.sv

# 3. Launch simulation with full visibility and UVM test selection
vsim -voptargs=+acc work.fifo_top +UVM_TESTNAME=fifo_test +UVM_VERBOSITY=UVM_MEDIUM

# 4. Add waveforms automatically when running in GUI mode
if {![batch_mode]} {
    add wave -group "Write Interface" sim:/fifo_top/write_intf/*
    add wave -group "Read Interface"  sim:/fifo_top/read_intf/*
}

# 5. Run until UVM drops all objections
run -all