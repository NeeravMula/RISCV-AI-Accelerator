`timescale 1ns/1ps

module instr_fetch_tb;

    reg clk;
    reg rst;
    reg stall;
    reg [31:0] instr_pc;
    reg [31:0] imm;
    reg [31:0] alu_result;
    reg zero;
    reg branch;
    reg [2:0] branch_type;
    reg jump;
    reg jalr;

    wire [31:0] pc_out;
    wire [31:0] instr;
    wire [31:0] pc_next;
    wire redirect;
    wire [31:0] pc_out_alt;
    wire [31:0] instr_alt;
    wire [31:0] pc_next_alt;
    wire redirect_alt;

    integer tests_passed = 0;

    instr_fetch dut (
        .clk(clk),
        .rst(rst),
        .stall(stall),
        .instr_pc(instr_pc),
        .imm(imm),
        .alu_result(alu_result),
        .zero(zero),
        .branch(branch),
        .branch_type(branch_type),
        .jump(jump),
        .jalr(jalr),
        .pc_out(pc_out),
        .instr(instr),
        .pc_next(pc_next),
        .redirect(redirect)
    );

    instr_fetch #(
        .RESET_ADDR(32'h00000004),
        .DEPTH(5),
        .MEM_FILE("tb/cpu/instr_mem_test.hex")
    ) dut_alt (
        .clk(clk),
        .rst(rst),
        .stall(stall),
        .instr_pc(instr_pc),
        .imm(imm),
        .alu_result(alu_result),
        .zero(zero),
        .branch(branch),
        .branch_type(branch_type),
        .jump(jump),
        .jalr(jalr),
        .pc_out(pc_out_alt),
        .instr(instr_alt),
        .pc_next(pc_next_alt),
        .redirect(redirect_alt)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    function automatic [31:0] expected_instr(input reg [31:0] addr);
        case (addr)
            32'h00000000: expected_instr = 32'h00A00093;
            32'h00000004: expected_instr = 32'h01400113;
            32'h00000008: expected_instr = 32'h002081B3;
            32'h0000000C: expected_instr = 32'h0000006F;
            default: expected_instr = 32'h00000000;
        endcase
    endfunction

    task automatic check_fetch(input string test_name, input reg [31:0] expected_pc, input reg expected_redirect);
        @(posedge clk);
        #1;
        if (pc_out !== expected_pc)
            $fatal(1, "FAIL: %s PC expected=%h got=%h", test_name, expected_pc, pc_out);
        if (instr !== expected_instr(expected_pc))
            $fatal(1, "FAIL: %s INSTR expected=%h got=%h", test_name, expected_instr(expected_pc), instr);
        if (pc_next !== (expected_pc + 32'd4))
            $fatal(1, "FAIL: %s PC_NEXT expected=%h got=%h", test_name, expected_pc + 32'd4, pc_next);
        if (redirect !== expected_redirect)
            $fatal(1, "FAIL: %s REDIRECT expected=%b got=%b", test_name, expected_redirect, redirect);
        if (redirect_alt !== expected_redirect)
            $fatal(1, "FAIL: %s alternative redirect", test_name);
        tests_passed++;
        $display("PASS: %s", test_name);
    endtask

    task automatic check_alt(input string test_name, input reg [31:0] expected_pc, input reg [31:0] expected_data);
        if (pc_out_alt !== expected_pc)
            $fatal(1, "FAIL ALT: %s PC expected=%h got=%h", test_name, expected_pc, pc_out_alt);
        if (instr_alt !== expected_data)
            $fatal(1, "FAIL ALT: %s INSTR expected=%h got=%h", test_name, expected_data, instr_alt);
        if (pc_next_alt !== (expected_pc + 32'd4))
            $fatal(1, "FAIL ALT: %s PC_NEXT expected=%h got=%h", test_name, expected_pc + 32'd4, pc_next_alt);
        tests_passed++;
        $display("PASS: %s", test_name);
    endtask

    task automatic check_branch(input string branch_name, input reg [2:0] test_type, input reg taken_zero);
        branch = 1'b1;
        branch_type = test_type;
        instr_pc = 32'h00000008;
        imm = 32'hFFFFFFF8;
        zero = taken_zero;
        check_fetch($sformatf("%s taken", branch_name), 32'h00000000, 1'b1);
        zero = !taken_zero;
        check_fetch($sformatf("%s not taken", branch_name), 32'h00000004, 1'b0);
        branch = 1'b0;
    endtask

    initial begin
        $dumpfile("build/instr_fetch.vcd");
        $dumpvars(0, instr_fetch_tb);
    end

    initial begin
        rst = 1'b1;
        stall = 1'b0;
        instr_pc = 32'd0;
        imm = 32'd0;
        alu_result = 32'd0;
        zero = 1'b0;
        branch = 1'b0;
        branch_type = 3'b000;
        jump = 1'b0;
        jalr = 1'b0;

        if (dut_alt.u_instr_mem.DEPTH != 5)
            $fatal(1, "FAIL: DEPTH parameter forwarding");

        check_fetch("Initial reset", 32'h00000000, 1'b0);
        check_alt("Alternative reset address", 32'h00000004, 32'h22222222);

        rst = 1'b0;
        check_fetch("Sequential fetch 1", 32'h00000004, 1'b0);
        check_fetch("Sequential fetch 2", 32'h00000008, 1'b0);

        stall = 1'b1;
        check_fetch("Single-cycle stall", 32'h00000008, 1'b0);
        repeat (3) begin
            check_fetch("Multiple-cycle stall", 32'h00000008, 1'b0);
        end

        stall = 1'b0;
        check_fetch("Stall release", 32'h0000000C, 1'b0);

        check_branch("BEQ", 3'b000, 1'b1);
        check_branch("BNE", 3'b001, 1'b0);
        check_branch("BLT", 3'b100, 1'b0);
        check_branch("BGE", 3'b101, 1'b1);
        check_branch("BLTU", 3'b110, 1'b0);
        check_branch("BGEU", 3'b111, 1'b1);

        branch = 1'b1;
        branch_type = 3'b000;
        zero = 1'b1;
        instr_pc = 32'h00000000;
        imm = 32'h0000000C;
        check_fetch("Forward branch with independent instruction PC", 32'h0000000C, 1'b1);

        branch_type = 3'b010;
        zero = 1'b0;
        check_fetch("Reserved branch 010, zero=0", 32'h00000010, 1'b0);
        zero = 1'b1;
        check_fetch("Reserved branch 010, zero=1", 32'h00000014, 1'b0);

        branch_type = 3'b011;
        zero = 1'b0;
        check_fetch("Reserved branch 011, zero=0", 32'h00000018, 1'b0);
        zero = 1'b1;
        check_fetch("Reserved branch 011, zero=1", 32'h0000001C, 1'b0);

        branch = 1'b0;
        jump = 1'b1;
        jalr = 1'b0;
        alu_result = 32'h00000004;
        check_fetch("JAL redirection", 32'h00000004, 1'b1);

        jalr = 1'b1;
        alu_result = 32'h00000009;
        check_fetch("JALR odd address masking", 32'h00000008, 1'b1);

        alu_result = 32'h00000007;
        check_fetch("JALR preserves bit one", 32'h00000006, 1'b1);

        stall = 1'b1;
        jalr = 1'b0;
        alu_result = 32'h0000000C;
        check_fetch("Redirect overrides stall", 32'h0000000C, 1'b1);

        rst = 1'b1;
        check_fetch("Reset overrides redirect and stall", 32'h00000000, 1'b1);
        check_alt("Alternative reset recovery", 32'h00000004, 32'h22222222);

        rst = 1'b0;
        stall = 1'b0;
        jump = 1'b0;
        jalr = 1'b1;
        check_fetch("Standalone JALR disabled", 32'h00000004, 1'b0);

        jump = 1'b1;
        jalr = 1'b0;
        alu_result = 32'h00000010;
        check_fetch("Redirect to unpopulated default memory", 32'h00000010, 1'b1);
        check_alt("Alternative last valid instruction", 32'h00000010, 32'h55555555);

        jump = 1'b0;
        check_fetch("Jump to sequential transition", 32'h00000014, 1'b0);
        check_alt("Alternative out-of-range address", 32'h00000014, 32'h00000000);

        jump = 1'b1;
        alu_result = 32'h00010000;
        check_fetch("Out-of-range instruction fetch", 32'h00010000, 1'b1);

        alu_result = 32'h00000020;
        check_fetch("Alternative memory aliasing test", 32'h00000020, 1'b1);
        check_alt("Alternative address aliasing prevention", 32'h00000020, 32'h00000000);

        alu_result = 32'h00000000;
        check_fetch("Recovery from invalid address", 32'h00000000, 1'b1);
        check_alt("Alternative memory recovery", 32'h00000000, 32'h11111111);

        jump = 1'b0;
        check_fetch("Final sequential fetch", 32'h00000004, 1'b0);

        $display("ALL %0d CHECKS PASSED", tests_passed);
        $finish;
    end

    initial begin
        #10000;
        $fatal(1, "Simulation timeout");
    end

endmodule
