`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/16/2025 02:28:18 PM
// Design Name: 
// Module Name: rv32_id_top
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


module rv32_id_top(
    // system clock and synchronous reset
    input clk,
    input reset,
    // from if
    input [31:0] pc_in,
    input [31:0] iw_in,
    // register interface
    output [4:0] regif_rs1_reg,
    output [4:0] regif_rs2_reg,
    input [31:0] regif_rs1_data,
    input [31:0] regif_rs2_data,
    // data hazard: df from ex
    input df_ex_enable,
    input [4:0] df_ex_reg,
    input [31:0] df_ex_data,
    // data hazard: df from mem
    input df_mem_enable,
    input [4:0] df_mem_reg,
    input [31:0] df_mem_data,
    // data hazard: df from wb
    input df_wb_enable,
    input [4:0] df_wb_reg,
    input [31:0] df_wb_data,
    // register df from ex
    input df_wb_from_mem_ex,
    // register df from mem
    input df_wb_from_mem_mem,
    // to if
    output logic jump_enable_out,
    output logic [31:0] jump_addr_out,
    output reg halt,
    output logic stall,
    // to ex
    output reg [31:0] pc_out,
    output reg [31:0] iw_out,
    output reg [4:0] wb_reg_out,
    output reg [1:0] wb_source,
    output reg wb_enable_out,
    output reg [31:0] rs1_data_out,
    output reg [31:0] rs2_data_out,
    output reg we_out,
    output reg [4:0]  ex_rs1_reg,
    output reg [4:0]  ex_rs2_reg
    );
    
    // assign rs1_data_out = regif_rs1_data;
    // assign rs2_data_out = regif_rs2_data;
    assign regif_rs1_reg = iw_in[19:15];
    assign regif_rs2_reg = iw_in[24:20];
  
    // Extract opcode, funct3, and immediate fields
    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [31:0] imm_b, imm_j, imm_i, imm_s, imm_u;
    
    logic [31:0] rs1_data, rs2_data;
    logic [1:0] wb_source_mux;
    
    assign opcode = iw_in[6:0];
    assign funct3 = iw_in[14:12];
    
    // Sign-extend immediate values
    assign imm_b = {{20{iw_in[31]}}, iw_in[7], iw_in[30:25], iw_in[11:8], 1'b0}; // Branch type
    assign imm_j = {{12{iw_in[31]}}, iw_in[19:12], iw_in[20], iw_in[30:21], 1'b0}; // JAL
    assign imm_i = {{20{iw_in[31]}}, iw_in[31:20]}; // I-type (e.g., JALR, ALU immediates, loads)
    assign imm_s = {{20{iw_in[31]}}, iw_in[31:25], iw_in[11:7]}; // Store type
    assign imm_u = {iw_in[31:12], 12'b0}; // LUI/AUIPC
    
    logic jump_enable_mux;
    
    always_ff @ (posedge clk or posedge reset)
    begin
        if (reset) begin
            jump_enable_mux <= 1'b0;
        end else begin
            jump_enable_mux <= jump_enable_out;
        end
    end
    
    // ebreak logic
    always_ff @(posedge clk) begin
        if (reset)
            halt <= 1'b0;
        else if (iw_in == 32'h00100073)
            halt <= 1'b1;
    end
    
    always_comb begin
        case (opcode)
            7'b0000011,           // Load
            7'b1101111,           // JAL
            7'b1100111:           // JALR
                wb_source_mux = 2'b01;
            default:
                wb_source_mux = 2'b00;  // ALU result
        endcase
    end
    
    /*
    // Branches
    logic branch_taken;
    always_comb begin
        jump_enable_out = 1'b0;
        jump_addr_out = 32'b0;
    
        case (funct3)
            3'b000: branch_taken = (rs1_data == rs2_data); // BEQ
            3'b001: branch_taken = (rs1_data != rs2_data); // BNE
            3'b100: branch_taken = ($signed(rs1_data) < $signed(rs2_data)); // BLT
            3'b101: branch_taken = ($signed(rs1_data) >= $signed(rs2_data)); // BGE
            3'b110: branch_taken = (rs1_data < rs2_data); // BLTU
            3'b111: branch_taken = (rs1_data >= rs2_data); // BGEU
            default: branch_taken = 1'b0;
        endcase
    end
    */
    
    
    // chat, vorp?
    
    logic branch_taken;
    logic [31:0] stored_pc, stored_iw;
    logic storing;
    
    /*
    // Jump Address Calculation
    always_comb begin
        case (opcode)
            7'b1101111: jump_addr_out = pc_in + imm_j;              // JAL
            7'b1100111: jump_addr_out = (rs1_data_out + imm_i) & ~1;   // JALR, clear LSB
            7'b1100011: jump_addr_out = pc_in + imm_b;                // Branch
            default:    jump_addr_out = 32'd0;
        endcase
    end
    
    */
    
    localparam logic [31:0] NOP = 32'h00000013;
    
    // Forwarding logic
    // EX > MEM > WB
    always_comb begin
        // Default
        // rs1_data_out = regif_rs1_data;
        // rs2_data_out = regif_rs2_data;
        
        rs1_data = regif_rs1_data;
        
        // Forward rs1 if register is not x0
        if (regif_rs1_reg != 5'b00000) begin
            if (df_ex_enable && (regif_rs1_reg == df_ex_reg))
                rs1_data = df_ex_data;
            else if (df_mem_enable && (regif_rs1_reg == df_mem_reg))
                rs1_data = df_mem_data;
            else if (df_wb_enable && (regif_rs1_reg == df_wb_reg))
                rs1_data = df_wb_data;
        end
    end
    
    always_comb begin
    
        rs2_data = regif_rs2_data;
        
        // Forward rs2 if register is not x0)
        if (regif_rs2_reg != 5'b00000) begin
            if (df_ex_enable && (regif_rs2_reg == df_ex_reg))
                rs2_data = df_ex_data;
            else if (df_mem_enable && (regif_rs2_reg == df_mem_reg))
                rs2_data = df_mem_data;
            else if (df_wb_enable && (regif_rs2_reg == df_wb_reg))
                rs2_data = df_wb_data;
        end
    end
    
    always_comb begin
    
        jump_enable_out = 1'b0;
        jump_addr_out = 32'b0;
        
        case (opcode)
            7'b1100111: begin 
                jump_enable_out = 1;  // JALR
                jump_addr_out = (rs1_data_out + imm_i) & ~1;
            end
            7'b1101111: begin
                jump_enable_out = 1;  // JAL
                jump_addr_out = pc_in + imm_j; 
            end
            7'b1100011: begin
            // Branch
                case (funct3)
                    3'b000: branch_taken = (rs1_data == rs2_data); // BEQ
                    3'b001: branch_taken = (rs1_data != rs2_data); // BNE
                    3'b100: branch_taken = ($signed(rs1_data) < $signed(rs2_data)); // BLT
                    3'b101: branch_taken = ($signed(rs1_data) >= $signed(rs2_data)); // BGE
                    3'b110: branch_taken = (rs1_data < rs2_data); // BLTU
                    3'b111: branch_taken = (rs1_data >= rs2_data); // BGEU
                    default: branch_taken = 1'b0;
                endcase
                
                if (branch_taken) begin
                    jump_enable_out = 1;
                    jump_addr_out = pc_in + imm_b;
                
                end
            end
            default: jump_enable_out = 0;
        endcase
    end

    
    always_ff @ (posedge clk or posedge reset) begin
        if (reset) begin
            pc_out <= 32'd0;
            iw_out <= 32'd0;
            wb_reg_out <= 5'd0;
            wb_enable_out <= 1'b0;
            we_out <= 1'b0;
            rs1_data_out <= 32'd0;
            rs2_data_out <= 32'd0;
            wb_source <= 2'b00;
            storing <= 0;
            stored_pc <= 0;
            stored_iw <= 0;
            ex_rs1_reg <= 0;
            ex_rs2_reg <= 0;
        end else if (stall) begin
        
            // Save the instruction and PC only the first time we stall
            if (!storing) begin
                stored_pc <= pc_in;
                stored_iw <= iw_in;
                storing   <= 1;
            end
            
            iw_out <= NOP;
            rs1_data_out <= 32'd0;
            rs2_data_out <= 32'd0;
            wb_reg_out <= 5'd0;
            wb_enable_out <= 1'b0;
            we_out <= 1'b0;
            wb_source <= 2'b00;
            ex_rs1_reg <= 0;
            ex_rs2_reg <= 0;
        end else if (storing) begin

            pc_out        <= stored_pc;
            iw_out        <= stored_iw;
            wb_reg_out    <= stored_iw[11:7];
            wb_enable_out <= (stored_iw[6:0] == 7'b0000011)   // loads
                          || (stored_iw[6:0] == 7'b0010011)   // I-ALU
                          || (stored_iw[6:0] == 7'b0110011)   // R-ALU
                          || (stored_iw[6:0] == 7'b0110111)   // LUI
                          || (stored_iw[6:0] == 7'b1100111)   // JALR
                          || (stored_iw[6:0] == 7'b1101111);  // JAL
            we_out        <= (stored_iw[6:0] == 7'b0100011); // stores
            rs1_data_out  <= rs1_data;
            rs2_data_out  <= rs2_data;
            wb_source     <= (stored_iw[6:0] == 7'b0000011) ? 2'b01 : 2'b00;
            storing       <= 0; // Clear flag 
        end else if (!halt) begin
            pc_out <= pc_in;

            if (jump_enable_mux) begin
                iw_out <= NOP;
                wb_enable_out <= 1'b0;
                we_out <= 1'b0;
                rs1_data_out <= 32'd0;
                rs2_data_out <= 32'd0;
                wb_reg_out <= 5'd0;
                wb_source <= 2'b00;
                ex_rs1_reg <= 0;
                ex_rs2_reg <= 0;
            end else begin
                iw_out <= iw_in;
                wb_reg_out <= iw_in[11:7];
                rs1_data_out <= rs1_data;
                rs2_data_out <= rs2_data;
                wb_source <= wb_source_mux;

                // Opcode
                case (opcode)
                    7'b0000011, // Load
                    7'b0010011, // I-type ALU
                    7'b0110011, // R-type ALU
                    7'b0110111, // LUI
                    7'b1100111, // JALR
                    7'b1101111: // JAL
                        wb_enable_out <= 1'b1;
                    default:
                        wb_enable_out <= 1'b0;
                endcase

                // store enable
                we_out <= (opcode == 7'b0100011);
                // register source regs
                ex_rs1_reg <= regif_rs1_reg;
                ex_rs2_reg <= regif_rs2_reg;
            end
        end else begin
            iw_out <= NOP;
            rs1_data_out <= 32'd0;
            rs2_data_out <= 32'd0;
            wb_reg_out <= 5'd0;
            wb_enable_out <= 1'b0;
            we_out <= 1'b0;
            wb_source <= 2'b00;
            ex_rs1_reg <= 0;
            ex_rs2_reg <= 0;
        end
    end
    
    // Load data hazard detection
    wire load_hazard = df_wb_from_mem_ex && ( df_ex_reg != 5'd0 ) && ( (df_ex_reg == regif_rs1_reg) || (df_ex_reg == regif_rs2_reg) );
    wire branch_hazard = (opcode == 7'b1100011) && df_wb_from_mem_mem && (df_mem_reg  != 5'd0) && ((df_mem_reg == regif_rs1_reg) || (df_mem_reg == regif_rs2_reg));
    assign stall = load_hazard || branch_hazard;
    
    
endmodule
