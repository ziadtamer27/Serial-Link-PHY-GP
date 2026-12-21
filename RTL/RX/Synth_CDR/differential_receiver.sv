module diff_receiver(
    input real D_plus,
    input real D_minus,
    
  //  output real V_diff,
    output bit data
);

//assign V_diff = D_plus - D_minus;
assign data = (((D_plus - D_minus)) > 0) ? 1'b1 : 1'b0;

endmodule