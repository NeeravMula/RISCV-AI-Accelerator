module instr_fetch#(
    parameter RESET_ADDR = 32'h00000000,
    parameter DEPTH = 16384,
    parameter MEM_FILE = "program.hex"
)(
    input wire clk,
    input wire rst,
    input wire stall,
    input wire[31:0] instr_pc,
    input wire[31:0] imm,
    input wire[31:0] alu_result,
    input wire zero,
    input wire branch,
    input wire[2:0] branch_type,
    input wire jump,
    input wire jalr,

    output wire[31:0] pc_out,
    output wire[31:0] instr,
    output wire[31:0] pc_next,
    output wire redirect
);

wire[31:0] redirect_addr;
pc #(
    .RESET_ADDR(RESET_ADDR)
) u_pc(
    .clk (clk),
    .rst (rst),
    .stall (stall),
    .redirect (redirect),
    .pc_next (pc_next),
    .redirect_addr (redirect_addr),
    .pc_out (pc_out)

);

instr_mem #(
    .DEPTH(DEPTH),
    .MEM_FILE(MEM_FILE)
) u_instr_mem(
    .addr(pc_out),
    .instr(instr)
);

next_pc u_next_pc(
    .pc_current(pc_out),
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


endmodule
