class fifo_write_sequencer extends uvm_sequencer #(fifo_write_seq_item);
`uvm_component_utils(fifo_write_sequencer)
    function new(string name = "fifo_write_sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction //new()


    //================================BUILD PHASE===================
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

    endfunction
    //================================Connect PHASE===================

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        
    endfunction
    //================================Run PHASE===================

    task run_phase(uvm_phase phase);
        super.run_phase(phase);
        
    endtask
endclass //fifo_write_sequencer extends uvm_sequencer #(fifo_seq_item)