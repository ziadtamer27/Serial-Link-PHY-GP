module slicer_top(
    input logic rst_n,
    input logic clk0,
    input logic clk90,
    input logic clk180,
    input logic clk270,
    input real D_plus,
    input real D_minus,

    output logic P_even,
    output logic D_even,
    output logic P_odd,
    output logic D_odd,
    output logic sample_valid

);

    logic data_in;
    logic initialized;

//Delay validity for 2 cycles to make sure that all outputs are valid
always @(posedge clk0 or negedge rst_n) begin
    if (!rst_n) begin
        initialized  <= 1'b0;
        sample_valid <= 1'b0;
    end
    else begin
        initialized  <= 1'b1;
        sample_valid <= initialized;
    end
end


diff_receiver diff_receiver(.D_plus(D_plus),.D_minus(D_minus),.data(data_in));

slicer P_even_slicer (.data_in(data_in), .clk(clk0),   .rst_n(rst_n), .out(P_even));
slicer D_even_slicer (.data_in(data_in), .clk(clk90),  .rst_n(rst_n), .out(D_even));
slicer P_odd_slicer  (.data_in(data_in), .clk(clk180), .rst_n(rst_n), .out(P_odd) );
slicer D_odd_slicer  (.data_in(data_in), .clk(clk270), .rst_n(rst_n), .out(D_odd) );


endmodule