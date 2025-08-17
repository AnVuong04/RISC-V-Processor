`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: AnMinh Vuong
// 
// Create Date: 02/17/2025 01:06:02 PM
// Design Name: 
// Module Name: lab3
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


module rv32i_regs(
    // system clock and synchronous reset
    input clk,
    input reset,
    // inputs
    input [4:0] rs1_reg,
    input [4:0] rs2_reg,
    input wb_enable,   
    input [4:0] wb_reg,
    input [31:0] wb_data,
    // outputs
    output [31:0] rs1_data,
    output [31:0] rs2_data);
    
    // 32 registers of 32 bits each
    reg [31:0] regfile [31:0];
    
    // Synchronous reset and writeback logic
    always @(posedge clk) begin
        if (reset) begin
            integer i;
            for (i = 0; i < 32; i = i + 1) begin
                regfile[i] <= 32'b0;
            end
        end else if (wb_enable && wb_reg != 5'b00000) begin
            regfile[wb_reg] <= wb_data; // Writeback to registers (except x0)
        end
    end
    
    // Asynchronous reads for rs1_data and rs2_data
    assign rs1_data = (rs1_reg == 5'b00000) ? 32'b0 : regfile[rs1_reg];
    assign rs2_data = (rs2_reg == 5'b00000) ? 32'b0 : regfile[rs2_reg];
    
endmodule

