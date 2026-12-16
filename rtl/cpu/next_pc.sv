module next_pc(
    input wire [31:0] pc_current,
    input wire [31:0] instr_pc,
    input wire [31:0] imm,
    input wire [31:0] alu_result,
    input wire zero,
    input wire branch,
    input wire [2:0] branch_type,
    input wire jump,
    input wire jalr,
    output reg [31:0] pc_next,
    output reg redirect,
    output reg [31:0] redirect_addr 
);

    always@(*) begin
        pc_next = pc_current + 32'd4;
        redirect = 1'b0;
        redirect_addr = 32'h00000000;
        if(jump && jalr) begin
            redirect = 1'b1;
            redirect_addr = alu_result & 32'hFFFFFFFE;
        end
        else if (jump) begin
            redirect = 1'b1;
            redirect_addr = alu_result;
        end
        else if (branch) begin
            case (branch_type)
                3'b000: redirect = zero;
                3'b001: redirect = !zero;
                3'b100: redirect = !zero;
                3'b101: redirect = zero;
                3'b110: redirect = !zero;
                3'b111: redirect = zero;
                default: redirect = 1'b0;
            endcase

            if (redirect) begin
                redirect_addr = instr_pc + imm;
            end
        end
    end

endmodule


