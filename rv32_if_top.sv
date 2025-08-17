`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/16/2025 02:27:51 PM
// Design Name: 
// Module Name: rv32_if_top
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


module rv32_if_top(
    // system clock and synchronous reset 
    input clk,
    input reset,
    // memory interface
    output [31:2] memif_addr,
    input [31:0] memif_data,
     // from id
    input jump_enable_in,
    input [31:0] jump_addr_in,
    input halt,
    // to id
    output reg [31:0] pc_out,
    output reg [31:0] iw_out // note this was registered in the memory already
    );
    
    // Program Counter (PC) with reset
    localparam PC_RESET = 32'h00000000;
    localparam logic [31:0] NOP = 32'h00000013;
    reg [31:0] pc;
    
    /*
    logic halt;

    always_ff @(posedge clk) begin
        if (reset)
            halt <= 1'b0;
        else if (memif_data == 32'h00100073)
            halt <= 1'b1;
    end
    */
    

    always_ff @ (posedge clk) begin
        if (reset) begin
            pc_out <= PC_RESET;
            pc <= PC_RESET;  // Reset PC to 0
            iw_out <= NOP;
        end else if (!halt) begin
            pc_out <= pc;  // Maintain PC when halted
            iw_out <= memif_data; 
            
            if(jump_enable_in) begin
                pc <= jump_addr_in;
            end else begin
                pc <= pc + 4;
            end
        end
    end
    
    
    /*
    always_comb begin
        // pc_out <= pc_out;  // Output PC to next stage
        //iw_out = (memif_data == 32'h00000000) ? 32'h00000013 : memif_data; // Replace empty slots with NOP
        // was iw_out <= (latched unnecessarily)
    end
    */

    assign memif_addr = pc[31:2];

endmodule