module fifo_top ();

    import uvm_pkg::*;
    import fifo_param_pkg::*;
    import fifo_pack::*;

    fifo_write_intf#(DATA_WIDTH) write_intf();
    fifo_read_intf#(DATA_WIDTH) read_intf();
    
    //===========instantiate DUT and connect to intf
    asynchronous_fifo #(.DEPTH(DEPTH), .DATA_WIDTH (DATA_WIDTH)) dut
    (
        .wclk     (write_intf.wclk),
        .wrst_n   (write_intf.wrst_n),
        .w_en     (write_intf.w_en),
        .data_in  (write_intf.data_in),
        .full     (write_intf.full),

        .rclk     (read_intf.rclk),
        .rrst_n   (read_intf.rrst_n),
        .r_en     (read_intf.r_en),
        .data_out (read_intf.data_out),
        .empty    (read_intf.empty)
    );

    //============create clk 


    initial begin
        //============push interfaces
        uvm_config_db#(write_vif_type)::set(null, "uvm_test_top", "wr_vif", write_intf);
        uvm_config_db#(read_vif_type)::set(null, "uvm_test_top", "read_vif", read_intf);

        
        run_test();
    end


endmodule