module AXIReadRequest #(
    // Width of address bus in bits
    parameter ADDR_WIDTH = 32,
    // Width of ID signal
    parameter ID_WIDTH = 8
) (
    input clk,
    input reset_neg,

    input                   i_axi_arvalid,
    output                  o_axi_arready,
    input  [  ID_WIDTH-1:0] i_axi_arid,
    input  [ADDR_WIDTH-1:0] i_axi_araddr,
    input  [           7:0] i_axi_arlen,
    input  [           2:0] i_axi_arsize,
    input  [           1:0] i_axi_arburst,
    input                   i_axi_arlock,
    input  [           3:0] i_axi_arcache,
    input  [           2:0] i_axi_arprot
);

    always @(*) begin

    end


    always @(posedge clk) begin
        if (!reset_neg) begin
            
        end else begin
            
        end
    end

endmodule
