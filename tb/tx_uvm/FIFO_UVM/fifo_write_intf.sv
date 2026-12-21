interface fifo_write_intf#(parameter DATA_WIDTH = 8);

    // Write clock domain
    logic wclk;
    logic wrst_n;
    logic w_en;

    // Data interface
    logic  [DATA_WIDTH-1:0] data_in;

    // Status flags
    logic full;

    clocking read_drv_clk_blck @(posedge wclk); //re-nba , after active region
        output #0 wrst_n;
        output #0 w_en;
        output #0 data_in;
        output #0 full;
    endclocking 

    clocking read_monitor_clk_blck @(posedge wclk); //pre-poned of current time slot
        input   wrst_n;
        input   w_en;
        input   data_in;
        input   full;
    endclocking 
endinterface

