`timescale 1ns/1ps

module next_pc_tb;

    reg [31:0] pc_current;
    reg [31:0] instr_pc;
    reg [31:0] imm;
    reg [31:0] alu_result;
    reg zero;
    reg branch;
    reg [2:0] branch_type;
    reg jump;
    reg jalr;

    wire [31:0] pc_next;
    wire redirect;
    wire [31:0] redirect_addr;

    integer tests_passed = 0;

    next_pc dut (
        .pc_current(pc_current),
        .instr_pc(instr_pc),
        .imm(imm),
        .alu_result(alu_result),
        .zero(zero),
        .branch(branch),
        .branch_type(branch_type),
        .jump(jump),
        .jalr(jalr),
        .pc_next(pc_next),
        .redirect(redirect),
        .redirect_addr(redirect_addr)
    );

    task automatic check_next_pc(
        input string test_name,
        input reg [31:0] expected_pc,
        input reg expected_redirect,
        input reg [31:0] expected_addr
    );

        #10;

        if (pc_next !== expected_pc ||
            redirect !== expected_redirect ||
            redirect_addr !== expected_addr) begin

            $fatal(1,
                "FAIL: %s\npc_next: expected=%h got=%h\nredirect: expected=%b got=%b\nredirect_addr: expected=%h got=%h",
                test_name,
                expected_pc, pc_next,
                expected_redirect, redirect,
                expected_addr, redirect_addr);
        end

        tests_passed++;

        $display("PASS: %s", test_name);

    endtask

    initial begin
        $dumpfile("build/next_pc.vcd");
        $dumpvars(0, next_pc_tb);
    end

    initial begin

        pc_current = 32'h00000000;
        instr_pc = 32'h00000000;
        imm = 32'h00000000;
        alu_result = 32'h00000000;
        zero = 1'b0;
        branch = 1'b0;
        branch_type = 3'b000;
        jump = 1'b0;
        jalr = 1'b0;

        check_next_pc("Initial sequential execution",
                      32'h00000004, 1'b0, 32'h00000000);

        pc_current = 32'h00000100;

        check_next_pc("Sequential advancement",
                      32'h00000104, 1'b0, 32'h00000000);

        pc_current = 32'hFFFFFFFC;

        check_next_pc("PC overflow",
                      32'h00000000, 1'b0, 32'h00000000);

        pc_current = 32'h00000108;
        instr_pc = 32'h00000100;
        imm = 32'h00000020;
        branch = 1'b1;

        branch_type = 3'b000;
        zero = 1'b1;

        check_next_pc("BEQ taken",
                      32'h0000010C, 1'b1, 32'h00000120);

        zero = 1'b0;

        check_next_pc("BEQ not taken",
                      32'h0000010C, 1'b0, 32'h00000000);

        branch_type = 3'b001;
        zero = 1'b0;

        check_next_pc("BNE taken",
                      32'h0000010C, 1'b1, 32'h00000120);

        zero = 1'b1;

        check_next_pc("BNE not taken",
                      32'h0000010C, 1'b0, 32'h00000000);

        branch_type = 3'b100;
        zero = 1'b0;

        check_next_pc("BLT taken",
                      32'h0000010C, 1'b1, 32'h00000120);

        zero = 1'b1;

        check_next_pc("BLT not taken",
                      32'h0000010C, 1'b0, 32'h00000000);

        branch_type = 3'b101;
        zero = 1'b1;

        check_next_pc("BGE taken",
                      32'h0000010C, 1'b1, 32'h00000120);

        zero = 1'b0;

        check_next_pc("BGE not taken",
                      32'h0000010C, 1'b0, 32'h00000000);

        branch_type = 3'b110;
        zero = 1'b0;

        check_next_pc("BLTU taken",
                      32'h0000010C, 1'b1, 32'h00000120);

        zero = 1'b1;

        check_next_pc("BLTU not taken",
                      32'h0000010C, 1'b0, 32'h00000000);

        branch_type = 3'b111;
        zero = 1'b1;

        check_next_pc("BGEU taken",
                      32'h0000010C, 1'b1, 32'h00000120);

        zero = 1'b0;

        check_next_pc("BGEU not taken",
                      32'h0000010C, 1'b0, 32'h00000000);

        branch_type = 3'b010;
        zero = 1'b0;

        check_next_pc("Reserved branch type 010, zero=0",
                      32'h0000010C, 1'b0, 32'h00000000);

        zero = 1'b1;

        check_next_pc("Reserved branch type 010, zero=1",
                      32'h0000010C, 1'b0, 32'h00000000);

        branch_type = 3'b011;
        zero = 1'b0;

        check_next_pc("Reserved branch type 011, zero=0",
                      32'h0000010C, 1'b0, 32'h00000000);

        zero = 1'b1;

        check_next_pc("Reserved branch type 011, zero=1",
                      32'h0000010C, 1'b0, 32'h00000000);

        branch_type = 3'b000;
        zero = 1'b1;
        imm = 32'hFFFFFFE0;

        check_next_pc("Backward branch",
                      32'h0000010C, 1'b1, 32'h000000E0);

        instr_pc = 32'hFFFFFFF0;
        imm = 32'h00000020;

        check_next_pc("Branch target overflow",
                      32'h0000010C, 1'b1, 32'h00000010);

        instr_pc = 32'h00000000;
        imm = 32'hFFFFFFFC;

        check_next_pc("Branch target underflow",
                      32'h0000010C, 1'b1, 32'hFFFFFFFC);

        instr_pc = 32'h00000100;
        imm = 32'h00000020;
        branch = 1'b0;

        check_next_pc("Branch disabled",
                      32'h0000010C, 1'b0, 32'h00000000);

        jump = 1'b1;
        jalr = 1'b0;
        alu_result = 32'h00000200;

        check_next_pc("JAL forward",
                      32'h0000010C, 1'b1, 32'h00000200);

        alu_result = 32'h00000080;

        check_next_pc("JAL backward",
                      32'h0000010C, 1'b1, 32'h00000080);

        jalr = 1'b1;
        alu_result = 32'h00000200;

        check_next_pc("JALR even target",
                      32'h0000010C, 1'b1, 32'h00000200);

        alu_result = 32'h00000201;

        check_next_pc("JALR odd target",
                      32'h0000010C, 1'b1, 32'h00000200);

        alu_result = 32'h00000203;

        check_next_pc("JALR preserves bit one",
                      32'h0000010C, 1'b1, 32'h00000202);

        alu_result = 32'hFFFFFFFF;

        check_next_pc("JALR maximum address",
                      32'h0000010C, 1'b1, 32'hFFFFFFFE);

        alu_result = 32'h00000001;

        check_next_pc("JALR target zero",
                      32'h0000010C, 1'b1, 32'h00000000);

        jump = 1'b0;

        check_next_pc("Standalone JALR disabled",
                      32'h0000010C, 1'b0, 32'h00000000);

        branch = 1'b1;
        branch_type = 3'b000;
        zero = 1'b1;
        jump = 1'b1;
        jalr = 1'b0;
        alu_result = 32'h00000400;

        check_next_pc("JAL overrides branch",
                      32'h0000010C, 1'b1, 32'h00000400);

        jalr = 1'b1;
        alu_result = 32'h00000501;

        check_next_pc("JALR overrides branch",
                      32'h0000010C, 1'b1, 32'h00000500);

        jump = 1'b0;
        jalr = 1'b0;

        check_next_pc("Jump to branch transition",
                      32'h0000010C, 1'b1, 32'h00000120);

        branch = 1'b0;

        check_next_pc("Branch to sequential transition",
                      32'h0000010C, 1'b0, 32'h00000000);

        pc_current = 32'h00001000;
        instr_pc = 32'h00000800;
        imm = 32'h00000040;
        branch = 1'b1;
        branch_type = 3'b000;
        zero = 1'b1;

        check_next_pc("Independent fetch and execution PCs",
                      32'h00001004, 1'b1, 32'h00000840);

        branch = 1'b0;
        jump = 1'b1;
        alu_result = 32'h00002000;

        check_next_pc("Final jump",
                      32'h00001004, 1'b1, 32'h00002000);

        jump = 1'b0;

        check_next_pc("Jump to sequential transition",
                      32'h00001004, 1'b0, 32'h00000000);

        $display("ALL %0d CHECKS PASSED", tests_passed);

        $finish;

    end

    initial begin
        #10000;
        $fatal(1, "Simulation timeout");
    end

endmodule
