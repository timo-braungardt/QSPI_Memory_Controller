module AXIReadData #(
    // Width of data bus in bits
    parameter DATA_WIDTH = 32,
    // Width of ID signal
    parameter ID_WIDTH = 8
) (
    input clk,
    input reset_neg,

    output                  o_axi_rvalid,
    input                   i_axi_rready,
    output [  ID_WIDTH-1:0] o_axi_rid,
    output [DATA_WIDTH-1:0] o_axi_rdata,
    output [           1:0] o_axi_rresp,
    output                  o_axi_rlast
);

    always @(*) begin

    end


    always @(posedge clk) begin
        if (!reset_neg) begin
            
        end else begin
            
        end
    end

endmodule
