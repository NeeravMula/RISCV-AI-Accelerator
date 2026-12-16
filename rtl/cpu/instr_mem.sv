module instr_mem#(
        parameter int unsigned DEPTH = 16384,
        parameter MEM_FILE = "program.hex"
    )(
    input wire[31:0] addr,
    output reg[31:0] instr
);


localparam INDEX_WIDTH = (DEPTH > 1) ? $clog2(DEPTH) : 1;
reg[31:0] memory[0:DEPTH - 1];
wire[31:0] wordIndex;
assign wordIndex = {2'b00, addr[31:2]};

integer i;
initial begin
    for(i = 0; i < DEPTH; i++) begin
        memory[i] = 32'h00000000;
    end
    $readmemh(MEM_FILE, memory);
end

always @(*) begin
    if(addr[1:0] == 2'b00 && wordIndex < DEPTH) begin
        instr = memory[wordIndex[INDEX_WIDTH-1:0]];
    end
    else begin
        instr = 32'h00000000;
    end
end
endmodule


    

