`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/16/2025 02:29:37 PM
// Design Name: 
// Module Name: rv32_wb_top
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


module rv32_wb_top(
    // system clock and synchronous reset 
    input clk,
    input reset,
    // from mem
    input [31:0] pc_in,
    input [31:0] iw_in,
    input [31:0] alu_in,
    input [4:0] wb_reg_in,
    input wb_enable_in,
    input [31:0] memif_rdata,
    input [31:0] io_rdata,
    input [1:0] wb_sel,
    // register interface
    output reg regif_wb_enable,
    output reg [4:0] regif_wb_reg,
    output reg [31:0] regif_wb_data,
    // data forwarding
    output df_wb_enable,
    output [4:0] df_wb_reg,
    output [31:0] df_wb_data);
    
    // Selection for data
    reg [31:0] selected;

    always_comb begin
        case (wb_sel)
            2'b00: selected = alu_in;
            2'b01: selected = memif_rdata;
            2'b10: selected = io_rdata;
            default: selected = alu_in;
        endcase
    end
    
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            regif_wb_enable <= 1'b0;
            regif_wb_reg <= 5'b0;
            regif_wb_data <= 32'b0;
        end else begin
            regif_wb_enable <= wb_enable_in;  
            regif_wb_reg <= wb_reg_in;
            regif_wb_data <= selected;
        end
    end
    
    // Forwarding outputs assigned
    assign df_wb_enable = wb_enable_in;
    assign df_wb_reg = wb_reg_in;
    assign df_wb_data = selected;

    
endmodule
