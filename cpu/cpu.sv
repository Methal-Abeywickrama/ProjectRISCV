// Single-cycle RV32I core with external Harvard IMEM/DMEM ports
module cpu (
    input  logic        clk,
    input  logic        rst_n,

    output logic [31:0] imem_addr,
    input  logic [31:0] imem_rdata,

    output logic [31:0] dmem_addr,
    output logic [31:0] dmem_wdata,
    output logic        dmem_we,
    input  logic [31:0] dmem_rdata
);
    logic [31:0] pc;
    logic [31:0] pc_plus_4, next_pc;
    logic [6:0]  opcode;
    logic [4:0]  rd, rs1, rs2;
    logic [2:0]  funct3;
    logic        funct7_5;
    logic        reg_write;
    logic        alu_src_a;
    logic        alu_src_b;
    logic [3:0]  alu_ctrl;
    logic [1:0]  result_src;
    logic        branch;
    logic        jump;
    logic        jalr;
    logic [31:0] imm;
    logic [31:0] alu_result;
    logic [31:0] alu_a, alu_b, rdata1, rdata2, rd_wdata;
    logic        branch_taken;

    // PC register (active-low reset)
    always_ff @(posedge clk) begin : cycleDriver
        if (rst_n != 1'b1) begin
            pc <= 32'd0;
        end else begin
            pc <= next_pc;
        end
    end

    // Instruction decode fields
    assign opcode    = imem_rdata[6:0];
    assign rd        = imem_rdata[11:7];
    assign funct3    = imem_rdata[14:12];
    assign rs1       = imem_rdata[19:15];
    assign rs2       = imem_rdata[24:20];
    assign funct7_5  = imem_rdata[30];
    assign imem_addr = pc;
    assign pc_plus_4 = pc + 32'd4;

    control_unit controller (
        .opcode     (opcode),
        .funct3     (funct3),
        .funct7_5   (funct7_5),
        .reg_write  (reg_write),
        .alu_src_a  (alu_src_a),
        .alu_src_b  (alu_src_b),
        .alu_ctrl   (alu_ctrl),
        .mem_write  (dmem_we),
        .result_src (result_src),
        .branch     (branch),
        .jump       (jump),
        .jalr       (jalr)
    );

    imm_gen immediate_generator (
        .instr (imem_rdata),
        .imm   (imm)
    );

    reg_file register_file (
        .clk    (clk),
        .we     (reg_write),
        .rs1    (rs1),
        .rs2    (rs2),
        .rd     (rd),
        .wdata  (rd_wdata),
        .rdata1 (rdata1),
        .rdata2 (rdata2)
    );

    // ALU operand muxes
    always_comb begin : set_alu_src
        if (alu_src_a == 1'd0) begin
            alu_a = rdata1;
        end else begin
            alu_a = pc;
        end
        if (alu_src_b == 1'd0) begin
            alu_b = rdata2;
        end else begin
            alu_b = imm;
        end
    end

    alu u_alu (
        .a        (alu_a),
        .b        (alu_b),
        .alu_ctrl (alu_ctrl),
        .result   (alu_result),
        /* verilator lint_off PINCONNECTEMPTY */
        .zero     ()
        /* verilator lint_on PINCONNECTEMPTY */
    );

    // Branch comparator
    always_comb begin : assignBranch
        case (funct3)
            3'b000: begin
                if (rdata1 == rdata2) begin
                    branch_taken = 1'd1;
                end else begin
                    branch_taken = 1'd0;
                end
            end
            3'b001: begin
                if (rdata1 != rdata2) begin
                    branch_taken = 1'd1;
                end else begin
                    branch_taken = 1'd0;
                end
            end
            3'b100: begin
                if ($signed(rdata1) < $signed(rdata2)) begin
                    branch_taken = 1'd1;
                end else begin
                    branch_taken = 1'd0;
                end
            end
            3'b101: begin
                if ($signed(rdata1) >= $signed(rdata2)) begin
                    branch_taken = 1'd1;
                end else begin
                    branch_taken = 1'd0;
                end
            end
            3'b110: begin
                if (rdata1 < rdata2) begin
                    branch_taken = 1'd1;
                end else begin
                    branch_taken = 1'd0;
                end
            end
            3'b111: begin
                if (rdata1 >= rdata2) begin
                    branch_taken = 1'd1;
                end else begin
                    branch_taken = 1'd0;
                end
            end
            default: branch_taken = 1'b0;
        endcase
    end

    // Next-PC mux
    always_comb begin : next_pc_mux
        if (jalr) begin
            next_pc = {alu_result[31:1], 1'b0};
        end else if (jump || (branch && branch_taken)) begin
            next_pc = pc + imm;
        end else begin
            next_pc = pc_plus_4;
        end
    end

    // Writeback mux and DMEM outputs
    always_comb begin : writebackMux
        case (result_src)
            2'b00:   rd_wdata = alu_result;
            2'b01:   rd_wdata = dmem_rdata;
            2'b10:   rd_wdata = pc_plus_4;
            2'b11:   rd_wdata = imm;
            default: rd_wdata = alu_result;
        endcase
        dmem_addr  = alu_result;
        dmem_wdata = rdata2;
    end
endmodule
