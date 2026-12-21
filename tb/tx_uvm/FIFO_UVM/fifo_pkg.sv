package fifo_pack;

    import uvm_pkg::*;
    import fifo_param_pkg::*;
    `include "uvm_macros.svh"

    //create typedef of the paramterized interfaces to ensure no runtime mismatch occurs
    typedef virtual interface fifo_write_intf#(DATA_WIDTH) write_vif_type;
    typedef virtual interface fifo_read_intf#(DATA_WIDTH) read_vif_type;

    //to allow scoreboard to recieve from 2 different analysis ports, we need to make
    `uvm_analysis_imp_decl(_rd)
    `uvm_analysis_imp_decl(_wr)

 
    //sequence item
    `include "env/w_agent/fifo_write_seq_item.svh"
    `include "env/r_agent/fifo_read_seq_item.svh"
    
    //sequences 



    //read agent  
    `include "env/r_agent/fifo_read_sequencer.svh"
    `include "env/r_agent/fifo_read_driver.svh"
    `include "env/r_agent/fifo_read_monitor.svh"
    `include "env/r_agent/fifo_read_agent.svh"


    //write agent 
    `include "env/w_agent/fifo_write_sequencer.svh"
    `include "env/w_agent/fifo_write_driver.svh"
    `include "env/w_agent/fifo_write_monitor.svh"
    `include "env/w_agent/fifo_write_agent.svh"

    //env 
    `include "env/fifo_scoreboard.svh"
    `include "env/fifo_read_subscriber.svh"
    `include "env/fifo_write_subscriber.svh"
    `include "env/fifo_env.svh"

    //test 
    `include "fifo_test.svh"
endpackage