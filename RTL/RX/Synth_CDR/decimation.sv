module decimation (
    input logic CLK90,
    input logic rst_n,

    input logic signed [1:0] e_even,
    input logic signed [1:0] e_odd,

    input logic pair_valid,

    output logic signed [2:0] decimated_error,
    output logic dec_valid
);

    logic [1:0] cycle;

    logic signed [2:0] pair_sum;
    logic signed [3:0] group_sum;
    logic signed [3:0] completed_sum;

    logic signed [1:0] vote1;
    logic signed [1:0] current_vote;

    // Sum of the two incoming BBPD decisions
    assign pair_sum = e_even + e_odd;

    // Sum of four BBPD decisions
    assign completed_sum = group_sum + pair_sum;

    // Voting logic
    always @(*) begin
        if (completed_sum < 4'sd0)
            current_vote = -2'sd1;
        else if (completed_sum > 4'sd0)
            current_vote = 2'sd1;
        else
            current_vote = 2'sd0;
    end

    always @(posedge CLK90 or negedge rst_n) begin

        if (!rst_n) begin
            cycle           <= 2'd0;
            group_sum       <= 4'sd0;
            vote1           <= 2'sd0;
            decimated_error <= 3'sd0;
            dec_valid       <= 1'b0;
        end
        else begin

            dec_valid <= 1'b0;

            if (pair_valid) begin

                case (cycle)

                    2'd0: begin
                        // First pair of group 1
                        group_sum <= pair_sum;
                        cycle     <= 2'd1;
                    end

                    2'd1: begin
                        // Complete group 1 and save its vote
                        vote1 <= current_vote;
                        cycle <= 2'd2;
                    end

                    2'd2: begin
                        // First pair of group 2
                        group_sum <= pair_sum;
                        cycle     <= 2'd3;
                    end

                    2'd3: begin
                        // Complete group 2 and add both votes
                        decimated_error <= vote1 + current_vote;
                        dec_valid       <= 1'b1;
                        cycle           <= 2'd0;
                    end

                endcase
            end
        end
    end
endmodule