module AXIWriteResponse #(
    // Width of ID signal
    parameter ID_WIDTH = 8
) (
    input clk,
    input reset_neg,

    output                o_axi_bvalid,
    input                 i_axi_bready,
    output [ID_WIDTH-1:0] o_axi_bid,
    output [         1:0] o_axi_bresp
);

    always @(*) begin

    end


    always @(posedge clk) begin
        if (!reset_neg) begin
            
        end else begin
            
        end
    end
    
endmodule
