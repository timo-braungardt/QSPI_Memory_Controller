```plantuml
@startuml

class AXIInterface {
input clk
input reset_neg
.. Control Interface Pins ..
output o_start_transaction
output [ADDR_WIDTH-1:0] o_address
output o_Write_enable

output o_Write_last_word
output o_Write_valid
output [DATA_WIDTH-1:0] o_Write_data
output [STRB_WIDTH-1:0] o_Write_data_word_mask
input i_Write_word_ready

output o_read_last_word
output o_read_ready
input [DATA_WIDTH-1:0] i_read_data
input i_read_valid

input i_busy
== AXI ==
.. Write Request Channel..
input s_axi_awvalid
output s_axi_awready
input [ ID_WIDTH-1:0] s_axi_awid
input [ ADDR_WIDTH-1:0] s_axi_awaddr
input [7:0] s_axi_awlen
input [2:0] s_axi_awsize
input [1:0] s_axi_awburst
input s_axi_awlock
input [3:0] s_axi_awcache
input [2:0] s_axi_awprot

.. Write Data Channel..
input s_axi_wvalid
output s_axi_wready
input [DATA_WIDTH-1:0] s_axi_wdata
input [STRB_WIDTH-1:0] s_axi_wstrb
input s_axi_wlast

.. Write Response Channel..
output s_axi_bvalid
input s_axi_bready
output [ID_WIDTH-1:0] s_axi_bid
output [ 1:0] s_axi_bresp

.. Read Request Channel..
input s_axi_arvalid
output s_axi_arready
input [ID_WIDTH-1:0] s_axi_arid
input [ADDR_WIDTH-1:0] s_axi_araddr
input [ 7:0] s_axi_arlen
input [ 2:0] s_axi_arsize
input [ 1:0] s_axi_arburst
input s_axi_arlock
input [ 3:0] s_axi_arcache
input [ 2:0] s_axi_arprot

.. Read Data Channel..
output s_axi_rvalid
input s_axi_rready
output [ID_WIDTH-1:0] s_axi_rid
output [DATA_WIDTH-1:0] s_axi_rdata
output [ 1:0] s_axi_rresp
output s_axi_rlast

}

@enduml
```