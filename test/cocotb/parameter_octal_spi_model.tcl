log -r /*;
add wave sim:/Octal_SPI_wrapper/clk
add wave sim:/Octal_SPI_wrapper/Memory/top/PoweredUp
add wave sim:/Octal_SPI_wrapper/test_number;
add wave sim:/Octal_SPI_wrapper/Controller/state_reg

add wave sim:/Octal_SPI_wrapper/chip_select_neg
add wave sim:/Octal_SPI_wrapper/bus_clock
add wave sim:/Octal_SPI_wrapper/data
add wave sim:/Octal_SPI_wrapper/data_strobe

add wave sim:/Octal_SPI_wrapper/i_last
add wave -position end  sim:/Octal_SPI_wrapper/Controller/i_write_valid
add wave -position end  sim:/Octal_SPI_wrapper/Controller/i_write_data
add wave -position end  sim:/Octal_SPI_wrapper/Controller/i_write_data_byte_mask
add wave -position end  sim:/Octal_SPI_wrapper/Controller/o_write_ready

add wave -position end  sim:/Octal_SPI_wrapper/Controller/write_valid_reg
add wave -position end  sim:/Octal_SPI_wrapper/Controller/write_valid_reg_p2
add wave -position end  sim:/Octal_SPI_wrapper/Controller/is_transfer_even

run -all;
wave zoom full
