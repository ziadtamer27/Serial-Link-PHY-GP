module TX_Wrapper #(
    parameter int MAC_DATA_WIDTH = 8,
    localparam int ENCODE_DATA_WIDTH = 10,
    localparam int K_WIDTH = MAC_DATA_WIDTH / 8
)(
    // CLOCKS AND RESET
    input logic pclk,
    input logic bit_rate_clk,
    input logic rst_n,
    input logic rx_valid,
    input logic loopback_en,
    input logic [ENCODE_DATA_WIDTH-1:0]loopback_data,
    input logic recovered_cdr_clk,
    input logic loopback_rd_en, // just to control the read seperate from writ (fifo filling);

    // TRANSMITTER INPUTS
    input logic                  tx_valid,
    input logic [MAC_DATA_WIDTH-1:0] tx_data,
    input logic [K_WIDTH-1:0]    tx_data_k,

    // TRANSMITTER OUTPUTS
    output logic tx_p,
    output logic tx_n,

    // DEBUG / STATUS OUTPUTS
    output logic tx_serial_out,
    output logic tx_invalid_k,
    output logic tx_rd_positive,
    output logic tx_fifo_full,
    output logic tx_fifo_empty
);

    // ==========================================
    // CLOCK DIVIDER
    // ==========================================

    logic bit_rate_clk_div10;
    logic [3:0] div_counter;

    always_ff @(posedge bit_rate_clk or negedge rst_n) begin
        if (!rst_n) begin
            div_counter        <= 4'd0;
            bit_rate_clk_div10 <= 1'b0;
        end
        else begin
            if (div_counter == 4'd4) begin
                div_counter        <= 4'd0;
                bit_rate_clk_div10 <= ~bit_rate_clk_div10;
            end
            else begin
                div_counter <= div_counter + 1'b1;
            end
        end
    end

    // ==========================================
    // INTERNAL SIGNALS
    // ==========================================

    // Optional -> Encoder
    logic [7:0] encoder_data;
    logic       encoder_k;
    logic       encoder_valid;

    // Encoder -> Serializer
    logic [ENCODE_DATA_WIDTH-1:0] serializer_data;
    logic       serializer_valid;
    //asynchn FIFO 
    wire [ENCODE_DATA_WIDTH-1:0] mux_out,fifo_data_out;

    // Serializer output
    logic serial_data;

    // ==========================================
    // OPTIONAL WIDTH CONVERSION
    // ==========================================

    optional #(
        .DATA_WIDTH(MAC_DATA_WIDTH)
    ) optional_inst (
        .pclk       (pclk),
        .symbol_clk (bit_rate_clk_div10),
        .rst_n      (rst_n),
        .enable     (tx_valid),

        .tx_data    (tx_data),
        .tx_data_k  (tx_data_k),

        .data_out   (encoder_data),
        .k_out      (encoder_k),
        .valid_out  (encoder_valid)
    );

    // ==========================================
    // 8b/10b ENCODER
    // ==========================================

    encoder_8b10b_top u_encoder (
        .clk         (bit_rate_clk_div10),
        .rst_n       (rst_n),

        .in_valid    (encoder_valid),
        .in_data     (encoder_data),
        .in_is_k     (encoder_k),

        .out_valid   (serializer_valid),
        .out_data    (serializer_data),

        .invalid_k   (tx_invalid_k),
        .rd_positive (tx_rd_positive)
    );

    // ==========================================
    // LOOPBACK (Future implementation)
    // ==========================================

    logic synch_loopback_en;

        synchronizer #(
        .WIDTH(0)
    ) synchronize_loopback (
        .clk   (recovered_cdr_clk),
        .rst_n (rst_n),
        .d_in  (loopback_en),
        .d_out (synch_loopback_en)
    );


        asynchronous_fifo  #(.DEPTH(16),.DATA_WIDTH(10)) asynch_fifo (
        .wclk(recovered_cdr_clk), 
        .rclk(bit_rate_clk_div10), 
        
        .wrst_n(rst_n),
        .rrst_n(rst_n),

        .w_en(synch_loopback_en & rx_valid), 
        .r_en(loopback_en & loopback_rd_en),
        
        .data_in(loopback_data),
        .data_out(fifo_data_out),
        
        .full(tx_fifo_full), 
        .empty(tx_fifo_empty)
    );
    logic fifo_valid;
    logic valid;
   

    always_ff @(posedge bit_rate_clk_div10 or negedge rst_n) begin
        if (!rst_n)
            fifo_valid <= 1'b0;
        else
            fifo_valid <= loopback_rd_en && loopback_en && !tx_fifo_empty;
    end

    assign valid = (loopback_en)? fifo_valid:serializer_valid;
    assign mux_out = (loopback_en)? fifo_data_out:serializer_data;

    // ==========================================
    // PARALLEL-TO-SERIAL CONVERTER
    // ==========================================

    serializer u_serializer (
        .bit_rate_clk_div10 (bit_rate_clk_div10),
        .bit_rate_clk       (bit_rate_clk),
        .rst_n              (rst_n),

        .enable             (valid),
        .parallel_data      (mux_out),

        .serial_out         (serial_data)
    );

    // ==========================================
    // DIFFERENTIAL DRIVER
    // ==========================================

    assign tx_serial_out = serial_data;

    assign tx_p =  serial_data;
    assign tx_n = ~serial_data;

endmodule