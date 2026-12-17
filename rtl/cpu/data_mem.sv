module data_mem#(
		parameter int unsigned DEPTH = 16384,
		parameter int unsigned BASE_ADDR = 32'h10000000
	)(
	input wire clk,
	input wire [31:0] addr,
	input wire [31:0] write_data,
	input wire mem_read,
	input wire mem_write,
	input wire [3:0] byte_en,
	output reg [31:0] read_data	
);

	localparam INDEX_WIDTH = (DEPTH > 1) ? $clog2(DEPTH) : 1;
	reg[31:0] memory[0:DEPTH-1];
	wire[31:0] wordIndex;
	assign wordIndex = (addr - BASE_ADDR) >> 2;

	integer i;
	initial begin
    	for(i = 0; i < DEPTH; i++) begin
        	memory[i] = 32'h00000000;
    	end
	end

	always@(*) begin
		if(addr[1:0] == 2'b00 && addr >= BASE_ADDR && wordIndex < DEPTH && mem_read) begin
			read_data = memory[wordIndex[INDEX_WIDTH-1:0]];
		end
		else begin
			read_data = 32'h00000000;
		end
	end

	always@(posedge clk) begin
		if(addr[1:0] == 2'b00 && addr >= BASE_ADDR && wordIndex < DEPTH && mem_write) begin
			if(byte_en[3]) begin
				memory[wordIndex[INDEX_WIDTH-1:0]][31:24] <= write_data[31:24];
			end
			if(byte_en[2]) begin
                memory[wordIndex[INDEX_WIDTH-1:0]][23:16] <= write_data[23:16];
            end
			if(byte_en[1]) begin
                memory[wordIndex[INDEX_WIDTH-1:0]][15:8] <= write_data[15:8];
            end
			if(byte_en[0]) begin
                memory[wordIndex[INDEX_WIDTH-1:0]][7:0] <= write_data[7:0];
            end
		end
	end

endmodule

