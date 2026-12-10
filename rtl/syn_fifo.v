module sync_fifo #(
    parameter DATA_WIDTH = 4,
    parameter DEPTH      = 16
)(
    input  wire                  clk,
    input  wire                  rst,
    input  wire                  wr_en,
    input  wire                  rd_en,
    input  wire [DATA_WIDTH-1:0] din,
    output reg  [DATA_WIDTH-1:0] dout,
    output wire                  full,
    output wire                  empty
);

    localparam ADDR_WIDTH  = $clog2(DEPTH);
    localparam COUNT_WIDTH = $clog2(DEPTH + 1);

    reg [DATA_WIDTH-1:0]  mem [0:DEPTH-1];
    reg [ADDR_WIDTH-1:0]  wr_ptr;
    reg [ADDR_WIDTH-1:0]  rd_ptr;
    reg [COUNT_WIDTH-1:0] count;

    wire wr_valid;
    wire rd_valid;

    assign full  = (count == DEPTH);
    assign empty = (count == 0);

    assign wr_valid = wr_en && !full;
    assign rd_valid = rd_en && !empty;

    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= {ADDR_WIDTH{1'b0}};
            rd_ptr <= {ADDR_WIDTH{1'b0}};
            count  <= {COUNT_WIDTH{1'b0}};
            dout   <= {DATA_WIDTH{1'b0}};
        end else begin
            if (wr_valid) begin
                mem[wr_ptr] <= din;
                wr_ptr      <= wr_ptr + 1'b1;
            end

            if (rd_valid) begin
                dout   <= mem[rd_ptr];
                rd_ptr <= rd_ptr + 1'b1;
            end

            case ({wr_valid, rd_valid})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
                default: count <= count;
            endcase
        end
    end

endmodule