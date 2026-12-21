class fifo_env extends uvm_env;
`uvm_component_utils(fifo_env)

    function new(string name = "fifo_env", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //=============class variables=================
    fifo_read_agent  read_agent;
    fifo_write_agent write_agent;
    fifo_read_subscriber  read_subscriber;
    fifo_write_subscriber write_subscriber;
    fifo_scoreboard scoreboard;
    //vif
    write_vif_type write_vif;
    read_vif_type read_vif;


    //================================BUILD PHASE===================
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        //==============create class instances================
        read_agent  = fifo_read_agent::type_id::create("read_agent", this);
        write_agent = fifo_write_agent::type_id::create("write_agent", this);
        read_subscriber  = fifo_read_subscriber::type_id::create("read_subscriber", this);
        write_subscriber = fifo_write_subscriber::type_id::create("write_subscriber", this);
        scoreboard = fifo_scoreboard::type_id::create("scoreboard", this);


        //=====================================config DB===============================
        //========get both interfaces
        if (!uvm_config_db#(write_vif_type)::get(this, "", "wr_vif", write_vif))
            `uvm_fatal(get_type_name(), "Failed to get write_vif from uvm_config_db")

        if (!uvm_config_db#(read_vif_type)::get(this, "", "read_vif", read_vif))
            `uvm_fatal(get_type_name(), "Failed to get read_vif from uvm_config_db")

        //===================send 
        //set it to the env(1 heirachal step below)
        uvm_config_db#(write_vif_type)::set(this, "write_agent", "wr_vif", write_vif);
        uvm_config_db#(read_vif_type)::set(this, "read_agent", "read_vif", read_vif);
    endfunction


    //================================Connect PHASE===================
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        //======================TLM
        //scoreboard
        read_agent.r_agent_ap.connect(scoreboard.read_a_imp);
        write_agent.w_agent_ap.connect(scoreboard.write_a_imp);

        //subcriber
        read_agent.r_agent_ap.connect(read_subscriber.analysis_export);
        write_agent.w_agent_ap.connect(write_subscriber.analysis_export);


    endfunction
    //================================Run PHASE===================
    task run_phase(uvm_phase phase);
        super.run_phase(phase);
        
    endtask
endclass //fifo_env extends uvm_env