`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: AnMinh Vuong
// 
// Create Date: 02/05/2025 02:46:55 PM
// Design Name: 
// Module Name: rv32_ex_top
// Project Name: RISC-V Lab2
// Target Devices: RealDigital Blackboard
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

module rv32_ex_top (
     // system clock and synchronous reset
    input clk,
    input reset,
    // from id
    input [31:0] pc_in,
    input [31:0] iw_in,
    input [31:0] rs1_data_in,
    input [31:0] rs2_data_in,
    input [4:0] wb_reg_in,
    input wb_enable_in,
    input [1:0] source_in,
    input stall,
    // to mem
    output reg [31:0] pc_out,
    output reg [31:0] iw_out,
    output reg [31:0] alu_out,
    output reg [4:0] wb_reg_out,
    output reg wb_enable_out,
    output reg [31:0] rs2_to_mem,
    output reg [1:0] source_out,
    // register df from wb (from mem_read)
    input df_wb_from_mem_wb,
    input [4:0] df_wb_reg,
    input [31:0] df_wb_data,
    // from id (rs1 and rs2 reg)
    input [4:0] ex_rs1_reg,
    input [4:0] ex_rs2_reg,
    // fwd output to id
    output df_ex_enable_out,
    output [4:0]  df_ex_reg_out,
    output [31:0] df_ex_data_out);
    
    wire [31:0] alu_out_internal;
    logic [31:0] op1, op2;
    
    assign op1 = (df_wb_from_mem_wb && ex_rs1_reg != 5'd0 && ex_rs1_reg == df_wb_reg) ? df_wb_data : rs1_data_in;

    assign op2 = (df_wb_from_mem_wb && ex_rs2_reg != 5'd0 && ex_rs2_reg == df_wb_reg) ? df_wb_data : rs2_data_in;
    
    // man i'm dead...
    // honk schnoo
    
    alu u_alu(
        .iw_in(iw_in),
        .pc(pc_in),
        .rs1(op1),
        .rs2(op2),
        .alu_out(alu_out_internal)
    );
    
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            pc_out <= 32'b0;
            iw_out <= 32'b0;
            wb_reg_out <= 5'b0;
            wb_enable_out <= 1'b0;
            alu_out <= 32'b0;
            rs2_to_mem <= 32'd0;
            source_out <= 1'b0;
        end else begin
            pc_out <= pc_in;
            iw_out <= iw_in;
            wb_reg_out <= wb_reg_in;
            wb_enable_out <= wb_enable_in;
            alu_out <= alu_out_internal;
            rs2_to_mem <= op2;
            source_out <= source_in;
        end
    end
    
    assign df_ex_enable_out = wb_enable_in;
    assign df_ex_reg_out    = wb_reg_in;
    assign df_ex_data_out   = alu_out_internal;
    
endmodule
