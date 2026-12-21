class fifo_write_subscriber extends uvm_subscriber#(fifo_write_seq_item);
`uvm_component_utils(fifo_write_subscriber)
    function new(string name = "fifo_write_subscriber", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //=============class variables=================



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


    function void write(fifo_write_seq_item t);
    endfunction


endclass //fifo_write_subscriber extends uvm_subscriber#(fifo_write_seq_item)