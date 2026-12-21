module slicer (
    input logic rst_n,
    input logic data_in,
    input logic clk,

    output logic out,
);

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        out<=1'b0;
    end
    else begin
        out<=data_in;
    end
end

endmodule