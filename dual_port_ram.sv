`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/25/2025 05:54:02 PM
// Design Name: 
// Module Name: dual_port_ram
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


module dual_port_ram(
    // Clock
    input clk,
    // Instruction port (RO) 
    input [31:2] i_addr,
    output reg [31:0] i_rdata,
    // Data port (RW)
    input [31:0] d_addr,
    output reg [31:0] d_rdata,
    input d_we,
    input [3:0] d_be,
    input [31:0] d_wdata);
    
    // Memory size: 32K x 32-bit words
    parameter int ADDR_WIDTH = 15;
    reg [31:0] ram [(2**ADDR_WIDTH)-1:0]; // 32-bit memory array

    // Load memory from HEX file
    initial begin
        $readmemh("ram9.mem", ram);
    end

    // Instruction Fetch (Read)
    always_ff @(posedge clk) begin
        i_rdata <= ram[i_addr];  // Fetch instruction
    end

    // Data Read/Write
    always_ff @(posedge clk) begin
        if (d_we) begin
            if (d_be[0]) ram[d_addr][7:0] <= d_wdata[7:0];
            if (d_be[1]) ram[d_addr][15:8] <= d_wdata[15:8];
            if (d_be[2]) ram[d_addr][23:16] <= d_wdata[23:16];
            if (d_be[3]) ram[d_addr][31:24] <= d_wdata[31:24];
        end else begin
            d_rdata <= ram[d_addr];
        end
    end

endmodule



