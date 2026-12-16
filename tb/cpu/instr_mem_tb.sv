
`timescale 1ns/1ps

module instr_mem_tb;

    reg [31:0] addr;

    wire [31:0] instr;
    wire [31:0] instr_alt;

    integer tests_passed = 0;

    instr_mem dut (
        .addr(addr),
        .instr(instr)
    );

    instr_mem #(
        .DEPTH(5),
        .MEM_FILE("tb/cpu/instr_mem_test.hex")
    ) dut_alt (
        .addr(addr),
        .instr(instr_alt)
    );

    task automatic check_instr(
        input reg [31:0] test_addr,
        input reg [31:0] expected
    );

        addr = test_addr;
        #10;

        if (instr !== expected) begin
            $fatal(1,
                "FAIL: addr=%h expected=%h got=%h",
                addr, expected, instr);
        end

        tests_passed++;

    endtask

    task automatic check_alt(
        input reg [31:0] test_addr,
        input reg [31:0] expected
    );

        addr = test_addr;
        #10;

        if (instr_alt !== expected) begin
            $fatal(1,
                "FAIL ALT: addr=%h expected=%h got=%h",
                addr, expected, instr_alt);
        end

        tests_passed++;

    endtask

    initial begin
        $dumpfile("build/instr_mem.vcd");
        $dumpvars(0, instr_mem_tb);
    end

    initial begin

        addr = 32'h00000000;
        #1;

        check_instr(32'h00000000, 32'h00A00093);
        check_instr(32'h00000004, 32'h01400113);
        check_instr(32'h00000008, 32'h002081B3);
        check_instr(32'h0000000C, 32'h0000006F);

        $display("PASS: Sequential instruction reads");

        check_instr(32'h0000000C, 32'h0000006F);
        check_instr(32'h00000000, 32'h00A00093);
        check_instr(32'h00000008, 32'h002081B3);
        check_instr(32'h00000004, 32'h01400113);

        $display("PASS: Nonsequential instruction reads");

        check_instr(32'h00000010, 32'h00000000);
        check_instr(32'h00000014, 32'h00000000);
        check_instr(32'h00001000, 32'h00000000);

        $display("PASS: Unpopulated memory locations");

        check_instr(32'h00000001, 32'h00000000);
        check_instr(32'h00000002, 32'h00000000);
        check_instr(32'h00000003, 32'h00000000);
        check_instr(32'h00000005, 32'h00000000);
        check_instr(32'h00000006, 32'h00000000);
        check_instr(32'h00000007, 32'h00000000);

        $display("PASS: Misaligned addresses");

        check_instr(32'h0000FFF8, 32'h00000000);
        check_instr(32'h0000FFFC, 32'h00000000);
        check_instr(32'h00010000, 32'h00000000);
        check_instr(32'h00010004, 32'h00000000);

        $display("PASS: Memory boundary checks");

        check_instr(32'h00010000, 32'h00000000);
        check_instr(32'h00010008, 32'h00000000);
        check_instr(32'h80000000, 32'h00000000);
        check_instr(32'hFFFFFFFC, 32'h00000000);
        check_instr(32'hFFFFFFFF, 32'h00000000);

        $display("PASS: Out-of-range and address aliasing checks");

        check_instr(32'h00000000, 32'h00A00093);
        check_instr(32'h0000000C, 32'h0000006F);

        $display("PASS: Recovery after invalid addresses");

        check_alt(32'h00000000, 32'h11111111);
        check_alt(32'h00000004, 32'h22222222);
        check_alt(32'h00000008, 32'h33333333);
        check_alt(32'h0000000C, 32'h44444444);
        check_alt(32'h00000010, 32'h55555555);

        $display("PASS: Alternative memory initialization");

        check_alt(32'h00000014, 32'h00000000);
        check_alt(32'h00000018, 32'h00000000);
        check_alt(32'h0000001C, 32'h00000000);
        check_alt(32'h00000020, 32'h00000000);
        check_alt(32'h00000011, 32'h00000000);
        check_alt(32'hFFFFFFFF, 32'h00000000);

        $display("PASS: Non-power-of-two depth and bounds checking");

        check_alt(32'h00000010, 32'h55555555);
        check_alt(32'h00000000, 32'h11111111);

        $display("PASS: Alternative memory recovery");

        $display("ALL %0d CHECKS PASSED", tests_passed);

        $finish;

    end

    initial begin
        #10000;
        $fatal(1, "Simulation timeout");
    end

endmodule
