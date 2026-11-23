module AXIWriteRequest #(
    // Width of address bus in bits
    parameter ADDR_WIDTH = 32,
    // Width of ID signal
    parameter ID_WIDTH   = 8
) (
    input clk,
    input reset_neg,

    output o_write_id,
    output o_write_address,
    output o_write_length,
    output o_write_size,

    input i_axi_awvalid,
    output o_axi_awready,
    input [ID_WIDTH-1:0] i_axi_awid,
    input [ADDR_WIDTH-1:0] i_axi_awaddr,
    input [7:0] i_axi_awlen,  // length of the transaction in words
    input [2:0] i_axi_awsize,  // number of bytes per transfer (1, 2, 4, 8, 16, 32, 64, 128)
    input [1:0] i_axi_awburst,
    input i_axi_awlock,
    input [3:0] i_axi_awcache,
    input [2:0] i_axi_awprot
);

    reg [ADDR_WIDTH-1:0] id_reg;
    reg [ADDR_WIDTH-1:0] id_nxt;
    reg [ADDR_WIDTH-1:0] address_reg;
    reg [ADDR_WIDTH-1:0] address_nxt;
    reg [ADDR_WIDTH-1:0] length_reg;
    reg [ADDR_WIDTH-1:0] length_nxt;
    reg [ADDR_WIDTH-1:0] size_reg;
    reg [ADDR_WIDTH-1:0] size_nxt;

    assign o_write_id = id_reg;
    assign o_write_address = address_reg;
    assign o_write_length = length_reg;
    assign o_write_size = size_reg;


    always @(*) begin
        id_nxt = id_reg;
        address_nxt = address_reg;
        length_nxt = length_reg;
        size_nxt = size_reg;

        if (i_axi_awvalid && o_axi_awready) begin
            id_nxt = i_axi_awid;
            address_nxt = i_axi_awaddr;
            length_nxt = i_axi_awlen;
            size_nxt = i_axi_awsize;
        end
    end


    always @(posedge clk) begin
        if (!reset_neg) begin
            id_reg      <= 0;
            address_reg <= 0;
            length_reg  <= 0;
            size_reg    <= 0;
        end else begin
            id_reg      <= id_nxt;
            address_reg <= address_nxt;
            length_reg  <= length_nxt;
            size_reg    <= size_nxt;
        end
    end

endmodule
