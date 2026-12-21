class fifo_write_agent extends uvm_agent;
`uvm_component_utils(fifo_write_agent)
    function new(string name = "fifo_write_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //======================class variables==============================

    //agent components
    fifo_write_driver write_driver;
    fifo_write_monitor write_monitor;
    fifo_write_sequencer write_sequencer;
    //typedef vif (for parameterized specialization)
    write_vif_type write_vif;
    //tlm port
    uvm_analysis_port #(fifo_write_seq_item) w_agent_ap;

    //================================BUILD PHASE===================
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        //==============create class instances================
        write_driver = fifo_write_driver::type_id::create("write_driver", this);
        write_monitor = fifo_write_monitor::type_id::create("write_monitor", this);
        write_sequencer = fifo_write_sequencer::type_id::create("write_sequencer", this);


        //=====================================config DB===============================
        //========get write interface only
        if (!uvm_config_db#(write_vif_type)::get(this, "", "wr_vif", write_vif))
            `uvm_fatal(get_type_name(), "Failed to get write_vif from uvm_config_db")

        //===================send 
        //set it to the env(1 heirachal step below)
        uvm_config_db#(write_vif_type)::set(this, "write_driver", "wr_vif", write_vif);
        uvm_config_db#(write_vif_type)::set(this, "write_monitor", "wr_vif", write_vif);

        //========================TLM=============================
        //instantiate port
        w_agent_ap = new("w_agent_ap" , this);
    endfunction



    //================================Connect PHASE===================
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        //driver w/sequencer
        write_driver.seq_item_port.connect(write_sequencer.seq_item_export);
        //monitor w/agent
        write_monitor.w_monitor_ap.connect(w_agent_ap);

    endfunction



    //================================Run PHASE===================
    task run_phase(uvm_phase phase);
        super.run_phase(phase);
        
    endtask

endclass //fifo_write_agent extends uvm_agent