// ==========================================
// 1. TWO-FLOP SYNCHRONIZER
// ==========================================

module synchronizer #(
    parameter WIDTH = 4
)(
    input clk,
    input rst_n,

    input      [WIDTH:0] d_in,
    output reg [WIDTH:0] d_out
);

    reg [WIDTH:0] q1;

    always @(posedge clk) begin
        if (!rst_n) begin
            q1    <= 0;
            d_out <= 0;
        end
        else begin
            q1    <= d_in;
            d_out <= q1;
        end
    end

endmodule


// ==========================================
// 2. WRITE POINTER HANDLER
// ==========================================

module wptr_handler #(
    parameter PTR_WIDTH = 4
)(
    input wclk,
    input wrst_n,
    input w_en,

    input [PTR_WIDTH:0] g_rptr_sync,

    output reg [PTR_WIDTH:0] b_wptr,
    output reg [PTR_WIDTH:0] g_wptr,

    output reg full
);

    wire [PTR_WIDTH:0] b_wptr_next;
    wire [PTR_WIDTH:0] g_wptr_next;

    wire wfull;

    // Calculate next binary write pointer
    assign b_wptr_next = b_wptr + (w_en & !full);

    // Binary to Gray conversion
    assign g_wptr_next = (b_wptr_next >> 1) ^ b_wptr_next;

    // Update write pointers
    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            b_wptr <= 0;
            g_wptr <= 0;
        end
        else begin
            b_wptr <= b_wptr_next;
            g_wptr <= g_wptr_next;
        end
    end

    // FULL detection
    assign wfull = (
        g_wptr_next == {
            ~g_rptr_sync[PTR_WIDTH:PTR_WIDTH-1],
             g_rptr_sync[PTR_WIDTH-2:0]
        }
    );

    // Registered FULL flag
    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n)
            full <= 1'b0;
        else
            full <= wfull;
    end

endmodule


// ==========================================
// 3. READ POINTER HANDLER
// ==========================================

module rptr_handler #(
    parameter PTR_WIDTH = 4
)(
    input rclk,
    input rrst_n,
    input r_en,

    input [PTR_WIDTH:0] g_wptr_sync,

    output reg [PTR_WIDTH:0] b_rptr,
    output reg [PTR_WIDTH:0] g_rptr,

    output reg empty
);

    wire [PTR_WIDTH:0] b_rptr_next;
    wire [PTR_WIDTH:0] g_rptr_next;

    wire rempty;

    // Calculate next binary read pointer
    assign b_rptr_next = b_rptr + (r_en & !empty);

    // Binary to Gray conversion
    assign g_rptr_next = (b_rptr_next >> 1) ^ b_rptr_next;

    // EMPTY detection
    assign rempty = (g_wptr_sync == g_rptr_next);

    // Update read pointers
    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n) begin
            b_rptr <= 0;
            g_rptr <= 0;
        end
        else begin
            b_rptr <= b_rptr_next;
            g_rptr <= g_rptr_next;
        end
    end

    // Registered EMPTY flag
    always @(posedge rclk or negedge rrst_n) begin
        if (!rrst_n)
            empty <= 1'b1;
        else
            empty <= rempty;
    end

endmodule


// ==========================================
// 4. FIFO MEMORY
// ==========================================

module fifo_mem #(
    parameter DEPTH      = 16,
    parameter DATA_WIDTH = 10,
    parameter PTR_WIDTH  = $clog2(DEPTH)
)(
    input wclk,
    input w_en,

    input rclk,
    input r_en,

    input [PTR_WIDTH:0] b_wptr,
    input [PTR_WIDTH:0] b_rptr,

    input [DATA_WIDTH-1:0] data_in,

    input full,
    input empty,

    output reg [DATA_WIDTH-1:0] data_out
);

    reg [DATA_WIDTH-1:0] fifo [0:DEPTH-1];

    // Write operation
    always @(posedge wclk) begin
        if (w_en & !full) begin
            fifo[b_wptr[PTR_WIDTH-1:0]] <= data_in;
        end
    end

    // Registered read operation
    always @(posedge rclk) begin
        if (r_en & !empty) begin
            data_out <= fifo[b_rptr[PTR_WIDTH-1:0]];
        end
    end

endmodule


// ==========================================
// 5. ASYNCHRONOUS FIFO TOP MODULE
// ==========================================

module asynchronous_fifo #(
    parameter DEPTH      = 16,
    parameter DATA_WIDTH = 10
)(
    // Write clock domain
    input wclk,
    input wrst_n,
    input w_en,

    // Read clock domain
    input rclk,
    input rrst_n,
    input r_en,

    // Data interface
    input  [DATA_WIDTH-1:0] data_in,
    output [DATA_WIDTH-1:0] data_out,

    // Status flags
    output full,
    output empty
);

    localparam PTR_WIDTH = $clog2(DEPTH);

    // ==========================================
    // INTERNAL SIGNALS
    // ==========================================

    // Synchronized Gray pointers
    wire [PTR_WIDTH:0] g_wptr_sync;
    wire [PTR_WIDTH:0] g_rptr_sync;

    // Binary pointers
    wire [PTR_WIDTH:0] b_wptr;
    wire [PTR_WIDTH:0] b_rptr;

    // Gray pointers
    wire [PTR_WIDTH:0] g_wptr;
    wire [PTR_WIDTH:0] g_rptr;

    // ==========================================
    // WRITE POINTER SYNCHRONIZATION
    // Write domain -> Read domain
    // ==========================================

    synchronizer #(
        .WIDTH(PTR_WIDTH)
    ) sync_wptr (
        .clk   (rclk),
        .rst_n (rrst_n),

        .d_in  (g_wptr),
        .d_out (g_wptr_sync)
    );

    // ==========================================
    // READ POINTER SYNCHRONIZATION
    // Read domain -> Write domain
    // ==========================================

    synchronizer #(
        .WIDTH(PTR_WIDTH)
    ) sync_rptr (
        .clk   (wclk),
        .rst_n (wrst_n),

        .d_in  (g_rptr),
        .d_out (g_rptr_sync)
    );

    // ==========================================
    // WRITE POINTER HANDLER
    // ==========================================

    wptr_handler #(
        .PTR_WIDTH(PTR_WIDTH)
    ) wptr_h (
        .wclk        (wclk),
        .wrst_n      (wrst_n),
        .w_en        (w_en),

        .g_rptr_sync (g_rptr_sync),

        .b_wptr      (b_wptr),
        .g_wptr      (g_wptr),

        .full        (full)
    );

    // ==========================================
    // READ POINTER HANDLER
    // ==========================================

    rptr_handler #(
        .PTR_WIDTH(PTR_WIDTH)
    ) rptr_h (
        .rclk        (rclk),
        .rrst_n      (rrst_n),
        .r_en        (r_en),

        .g_wptr_sync (g_wptr_sync),

        .b_rptr      (b_rptr),
        .g_rptr      (g_rptr),

        .empty       (empty)
    );

    // ==========================================
    // FIFO MEMORY
    // ==========================================

    fifo_mem #(
        .DEPTH      (DEPTH),
        .DATA_WIDTH (DATA_WIDTH),
        .PTR_WIDTH  (PTR_WIDTH)
    ) fifom (
        .wclk     (wclk),
        .w_en     (w_en),

        .rclk     (rclk),
        .r_en     (r_en),

        .b_wptr   (b_wptr),
        .b_rptr   (b_rptr),

        .data_in  (data_in),
        .data_out (data_out),

        .full     (full),
        .empty    (empty)
    );

endmodule