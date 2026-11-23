module AXIInterface #(
    // Width of data bus in bits
    parameter DATA_WIDTH = 32,
    // Width of address bus in bits
    parameter ADDR_WIDTH = 32,
    // Width of wstrb (width of data bus in words)
    parameter STRB_WIDTH = (DATA_WIDTH / 8),
    // Width of ID signal
    parameter ID_WIDTH   = 8
) (
    input clk,
    input reset_neg,

    // Control Interface Pins
    output                  o_start_transaction,
    output [ADDR_WIDTH-1:0] o_address,
    output                  o_write_enable,

    output                  o_write_last_word,
    output [STRB_WIDTH-1:0] o_write_valid,
    output [DATA_WIDTH-1:0] o_write_data,
    output [STRB_WIDTH-1:0] o_write_data_word_mask,
    input                   i_write_word_ready,

    output                  o_read_last_word,
    output                  o_read_ready,
    input  [DATA_WIDTH-1:0] i_read_data,
    input                   i_read_valid,

    input i_busy,

    /* verilator lint_off UNUSEDSIGNAL */
    // AXI Pins
    // write request channel
    input                   s_axi_awvalid,
    output                  s_axi_awready,
    input [   ID_WIDTH-1:0] s_axi_awid,
    input [ ADDR_WIDTH-1:0] s_axi_awaddr,
    input [            7:0] s_axi_awlen,  // length of the transaction in words
    input [            2:0] s_axi_awsize,  // number of bytes per transfer (1, 2, 4, 8, 16, 32, 64, 128)
    input [            1:0] s_axi_awburst,
    input                   s_axi_awlock,
    input [            3:0] s_axi_awcache,
    input [            2:0] s_axi_awprot,

    // write data channel
    input                   s_axi_wvalid,
    output                  s_axi_wready,
    input  [DATA_WIDTH-1:0] s_axi_wdata,
    input  [STRB_WIDTH-1:0] s_axi_wstrb,   // data strobe for bitmasking
    input                   s_axi_wlast,

    // write response channel
    output                s_axi_bvalid,
    input                 s_axi_bready,
    output [ID_WIDTH-1:0] s_axi_bid,
    output [         1:0] s_axi_bresp,

    // read request channel
    input                   s_axi_arvalid,
    output                  s_axi_arready,
    input  [  ID_WIDTH-1:0] s_axi_arid,
    input  [ADDR_WIDTH-1:0] s_axi_araddr,
    input  [           7:0] s_axi_arlen,
    input  [           2:0] s_axi_arsize,
    input  [           1:0] s_axi_arburst,
    input                   s_axi_arlock,
    input  [           3:0] s_axi_arcache,
    input  [           2:0] s_axi_arprot,

    // read data channel
    output                  s_axi_rvalid,
    input                   s_axi_rready,
    output [  ID_WIDTH-1:0] s_axi_rid,
    output [DATA_WIDTH-1:0] s_axi_rdata,
    output [           1:0] s_axi_rresp,
    output                  s_axi_rlast
    /* verilator lint_on UNUSEDSIGNAL */
);

    AXIWriteRequest #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .ID_WIDTH  (ID_WIDTH)
    ) AXIWriteRequestInstance (
        .i_axi_awvalid(s_axi_awvalid),
        .o_axi_awready(s_axi_awready),
        .i_axi_awid(s_axi_awid),
        .i_axi_awaddr(s_axi_awaddr),
        .i_axi_awlen(s_axi_awlen),
        .i_axi_awsize(s_axi_awsize),
        .i_axi_awburst(s_axi_awburst),
        .i_axi_awlock(s_axi_awlock),
        .i_axi_awcache(s_axi_awcache),
        .i_axi_awprot(s_axi_awprot)
    );


    AXIWriteData #(
        .DATA_WIDTH(DATA_WIDTH),
        .STRB_WIDTH(STRB_WIDTH)
    ) AXIWriteDataInstance (
        .i_axi_wvalid(s_axi_wvalid),
        .o_axi_wready(s_axi_wready),
        .i_axi_wdata (s_axi_wdata),
        .i_axi_wstrb (s_axi_wstrb),
        .i_axi_wlast (s_axi_wlast)
    );


    AXIWriteResponse #(
        .ID_WIDTH(ID_WIDTH)
    ) AXIWriteResponseInstance (
        .o_axi_bvalid(s_axi_bvalid),
        .i_axi_bready(s_axi_bready),
        .o_axi_bid(s_axi_bid),
        .o_axi_bresp(s_axi_bresp)
    );


    AXIReadRequest #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .ID_WIDTH  (ID_WIDTH)
    ) AXIReadRequestInstance (
        .i_axi_arvalid(s_axi_arvalid),
        .o_axi_arready(s_axi_arready),
        .i_axi_arid(s_axi_arid),
        .i_axi_araddr(s_axi_araddr),
        .i_axi_arlen(s_axi_arlen),
        .i_axi_arsize(s_axi_arsize),
        .i_axi_arburst(s_axi_arburst),
        .i_axi_arlock(s_axi_arlock),
        .i_axi_arcache(s_axi_arcache),
        .i_axi_arprot(s_axi_arprot)
    );


    AXIReadData #(
        .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH  (ID_WIDTH)
    ) AXIReadDataInstance (
        .o_axi_rvalid(s_axi_rvalid),
        .i_axi_rready(s_axi_rready),
        .o_axi_rid(s_axi_rid),
        .o_axi_rdata(s_axi_rdata),
        .o_axi_rresp(s_axi_rresp),
        .o_axi_rlast(s_axi_rlast)
    );


endmodule
