`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/16/2025 02:29:12 PM
// Design Name: 
// Module Name: rv32_mem_top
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


module rv32_mem_top(
    // system clock and synchronous reset 
    input clk,
    input reset,
    // from ex
    input [31:0] pc_in,
    input [4:0] wb_reg_in,
    input wb_enable_in,
    input [31:0] iw_in,
    input [31:0] alu_out_in,
    input [1:0] source_in,
    input we_in,
    // to wb
    output reg [31:0] pc_out,
    output reg [31:0] iw_out,
    output reg [31:0] alu_out,
    output reg [4:0] wb_reg_out,
    output reg wb_enable_out,
    output reg [31:0] load_data_out,
    output reg [1:0] wb_sel,
     // memory interface
     output [31:2] memif_addr,
     input [31:0] memif_rdata,
     output memif_we,
     output [3:0] memif_be,
     output [31:0] memif_wdata,
     input [31:0] rs2,
     // io interface
     output [31:2] io_addr,
     input [31:0] io_rdata,
     output io_we,
     output [3:0] io_be, 
    output [31:0] io_wdata,
    // data fwd
    output df_mem_enable,
    output [4:0] df_mem_reg,
    output [31:0] df_mem_data);
    
    wire [6:0] opcode = iw_in[6:0];
    wire [2:0] funct3 = iw_in[14:12];
    wire is_load = (opcode == 7'b0000011);
    wire is_store = (opcode == 7'b0100011);
    
    logic [31:0] raw;
    logic [31:0] aligned;

    // low two bits of the address
    wire [1:0] addr_low = alu_out_in[1:0];
    // top bit selects mem vs I/O
    wire addr_is_io = alu_out_in[31];

    // generate store byte-enable (SB=000, SH=001, SW=010)
    wire [3:0] store_be = (funct3 == 3'b000) 
                        ? (4'b0001 << addr_low)            // SB  
                        : (funct3 == 3'b001)
                        ? (4'b0011 << addr_low)            // SH  
                        : /* 3'b010 */                     // SW  
                          4'b1111;

    // left-shift the write data so that bytes line up
    wire [31:0] shifted_wdata = rs2 << (addr_low * 8);

    assign memif_addr = alu_out_in[31:2];
    assign io_addr = alu_out_in[31:2];

    assign memif_we = is_store && !addr_is_io;
    assign io_we = is_store &&  addr_is_io;

    wire [3:0] memif_be_internal = memif_we ? store_be : 4'b0000;
    wire [3:0] io_be_internal = io_we ? store_be : 4'b0000;

    assign memif_be = memif_be_internal;
    assign io_be = io_be_internal;

    assign memif_wdata = shifted_wdata;
    assign io_wdata = shifted_wdata;

    logic [2:0] funct3_r;
    logic [1:0] addr_low_r;
    logic addr_is_io_r;
    logic is_load_r;

    always_ff @(posedge clk) begin
        if (reset) begin
            pc_out <= 0;
            iw_out <= 0;
            alu_out <= 0;
            wb_reg_out <= 0;
            wb_enable_out <= 0;
            load_data_out <= 0;
            wb_sel <= 0;
    
            funct3_r <= 0;
            addr_low_r <= 0;
            addr_is_io_r <= 0;
            is_load_r <= 0;
        end else begin
            // pass-through
            pc_out <= pc_in;
            iw_out <= iw_in;
            alu_out <= alu_out_in;
            wb_reg_out <= wb_reg_in;
            wb_enable_out <= wb_enable_in;
            // choose WB source: ALU / MEM / IO
            if (source_in == 2'b01) begin
                if (addr_is_io)
                    wb_sel <= 2'b10;   // I/O
                else
                    wb_sel <= 2'b01;   // memory
            end else begin
                wb_sel <= 2'b00;     // ALU result
            end
    
            // register decode fields
            funct3_r <= funct3;
            addr_low_r <= addr_low;
            addr_is_io_r <= addr_is_io;
            is_load_r <= is_load;

        // handle loads
        if (is_load) begin
            raw = addr_is_io ? io_rdata : memif_rdata;
            aligned = raw >> (addr_low * 8);

            case (funct3)
                3'b000: load_data_out <= $signed(aligned[7:0]);     // LB
                3'b001: load_data_out <= $signed(aligned[15:0]);    // LH
                3'b010: load_data_out <= aligned;                   // LW
                3'b100: load_data_out <= aligned[7:0];              // LBU
                3'b101: load_data_out <= aligned[15:0];             // LHU
                default: load_data_out <= aligned;
            endcase
        end else begin
            load_data_out <= 32'b0;
        end
        end
    end

    assign df_mem_enable = wb_enable_out;
    assign df_mem_reg = wb_reg_out;
    assign df_mem_data = (wb_sel == 2'b00) ? alu_out :
                          load_data_out;

endmodule

