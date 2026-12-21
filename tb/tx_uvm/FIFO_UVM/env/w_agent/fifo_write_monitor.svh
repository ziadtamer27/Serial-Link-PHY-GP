class fifo_write_monitor extends uvm_monitor;
`uvm_component_utils(fifo_write_monitor)
    function new(string name = "fifo_write_monitor", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //======================class variables==============================
    write_vif_type write_vif;

    uvm_analysis_port #(fifo_write_seq_item) w_monitor_ap;


    //================================BUILD PHASE===================
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        //=====================================config DB===============================
        //========get write interface only
        if (!uvm_config_db#(write_vif_type)::get(this, "", "wr_vif", write_vif))
            `uvm_fatal(get_type_name(), "Failed to get write_vif from uvm_config_db")

        //=======================TLM============================
        //port intitalization
        w_monitor_ap = new("w_monitor_ap", this);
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