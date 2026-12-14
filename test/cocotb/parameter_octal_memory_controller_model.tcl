log -r /*;
add wave sim:/Octal_Memory_Controller_wrapper/clk;
add wave sim:/Octal_Memory_Controller_wrapper/reset_neg;
add wave sim:/Octal_Memory_Controller_wrapper/test_number
add wave sim:/Octal_Memory_Controller_wrapper/data_strobe;
add wave sim:/Octal_Memory_Controller_wrapper/data;
add wave sim:/Octal_Memory_Controller_wrapper/chip_select_neg;
add wave sim:/Octal_Memory_Controller_wrapper/bus_clock;
add wave sim:/Octal_Memory_Controller_wrapper/Controller/SPI_Controller/SPI_Transmitter/state_reg;
add wave sim:/Octal_Memory_Controller_wrapper/Memory/bottom/Dout;
add wave sim:/Octal_Memory_Controller_wrapper/Memory/bottom/PoweredUp

add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/s_axi_wvalid
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/s_axi_wready
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/s_axi_awvalid
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/s_axi_awready

add wave -position end  sim:/Octal_Memory_Controller_wrapper/s_axi_rlast
add wave -position end  sim:/Octal_Memory_Controller_wrapper/s_axi_rdata
add wave -position end  sim:/Octal_Memory_Controller_wrapper/s_axi_rvalid
add wave -position end  sim:/Octal_Memory_Controller_wrapper/s_axi_rready
add wave -position end  sim:/Octal_Memory_Controller_wrapper/s_axi_arvalid
add wave -position end  sim:/Octal_Memory_Controller_wrapper/s_axi_arready
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/AXI_Interface/AXIReadDataInstance/count_transfer_reg

add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/SPI_Controller/o_read_valid
add wave sim:/Octal_Memory_Controller_wrapper/Controller/SPI_Controller/o_read_data;
add wave -position end  sim:/Octal_Memory_Controller_wrapper/Controller/SPI_Controller/byte_index_reg

run -all;
wave zoom full
