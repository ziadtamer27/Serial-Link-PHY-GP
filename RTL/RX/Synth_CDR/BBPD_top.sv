`timescale 1ps/1fs

module BBPD_top (

    input logic rst_n,

    input logic clk0,
    input logic clk90,
    input logic clk180,
    input logic clk270,

    input logic P_even,
    input logic D_even,
    input logic P_odd,
    input logic D_odd,

    input logic sample_valid,

    output logic Early_even,
    output logic Late_even,
    output logic signed [1:0] e_even,

    output logic Early_odd,
    output logic Late_odd,
    output logic signed [1:0] e_odd,

    output logic pair_valid
);

    BBPD BBPD_EVEN (
        .clk          (clk180),
        .rst_n        (rst_n),
        .D_prev       (D_odd),
        .P_sample     (P_even),
        .D_curr       (D_even),
        .sample_valid (sample_valid),
        .Early        (Early_even),
        .Late         (Late_even),
        .phase_error  (e_even)
    );

    BBPD BBPD_ODD (
        .clk          (clk0),
        .rst_n        (rst_n),
        .D_prev       (D_even),
        .P_sample     (P_odd),
        .D_curr       (D_odd),
        .sample_valid (sample_valid),
        .Early        (Early_odd),
        .Late         (Late_odd),
        .phase_error  (e_odd)
    );

    // Indicates that a complete BBPD decision pair is available for decimation block.
    always @(posedge clk0 or negedge rst_n) begin
        if (!rst_n)
            pair_valid <= 1'b0;
        else
            pair_valid <= sample_valid;
    end

endmodule