class fifo_read_agent extends uvm_agent;
`uvm_component_utils(fifo_read_agent)
    function new(string name = "fifo_read_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //======================class variables==============================

    //agent components
    fifo_read_driver read_driver;
    fifo_read_monitor read_monitor;
    fifo_read_sequencer read_sequencer;
    //typedef vif (for parameterized specialization)
    read_vif_type read_vif;
    //tlm port
    uvm_analysis_port #(fifo_read_seq_item) r_agent_ap;


    //================================BUILD PHASE===================
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        //==============create class instances================
        read_driver = fifo_read_driver::type_id::create("read_driver", this);
        read_monitor = fifo_read_monitor::type_id::create("read_monitor", this);
        read_sequencer = fifo_read_sequencer::type_id::create("read_sequencer", this);

        //=====================================config DB===============================
        //========get  read interface only
        if (!uvm_config_db#(read_vif_type)::get(this, "", "read_vif", read_vif))
            `uvm_fatal(get_type_name(), "Failed to get read_vif from uvm_config_db")

        //===================send 
        //set it to the env(1 heirachal step below)
        uvm_config_db#(read_vif_type)::set(this, "read_driver", "read_vif", read_vif);
        uvm_config_db#(read_vif_type)::set(this, "read_monitor", "read_vif", read_vif);

        //========================TLM=============================
        //instantiate port
        r_agent_ap = new("r_agent_ap" , this);
    endfunction




    //================================Connect PHASE===================
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        //driver w/sequencer
        read_driver.seq_item_port.connect(read_sequencer.seq_item_export);
        //monitor w/agent
        read_monitor.r_monitor_ap.connect(r_agent_ap);
    endfunction


    //================================Run PHASE===================
    task run_phase(uvm_phase phase);
        super.run_phase(phase);
        
    endtask

endclass //fifo_read_agent extends uvm_agent