class fifo_read_driver extends uvm_driver#(fifo_read_seq_item);
    `uvm_component_utils(fifo_read_driver)

    function new(string name = "fifo_read_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //======================class variables==============================
    read_vif_type read_vif;


    //================================BUILD PHASE===================
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        //=====================================config DB===============================
        //========get read interface only
        if (!uvm_config_db#(read_vif_type)::get(this, "", "read_vif", read_vif))
            `uvm_fatal(get_type_name(), "Failed to get read_vif from uvm_config_db")
        
    endfunction
    //================================Connect PHASE===================

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        
    endfunction
    //================================Run PHASE===================

    task run_phase(uvm_phase phase);
        super.run_phase(phase);
        
    endtask

    
endclass