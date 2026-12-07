log -r /*;
add wave sim:/Octal_SPI_Controller_wrapper/Memory/top/PoweredUp
add wave sim:/Octal_SPI_Controller_wrapper/test_number;
add wave sim:/Octal_SPI_Controller_wrapper/data
add wave sim:/Octal_SPI_Controller_wrapper/data_strobe
add wave sim:/Octal_SPI_Controller_wrapper/bus_clock
add wave sim:/Octal_SPI_Controller_wrapper/chip_select_neg

add wave sim:/Octal_SPI_Controller_wrapper/clk
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/i_read_last_word
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/i_read_ready
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/o_read_data
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/o_read_valid
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/i_read_last_byte
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/i_read_ready
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/o_read_data
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/o_read_valid

add wave sim:/Octal_SPI_Controller_wrapper/clk
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/i_write_last_word
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/i_write_valid
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/i_write_data
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/o_write_ready
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/i_write_last_byte
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/i_write_valid
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/i_write_data
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/o_write_ready

add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/control_state_reg
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/transmitter_finish
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/state_reg
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/write_last_byte_reg_p2
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/is_transfer_even
add wave -position end  sim:/Octal_SPI_Controller_wrapper/Controller/SPI_Transmitter/count_reg

add wave -position end  sim:/Octal_SPI_Controller_wrapper/Memory/bottom/Data_in

run -all;
wave zoom full
