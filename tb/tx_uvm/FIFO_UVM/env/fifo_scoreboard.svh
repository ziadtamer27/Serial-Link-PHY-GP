class fifo_scoreboard extends uvm_scoreboard;
`uvm_component_utils(fifo_scoreboard)
    function new(string name = "fifo_scoreboard", uvm_component parent = null);
        super.new(name, parent);
    endfunction //new()

    //=============class variables=================
    uvm_analysis_imp_rd #(fifo_read_seq_item, fifo_scoreboard) read_a_imp;
    uvm_analysis_imp_wr #(fifo_write_seq_item, fifo_scoreboard) write_a_imp;

    //================================BUILD PHASE===================
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        //create tlm instance
        read_a_imp   =    new("read_a_imp", this);
        write_a_imp  =    new("write_a_imp", this);  
    endfunction
    //================================Connect PHASE===================

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        
    endfunction
    //================================Run PHASE===================

    task run_phase(uvm_phase phase);
        super.run_phase(phase);
        
    endtask



    //================================ TLM WRITES ===========
    // Called automatically when write_monitor calls w_monitor_ap.write(tr)
    function void write_wr(fifo_write_seq_item t);

    endfunction

    // Called automatically when read_monitor calls r_monitor_ap.write(tr)
    function void write_rd(fifo_read_seq_item t);
    endfunction


endclass //fifo_scoreboard extends uvm_scoreboard