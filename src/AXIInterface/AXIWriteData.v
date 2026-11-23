module AXIWriteData #(
    // Width of data bus in bits
    parameter DATA_WIDTH = 32,
    // Width of wstrb (width of data bus in words)
    parameter STRB_WIDTH = (DATA_WIDTH / 8)
) (
    input clk,
    input reset_neg,

    input                   i_axi_wvalid,
    output                  o_axi_wready,
    input  [DATA_WIDTH-1:0] i_axi_wdata,
    input  [STRB_WIDTH-1:0] i_axi_wstrb,   // data strobe for bitmasking
    input                   i_axi_wlast
);

    always @(*) begin

    end


    always @(posedge clk) begin
        if (!reset_neg) begin
            
        end else begin
            
        end
    end

endmodule
