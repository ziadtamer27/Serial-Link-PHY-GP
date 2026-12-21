class fifo_read_monitor extends uvm_monitor;
`uvm_component_utils(fifo_read_monitor)
    function new(string name = "fifo_read_monitor", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //======================class variables==============================
    read_vif_type read_vif;

    uvm_analysis_port #(fifo_read_seq_item) r_monitor_ap;


    //================================BUILD PHASE===================
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        //=====================================config DB===============================
        //========get read interface only
        if (!uvm_config_db#(read_vif_type)::get(this, "", "read_vif", read_vif))
            `uvm_fatal(get_type_name(), "Failed to get read_vif from uvm_config_db")

        //=======================TLM============================
        //port intitalization
        r_monitor_ap = new("r_monitor_ap", this);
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