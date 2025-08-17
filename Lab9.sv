`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 04/07/2025 12:18:52 PM
// Design Name: 
// Module Name: Lab8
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

module Lab9(
    input CLK100,           // 100 MHz clock input
    output [9:0] LED,       // RGB1, RGB0, LED 9..0 placed from left to right
    output [2:0] RGB0,      
    output [2:0] RGB1,
    output [3:0] SS_ANODE,   // Anodes 3..0 placed from left to right
    output [7:0] SS_CATHODE, // Bit order: DP, G, F, E, D, C, B, A
    input [11:0] SW,         // SWs 11..0 placed from left to right
    input [3:0] PB,          // PBs 3..0 placed from left to right
    inout [23:0] GPIO,       // PMODA-C 1P, 1N, ... 3P, 3N order
    output [3:0] SERVO,      // Servo outputs
    output PDM_SPEAKER,      // PDM signals for mic and speaker
    input PDM_MIC_DATA,      
    output PDM_MIC_CLK,
    output ESP32_UART1_TXD,  // WiFi/Bluetooth serial interface 1
    input ESP32_UART1_RXD,
    output IMU_SCLK,         // IMU spi clk
    output IMU_SDI,          // IMU spi data input
    input IMU_SDO_AG,        // IMU spi data output (accel/gyro)
    input IMU_SDO_M,         // IMU spi data output (mag)
    output IMU_CS_AG,        // IMU cs (accel/gyro) 
    output IMU_CS_M,         // IMU cs (mag)
    input IMU_DRDY_M,        // IMU data ready (mag)
    input IMU_INT1_AG,       // IMU interrupt (accel/gyro)
    input IMU_INT_M,         // IMU interrupt (mag)
    output IMU_DEN_AG        // IMU data enable (accel/gyro)
    );
     
    // Terminate all of the unused outputs or i/o's
    // assign LED = 10'b0000000000;
    assign RGB0 = 3'b000;
    assign RGB1 = 3'b000;
    // assign SS_ANODE = 4'b0000;
    // assign SS_CATHODE = 8'b11111111;
    assign GPIO = 24'bzzzzzzzzzzzzzzzzzzzzzzzz;
    assign SERVO = 4'b0000;
    assign PDM_SPEAKER = 1'b0;
    assign PDM_MIC_CLK = 1'b0;
    assign ESP32_UART1_TXD = 1'b0;
    assign IMU_SCLK = 1'b0;
    assign IMU_SDI = 1'b0;
    assign IMU_CS_AG = 1'b1;
    assign IMU_CS_M = 1'b1;
    assign IMU_DEN_AG = 1'b0;

    
    wire clk = CLK100;

    reg reset;
    reg pre_reset;
    always_ff @ (posedge(clk))begin
        pre_reset <= PB[0];
        reset <= pre_reset;
    end

    // **Pipeline Halt Signal**
    reg halt;

    // **Instruction Memory Signals**
    wire [31:2] pc_out;
    wire [31:0] i_rdata;
    wire [31:0] d_rdata;
    wire [31:2] d_addr;
    wire d_we;
    wire [3:0] d_be;
    wire [31:0] d_wdata;
    
    // ** New MEM Signals (Lab 8) **
    wire [31:2] memif_addr;
    wire [31:0] memif_rdata;
    wire memif_we;
    wire [3:0] memif_be;
    wire [31:0] memif_wdata;
    wire stall;
    
    dual_port_ram memory (
        .clk(clk),
        .i_addr(pc_out[31:2]),
        .i_rdata(i_rdata),
        
        .d_addr(d_addr[31:2]),
        .d_rdata(d_rdata),
        .d_we(memif_we),
        .d_be(memif_be),
        .d_wdata(memif_wdata)
    );
    
    // ** Data Forwarding (DF) wires **
    wire df_ex_enable;
    wire [4:0] df_ex_reg;
    wire [31:0] df_ex_data;

    wire df_mem_enable;
    wire [4:0] df_mem_reg;
    wire [31:0] df_mem_data;

    wire df_wb_enable;
    wire [4:0] df_wb_reg;
    wire [31:0] df_wb_data;

    // **Instruction Fetch (IF)**
    wire [31:0] if_pc_out, if_iw_out;

    // **Jump Wires**
    wire jump_enable;         // 1-bit: jump/branch enabled
    wire [31:0] jump_addr;    // 32-bit: computed jump target address

    rv32_if_top if_stage (
        .clk(clk),
        .reset(reset),
        .memif_addr(pc_out),
        .memif_data(i_rdata),
        .jump_enable_in(jump_enable),
        .halt(stall),
        .jump_addr_in(jump_addr),
        .pc_out(if_pc_out),
        .iw_out(if_iw_out)
    );
    
    // ** IO Signals **
    wire [31:2] io_addr;
    wire [31:0] io_rdata;
    wire io_we;
    wire [3:0] io_be;
    wire [31:0] io_wdata;

    // **Instruction Decode (ID)**
    wire [4:0] id_rs1, id_rs2, id_wb_reg;
    wire [31:0] id_rs1_data, id_rs2_data;
    wire id_wb_enable;
    wire [31:0] id_pc_out, id_iw_out;
    reg [31:0] id_ex_rs1;
    reg [31:0] id_ex_rs2;
    wire [31:0] wb_wb_data;
    wire [4:0] wb_wb_reg;
    wire wb_wb_enable;
    
    // **Writeback DF**
    wire wb_from_mem_ex;
    wire wb_from_mem_mem;
    wire wb_from_mem_wb;
    
    assign wb_from_mem_ex  = (ex_iw_out[6:0] == 7'b0000011) && ex_wb_enable;
    assign wb_from_mem_mem = (mem_iw_out[6:0] == 7'b0000011) && mem_wb_enable;
    assign wb_from_mem_wb = wb_from_mem_mem;
    
    /*
    logic [31:0] wb_wb_data;
    logic [4:0] wb_wb_reg;
    logic wb_wb_enable;    
    */
    
    wire [31:0] imm;
    wire id_we_out;
    wire [1:0] id_wb_source, ex_wb_source;
    wire ex_rs1_reg, ex_rs2_reg;

    rv32_id_top id_stage (
        .clk(clk),
        .reset(reset),
        .pc_in(if_pc_out),
        .iw_in(if_iw_out),
        .regif_rs1_reg(id_rs1),
        .regif_rs2_reg(id_rs2),
        .regif_rs1_data(id_rs1_data),
        .regif_rs2_data(id_rs2_data),
        
        // df
        .df_ex_enable(df_ex_enable),
        .df_ex_reg(df_ex_reg),
        .df_ex_data(df_ex_data),
        .df_mem_enable(df_mem_enable),
        .df_mem_reg(df_mem_reg),
        .df_mem_data(df_mem_data),
        .df_wb_enable(df_wb_enable),
        .df_wb_reg(df_wb_reg),
        .df_wb_data(df_wb_data),
        .df_wb_from_mem_ex(wb_from_mem_ex),
        .df_wb_from_mem_mem(wb_from_mem_mem),
        .jump_enable_out(jump_enable),
        .jump_addr_out(jump_addr),
        .stall(stall),
        
        .pc_out(id_pc_out),
        .iw_out(id_iw_out),
        .wb_reg_out(id_wb_reg),
        .wb_source(id_wb_source),
        .wb_enable_out(id_wb_enable),
        .rs1_data_out(id_ex_rs1),
        .rs2_data_out(id_ex_rs2),
        .we_out(id_we_out),
        .ex_rs1_reg(ex_rs1_reg),
        .ex_rs2_reg(ex_rs2_reg)
    );

    // **Register File**
    rv32i_regs reg_file (
        .clk(clk),
        .reset(reset),
        .rs1_reg(id_rs1),
        .rs2_reg(id_rs2),
        .wb_enable(wb_wb_enable),
        .wb_reg(wb_wb_reg),
        .wb_data(wb_wb_data),
        .rs1_data(id_rs1_data),
        .rs2_data(id_rs2_data)
    );


    // **Execution Stage (EX)**
    wire [31:0] ex_pc_out, ex_iw_out, ex_alu_out;
    wire [4:0] ex_wb_reg;
    wire ex_wb_enable;
    wire [31:0] rs2_to_mem; // Added for MEM


    rv32_ex_top ex_stage (
        .clk(clk),
        .reset(reset),
        .pc_in(id_pc_out),
        .iw_in(id_iw_out),
        .rs1_data_in(id_ex_rs1),
        .rs2_data_in(id_ex_rs2),
        .wb_reg_in(id_wb_reg),
        .wb_enable_in(id_wb_enable),
        .source_in(id_wb_source),
        .stall(stall),
        .rs2_to_mem(rs2_to_mem),
        .source_out(ex_wb_source),
        .pc_out(ex_pc_out),
        .iw_out(ex_iw_out),
        .alu_out(ex_alu_out),
        .ex_rs1_reg(ex_rs1_reg),
        .ex_rs2_reg(ex_rs2_reg),
        .wb_reg_out(ex_wb_reg),
        .wb_enable_out(ex_wb_enable),
        .df_wb_from_mem_wb(wb_from_mem_wb),
        .df_wb_reg(wb_wb_reg),
        .df_wb_data(wb_wb_data),
        // EX
        .df_ex_enable_out(df_ex_enable),
        .df_ex_reg_out(df_ex_reg),
        .df_ex_data_out(df_ex_data)
    );

    assign memif_rdata = d_rdata;


    // **Memory Stage (MEM)**
    wire [31:0] mem_pc_out, mem_iw_out, mem_alu_out;
    wire [4:0] mem_wb_reg;
    wire mem_wb_enable;
    assign memif_addr = ex_alu_out[31:2];
    
    wire [1:0] wb_source;  // 00 = ALU, 01 = MEM, 10 = IO

    rv32_mem_top mem_stage (
        .clk(clk),
        .reset(reset),
        .pc_in(ex_pc_out),
        .wb_reg_in(ex_wb_reg),
        .wb_enable_in(ex_wb_enable),
        .iw_in(ex_iw_out),
        .alu_out_in(ex_alu_out),
        .pc_out(mem_pc_out),
        .iw_out(mem_iw_out),
        .alu_out(mem_alu_out),
        .wb_reg_out(mem_wb_reg),
        .wb_enable_out(mem_wb_enable),
        .source_in(ex_wb_source),
        // new mem signals
        .memif_addr(memif_addr),
        .memif_rdata(memif_rdata),
        .memif_we(memif_we),
        .memif_be(memif_be),
        .memif_wdata(memif_wdata),
        .load_data_out(mem_load_data),
        .wb_sel(wb_source),
        .rs2(rs2_to_mem),
        // io
        .io_addr(io_addr),
        .io_rdata(io_rdata),
        .io_we(io_we),
        .io_be(io_be),
        .io_wdata(io_wdata),
        //df
        .df_mem_enable(df_mem_enable),
        .df_mem_reg(df_mem_reg),
        .df_mem_data(df_mem_data)
    );


    
    
    // Too tired :( No idea what's wrong with IO
    
    // addi x1, x0, 0xAB
    // addi x2, x0, 0x10
    // sw x1, 0(x2) # Store x1 -> [x2 + 0] = x1
    // lw x3, 0(x2) # x3 = [x2 + 0] -> load from where x1 was stored
    
    
    // **Writeback Stage (WB)**
    rv32_wb_top wb_stage (
        .clk(clk),
        .reset(reset),
        .pc_in(mem_pc_out),
        .iw_in(mem_iw_out),
        .alu_in(mem_alu_out),
        .wb_reg_in(mem_wb_reg),
        .wb_enable_in(mem_wb_enable),
        .memif_rdata(mem_load_data),
        .io_rdata(io_rdata),
        .wb_sel(wb_source),
        .regif_wb_enable(wb_wb_enable),
        .regif_wb_reg(wb_wb_reg),
        .regif_wb_data(wb_wb_data),
        .df_wb_enable(df_wb_enable),
        .df_wb_reg(df_wb_reg),
        .df_wb_data(df_wb_data)
    );
    
    // ** IO Module **
    io_module io_mod (
        .clk(clk),
        .reset(reset),
        .io_we(io_we),
        .io_be(io_be),         // if not writing, then reading
        .io_addr(io_addr),
        .io_wdata(io_wdata),
        .io_rdata(io_rdata),
        .button(PB),          // PB[3:0] as input
        .leds(LED)          // drive LEDs
    );
    
    
    // I'mma lose it
    //AAAAAAAAAAAAAAA
     ila_0 pipelineILA (
        .clk(clk),  // Clock input

        // Instruction Fetch (IF) Stage
        .probe0(id_ex_rs1),     // PC at IF stage          [31:0]
        .probe1(if_iw_out),     // Instruction Word        [31:0]
        .probe2(id_pc_out),       // Raw instruction fetch   [31:0]

        // Execution (EX) Stage
        .probe3(ex_alu_out),    // ALU Output              [31:0]

        // Memory (MEM) Stage
        .probe4(mem_iw_out),    // MEM Stage Instruction   [31:0]
        .probe5(memif_wdata),     // Jump addr               [31:0]
        .probe6(memif_rdata),    // Data Forward            [31:0]
        .probe7(memif_addr),        // Memory Address          [31:2]
        .probe8(pc_out),        // Instruction address     [31:2]
        .probe9(id_wb_source),     // Source to writeback     [1:0]

        // Writeback (WB) Stage
        .probe10(wb_wb_data),    // Data being written      [31:0]
        .probe11(wb_wb_reg),    // Register being written  [4:0]
        .probe12(memif_we), // Writeback Enable        [0:0]

        // Control Signals
        .probe13(reset),         // Reset flag              [0:0]
        .probe14(memif_be),       // Byte enable in MEM      [3:0]
        .probe15(io_addr),     // io_addr  [31:2]
        .probe16(io_rdata),     // io_rdata [31:0]
        .probe17(io_we),     // io_we    [0:0]
        .probe18(io_be),     // io_be    [3:0]
        .probe19(io_wdata)     // io_wdata [31:0]
    );

endmodule
