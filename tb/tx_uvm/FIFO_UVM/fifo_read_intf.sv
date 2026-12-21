interface fifo_read_intf #(parameter DATA_WIDTH = 8);

    // Read clock domain
    logic rclk;
    logic rrst_n;
    logic r_en;
    
    // Data interface
    logic [DATA_WIDTH-1:0] data_out;

    // Status flags
    logic empty;

    clocking read_drv_clk_blck @(posedge rclk); //re-nba , after active region
        output #0 rrst_n;
        output #0 r_en;
        output #0 data_out;
        output #0 empty;
    endclocking 

    clocking read_monitor_clk_blck @(posedge rclk); //pre-poned of current time slot
        input   rrst_n;
        input   r_en;
        input   data_out;
        input   empty;
    endclocking 
endinterface