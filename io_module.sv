`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04/12/2025 01:13:30 AM
// Design Name: 
// Module Name: io_module
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module io_module (
    input logic clk,
    input logic reset,
    // io interface
    input logic io_we, // write enable
    input [3:0] io_be, // read enable
    input logic [31:0] io_addr,
    input logic [31:0] io_wdata,
    output logic [31:0] io_rdata,
    // physical
    input logic [3:0] button,
    output logic [9:0] leds
);

    // Internal register for LED control
    logic [9:0] led_reg;

    // Address decoding
    localparam LED_ADDR = 30'h20000001; // 0x80000004
    localparam BTN_ADDR = 30'h20000000; //0x80000000

    // Write logic
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            led_reg  <= 10'b0;
            io_rdata <= 32'b0;
        end else begin
            if (io_we && io_addr == LED_ADDR) begin
                // lower byte -> leds[7:0]
                if (io_be[0])
                    led_reg[7:0] <= io_wdata[7:0];
                // next byte -> leds[9:8]
                if (io_be[1])
                    led_reg[9:8] <= io_wdata[9:8];

                case (io_addr[3:2])
                    BTN_ADDR: io_rdata <= {28'b0, button};
                    default:  io_rdata <= 32'b0;
                endcase
            end
        end
    end

    // Drive output LEDs
    assign leds = led_reg;

endmodule


