class fifo_test extends uvm_test;
`uvm_component_utils(fifo_test)
    function new(string name ="fifo_test" , uvm_component parent = null);
        super.new(name, parent);
    endfunction //new()



    //=============class variables=================
    fifo_env env;
    write_vif_type write_vif;
    read_vif_type read_vif;
    //=======sequences


    //================================BUILD PHASE===================
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        //==============create env instances
        env = fifo_env::type_id::create("env" , this);
        //============create sequences

        

        //=====================================config DB===============================
        //========get both interfaces
        if (!uvm_config_db#(write_vif_type)::get(this, "", "wr_vif", write_vif))
            `uvm_fatal(get_type_name(), "Failed to get write_vif from uvm_config_db")

        if (!uvm_config_db#(read_vif_type)::get(this, "", "read_vif", read_vif))
            `uvm_fatal(get_type_name(), "Failed to get read_vif from uvm_config_db")

        //===================send 
        //set it to the env(1 heirachal step below)
        //take care : the 2nd arg should be instace name "env" not class name "fifo_env"
        //instance name is the name you pass the function "::type_id::create(instance_name, parent class)"
        uvm_config_db#(write_vif_type)::set(this, "env", "wr_vif", write_vif);
        uvm_config_db#(read_vif_type)::set(this, "env", "read_vif", read_vif);
    endfunction


    //================================Connect PHASE===================
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        
    endfunction
    //================================Run PHASE===================
    task run_phase(uvm_phase phase);
        super.run_phase(phase);
        
    endtask
endclass //fifo_test extends uvm_test