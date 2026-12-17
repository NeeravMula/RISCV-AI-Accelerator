`timescale 1ns/1ps

module data_mem_tb;

    reg clk;
    reg [31:0] addr;
    reg [31:0] write_data;
    reg mem_read;
    reg mem_write;
    reg [3:0] byte_en;

    wire [31:0] read_data;
    wire [31:0] read_data_alt;

    localparam [31:0] BASE = 32'h10000000;
    localparam [31:0] LAST = 32'h1000FFFC;
    localparam [31:0] ALT_BASE = 32'h20000000;

    integer tests_passed = 0;

    data_mem dut (
        .clk(clk),
        .addr(addr),
        .write_data(write_data),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .byte_en(byte_en),
        .read_data(read_data)
    );

    data_mem #(
        .DEPTH(5),
        .BASE_ADDR(ALT_BASE)
    ) dut_alt (
        .clk(clk),
        .addr(addr),
        .write_data(write_data),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .byte_en(byte_en),
        .read_data(read_data_alt)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task automatic write_mem(
        input reg [31:0] test_addr,
        input reg [31:0] data,
        input reg [3:0] enables,
        input reg write_enable
    );
        @(negedge clk);
        addr = test_addr;
        write_data = data;
        byte_en = enables;
        mem_write = write_enable;
        @(posedge clk);
        #1;
        @(negedge clk);
        mem_write = 1'b0;
    endtask

    task automatic check_mem(
        input reg [31:0] test_addr,
        input reg [31:0] expected
    );
        addr = test_addr;
        mem_read = 1'b1;
        #1;

        if (read_data !== expected)
            $fatal(1, "FAIL: addr=%h expected=%h got=%h", addr, expected, read_data);

        tests_passed++;
    endtask

    task automatic check_alt(
        input reg [31:0] test_addr,
        input reg [31:0] expected
    );
        addr = test_addr;
        mem_read = 1'b1;
        #1;

        if (read_data_alt !== expected)
            $fatal(1, "FAIL ALT: addr=%h expected=%h got=%h", addr, expected, read_data_alt);

        tests_passed++;
    endtask

    initial begin
        $dumpfile("build/data_mem.vcd");
        $dumpvars(0, data_mem_tb);
    end

    initial begin
        addr = BASE;
        write_data = 32'd0;
        mem_read = 1'b0;
        mem_write = 1'b0;
        byte_en = 4'b0000;

        #1;

        check_mem(BASE, 32'h00000000);
        check_mem(BASE + 32'd4, 32'h00000000);
        check_mem(LAST, 32'h00000000);

        $display("PASS: Zero initialization");

        write_mem(BASE, 32'h12345678, 4'b1111, 1'b1);
        check_mem(BASE, 32'h12345678);

        $display("PASS: Full-word write and read");

        write_mem(BASE + 32'd4, 32'hAABBCCDD, 4'b1111, 1'b1);
        write_mem(BASE + 32'd8, 32'hDEADBEEF, 4'b1111, 1'b1);

        check_mem(BASE, 32'h12345678);
        check_mem(BASE + 32'd4, 32'hAABBCCDD);
        check_mem(BASE + 32'd8, 32'hDEADBEEF);

        $display("PASS: Independent memory addresses");

        write_mem(BASE, 32'hFFFFFFFF, 4'b1111, 1'b1);
        check_mem(BASE, 32'hFFFFFFFF);

        $display("PASS: Overwrite existing word");

        write_mem(BASE, 32'h00000000, 4'b1111, 1'b0);
        check_mem(BASE, 32'hFFFFFFFF);

        $display("PASS: Write disabled");

        mem_read = 1'b0;
        #1;

        if (read_data !== 32'h00000000)
            $fatal(1, "FAIL: Read disabled");

        tests_passed++;

        check_mem(BASE, 32'hFFFFFFFF);

        $display("PASS: Read disabled");

        write_mem(BASE, 32'hAABBCCDD, 4'b1111, 1'b1);

        write_mem(BASE, 32'h12345678, 4'b0001, 1'b1);
        check_mem(BASE, 32'hAABBCC78);

        write_mem(BASE, 32'h12345678, 4'b0010, 1'b1);
        check_mem(BASE, 32'hAABB5678);

        write_mem(BASE, 32'h12345678, 4'b0100, 1'b1);
        check_mem(BASE, 32'hAA345678);

        write_mem(BASE, 32'h12345678, 4'b1000, 1'b1);
        check_mem(BASE, 32'h12345678);

        $display("PASS: Individual byte writes");

        write_mem(BASE, 32'hAABBCCDD, 4'b1111, 1'b1);
        write_mem(BASE, 32'h12345678, 4'b0011, 1'b1);
        check_mem(BASE, 32'hAABB5678);

        $display("PASS: Lower halfword write");

        write_mem(BASE, 32'hAABBCCDD, 4'b1111, 1'b1);
        write_mem(BASE, 32'h12345678, 4'b1100, 1'b1);
        check_mem(BASE, 32'h1234CCDD);

        $display("PASS: Upper halfword write");

        write_mem(BASE, 32'hFFFFFFFF, 4'b0000, 1'b1);
        check_mem(BASE, 32'h1234CCDD);

        $display("PASS: All byte enables disabled");

        write_mem(BASE, 32'hAABBCCDD, 4'b1111, 1'b1);
        write_mem(BASE, 32'h12345678, 4'b0101, 1'b1);
        check_mem(BASE, 32'hAA34CC78);

        write_mem(BASE, 32'h12345678, 4'b1010, 1'b1);
        check_mem(BASE, 32'h12345678);

        $display("PASS: Noncontiguous byte writes");

        for (int mask = 0; mask < 16; mask++) begin
            reg [31:0] expected;

            expected = 32'hAABBCCDD;

            for (int b = 0; b < 4; b++) begin
                if (mask[b])
                    expected[b*8 +: 8] = 8'h11;
            end

            write_mem(BASE, 32'hAABBCCDD, 4'b1111, 1'b1);
            write_mem(BASE, 32'h11111111, mask[3:0], 1'b1);
            check_mem(BASE, expected);
        end

        $display("PASS: All 16 byte-enable combinations");

        write_mem(BASE, 32'h11111111, 4'b1111, 1'b1);
        write_mem(LAST, 32'h22222222, 4'b1111, 1'b1);

        check_mem(BASE, 32'h11111111);
        check_mem(LAST, 32'h22222222);

        $display("PASS: First and last valid addresses");

        check_mem(BASE - 32'd4, 32'h00000000);
        check_mem(32'h00000000, 32'h00000000);

        $display("PASS: Addresses below base");

        check_mem(LAST + 32'd4, 32'h00000000);
        check_mem(LAST + 32'd8, 32'h00000000);
        check_mem(32'hFFFFFFFC, 32'h00000000);
        check_mem(32'hFFFFFFFF, 32'h00000000);

        $display("PASS: Out-of-range addresses");

        check_mem(BASE + 32'd1, 32'h00000000);
        check_mem(BASE + 32'd2, 32'h00000000);
        check_mem(BASE + 32'd3, 32'h00000000);

        $display("PASS: Misaligned reads");

        write_mem(BASE + 32'd1, 32'hFFFFFFFF, 4'b1111, 1'b1);
        write_mem(BASE + 32'd2, 32'hFFFFFFFF, 4'b1111, 1'b1);
        write_mem(BASE + 32'd3, 32'hFFFFFFFF, 4'b1111, 1'b1);
        write_mem(BASE - 32'd4, 32'hFFFFFFFF, 4'b1111, 1'b1);
        write_mem(LAST + 32'd4, 32'hFFFFFFFF, 4'b1111, 1'b1);
        write_mem(LAST + 32'd8, 32'hFFFFFFFF, 4'b1111, 1'b1);

        check_mem(BASE, 32'h11111111);
        check_mem(BASE + 32'd4, 32'hAABBCCDD);
        check_mem(LAST, 32'h22222222);

        $display("PASS: Invalid writes do not corrupt memory");

        check_alt(ALT_BASE, 32'h00000000);

        write_mem(ALT_BASE, 32'h11111111, 4'b1111, 1'b1);
        write_mem(ALT_BASE + 32'd16, 32'h55555555, 4'b1111, 1'b1);

        check_alt(ALT_BASE, 32'h11111111);
        check_alt(ALT_BASE + 32'd16, 32'h55555555);
        check_alt(ALT_BASE + 32'd20, 32'h00000000);
        check_alt(ALT_BASE + 32'd24, 32'h00000000);
        check_alt(ALT_BASE + 32'd28, 32'h00000000);
        check_alt(ALT_BASE - 32'd4, 32'h00000000);
        check_alt(BASE, 32'h00000000);

        write_mem(ALT_BASE + 32'd32, 32'hFFFFFFFF, 4'b1111, 1'b1);

        check_alt(ALT_BASE, 32'h11111111);
        check_mem(ALT_BASE, 32'h00000000);
        check_mem(BASE, 32'h11111111);

        $display("PASS: Configurable depth and base address");

        write_mem(BASE, 32'hAAAAAAAA, 4'b1111, 1'b1);

        @(negedge clk);
        addr = BASE;
        write_data = 32'hBBBBBBBB;
        byte_en = 4'b1111;
        mem_write = 1'b1;
        mem_read = 1'b1;

        #1;

        if (read_data !== 32'hAAAAAAAA)
            $fatal(1, "FAIL: Memory changed before rising edge");

        tests_passed++;

        @(posedge clk);
        #1;

        if (read_data !== 32'hBBBBBBBB)
            $fatal(1, "FAIL: Synchronous write or simultaneous read/write");

        tests_passed++;

        @(negedge clk);
        mem_write = 1'b0;

        $display("PASS: Synchronous write timing");
        $display("PASS: Simultaneous read and write");

        check_mem(BASE, 32'hBBBBBBBB);
        check_mem(BASE + 32'd4, 32'hAABBCCDD);
        check_mem(BASE + 32'd8, 32'hDEADBEEF);

        $display("PASS: Combinational read timing");

        $display("ALL %0d CHECKS PASSED", tests_passed);
        $finish;
    end

    initial begin
        #10000;
        $fatal(1, "Simulation timeout");
    end

endmodule
