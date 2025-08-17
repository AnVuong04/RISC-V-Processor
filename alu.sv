`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/28/2025 02:17:10 PM
// Design Name: 
// Module Name: alu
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


module alu(
    input  logic [31:0] iw_in,
    input  logic [31:0] pc,
    input  logic [31:0] rs1,
    input  logic [31:0] rs2,
    output logic [31:0] alu_out
);

    // Instruction fields
    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;
    logic [4:0] shamt;

    // Immediate values
    logic [31:0] imm;
    logic [31:0] imm_i;
    logic [31:0] imm_s;
    logic [31:0] imm_j;
    logic [31:0] imm_u;

    // Decode instruction
    always_comb begin
        opcode = iw_in[6:0];
        funct3 = iw_in[14:12];
        funct7 = iw_in[31:25];
        shamt  = iw_in[24:20];
        imm = iw_in[31:20];

        // Sign-extended immediates
        imm_i = {{20{iw_in[31]}}, iw_in[31:20]};  // I-type
        imm_s = {{20{iw_in[31]}}, iw_in[31:25], iw_in[11:7]};  // S-type
        imm_j = {{12{iw_in[31]}}, iw_in[19:12], iw_in[20], iw_in[30:21], 1'b0};  // J-type
        imm_u = {iw_in[31:12], 12'b0};  // U-type
    end

    // ALU core logic
    always_comb begin
        alu_out = 32'b0;  // Default output

        case (opcode)

            // R-type instructions
            7'b0110011: begin
                case (funct3)
                    3'b000: alu_out = (funct7 == 7'b0100000) ? rs1 - rs2 : rs1 + rs2;  // SUB or ADD
                    3'b001: alu_out = rs1 << rs2[4:0];  // SLL
                    3'b010: alu_out = ($signed(rs1) < $signed(rs2)) ? 1 : 0;  // SLT
                    3'b011: alu_out = (rs1 < rs2) ? 1 : 0;  // SLTU
                    3'b100: alu_out = rs1 ^ rs2;  // XOR
                    3'b101: alu_out = (funct7 == 7'b0100000) ? $signed(rs1) >>> rs2[4:0] : rs1 >> rs2[4:0];  // SRA or SRL
                    3'b110: alu_out = rs1 | rs2;  // OR
                    3'b111: alu_out = rs1 & rs2;  // AND
                endcase
            end

            // I-type ALU instructions
            7'b0010011: begin
                case (funct3)
                    3'b000: alu_out = rs1 + $signed(imm_i);  // ADDI
                    3'b001: alu_out = rs1 << shamt;  // SLLI
                    3'b010: alu_out = ($signed(rs1) < $signed(imm_i)) ? 1 : 0;  // SLTI
                    3'b011: alu_out = (rs1 < imm_i) ? 1 : 0;  // SLTIU
                    3'b100: alu_out = rs1 ^ $signed(imm_i);  // XORI
                    3'b101: alu_out = (funct7 == 7'b0100000) ? $signed(rs1) >>> shamt : rs1 >> shamt;  // SRAI or SRLI
                    3'b110: alu_out = rs1 | $signed(imm_i);  // ORI
                    3'b111: alu_out = rs1 & $signed(imm_i);  // ANDI
                endcase
            end

            // Load instructions: LB, LH, LW, LBU, LHU
            7'b0000011: begin
                case (funct3)
                    3'b000, // LB
                    3'b001: // LH
                        alu_out = $signed(rs1 + $signed(imm));
                    3'b010: alu_out = rs1 + $signed(imm); // LW
                    3'b100: alu_out = {24'b0, rs1 + $unsigned(imm)}; // LBU
                    3'b101: alu_out = {16'b0, rs1 + $unsigned(imm)}; // LHU
                    default:
                        alu_out = 32'hDEADBEEF; // illegal load funct3
                endcase
            end
            
            // Store instructions: SB, SH, SW
            //7'b0100011: alu_out = rs1 + {{20{imm[11]}}, imm}; // sign-extend imm_s
            7'b0100011: alu_out = rs1 + imm_s;
            
            // LUI (Updated)
            7'b0110111: alu_out = {iw_in[31:12], 12'b0};

            // AUIPC
            7'b0010111: alu_out = pc + imm_u;

            // JAL
            7'b1101111: alu_out = pc + 2 * $signed(imm_j);

            // JALR
            7'b1100111: begin
                alu_out = rs1 + $signed({{20{imm[11]}}, imm});;  // Clear LSB
                alu_out[0] = 1'b0;
            end

            default: alu_out = 32'b0;
        endcase
    end

endmodule
