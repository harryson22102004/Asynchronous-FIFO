module async_fifo #(
  parameter int DATA_WIDTH = 8,
  parameter int ADDR_WIDTH = 3
) (
  input  logic                  wr_clk,
  input  logic                  wr_rst_n,
  input  logic                  wr_en,
  input  logic [DATA_WIDTH-1:0]  wr_data,
  output logic                  full,
  output logic                  almost_full,
  output logic                  wr_accept,
  input  logic                  rd_clk,
  input  logic                  rd_rst_n,
  input  logic                  rd_en,
  output logic [DATA_WIDTH-1:0]  rd_data,
  output logic                  empty,
  output logic                  almost_empty,
  output logic                  rd_valid
);
  localparam int PTR_WIDTH = ADDR_WIDTH + 1;
  localparam int DEPTH = 1 << ADDR_WIDTH;

  logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];
  logic [PTR_WIDTH-1:0] wr_bin, wr_gray, rd_bin, rd_gray;
  (* ASYNC_REG = "TRUE" *) logic [PTR_WIDTH-1:0] rd_gray_wr_sync1, rd_gray_wr_sync2;
  (* ASYNC_REG = "TRUE" *) logic [PTR_WIDTH-1:0] wr_gray_rd_sync1, wr_gray_rd_sync2;
  logic [PTR_WIDTH-1:0] wr_bin_next, wr_gray_next, rd_bin_next, rd_gray_next;
  logic full_next, empty_next;
  logic [PTR_WIDTH-1:0] used_wr, used_rd;

  function automatic logic [PTR_WIDTH-1:0] bin_to_gray(input logic [PTR_WIDTH-1:0] value);
    return (value >> 1) ^ value;
  endfunction
  function automatic logic [PTR_WIDTH-1:0] gray_to_bin(input logic [PTR_WIDTH-1:0] value);
    logic [PTR_WIDTH-1:0] result;
    result[PTR_WIDTH-1] = value[PTR_WIDTH-1];
    for (int i = PTR_WIDTH-2; i >= 0; i--) result[i] = result[i+1] ^ value[i];
    return result;
  endfunction

  assign wr_accept = wr_en && !full;
  assign rd_valid  = rd_en && !empty;
  assign wr_bin_next  = wr_bin + wr_accept;
  assign wr_gray_next = bin_to_gray(wr_bin_next);
  assign rd_bin_next  = rd_bin + rd_valid;
  assign rd_gray_next = bin_to_gray(rd_bin_next);

  always_comb begin
    logic [PTR_WIDTH-1:0] full_compare;
    full_compare = rd_gray_wr_sync2;
    full_compare[PTR_WIDTH-1 -: 2] = ~rd_gray_wr_sync2[PTR_WIDTH-1 -: 2];
    full_next = (wr_gray_next == full_compare);
    empty_next = (rd_gray_next == wr_gray_rd_sync2);
    used_wr = wr_bin - gray_to_bin(rd_gray_wr_sync2);
    used_rd = gray_to_bin(wr_gray_rd_sync2) - rd_bin;
    almost_full = (used_wr >= DEPTH-1);
    almost_empty = (used_rd <= 1);
  end

  always_ff @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) begin rd_gray_wr_sync1 <= '0; rd_gray_wr_sync2 <= '0; end
    else begin rd_gray_wr_sync1 <= rd_gray; rd_gray_wr_sync2 <= rd_gray_wr_sync1; end
  end
  always_ff @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) begin wr_gray_rd_sync1 <= '0; wr_gray_rd_sync2 <= '0; end
    else begin wr_gray_rd_sync1 <= wr_gray; wr_gray_rd_sync2 <= wr_gray_rd_sync1; end
  end
  always_ff @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) begin wr_bin <= '0; wr_gray <= '0; full <= 1'b0; end
    else begin
      if (wr_accept) mem[wr_bin[ADDR_WIDTH-1:0]] <= wr_data;
      wr_bin <= wr_bin_next; wr_gray <= wr_gray_next; full <= full_next;
    end
  end
  always_ff @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) begin rd_bin <= '0; rd_gray <= '0; empty <= 1'b1; rd_data <= '0; end
    else begin
      if (rd_valid) rd_data <= mem[rd_bin[ADDR_WIDTH-1:0]];
      rd_bin <= rd_bin_next; rd_gray <= rd_gray_next; empty <= empty_next;
    end
  end

`ifndef SYNTHESIS
  initial begin
    assert (ADDR_WIDTH >= 2) else $fatal(1, "ADDR_WIDTH must be >= 2");
    assert (DATA_WIDTH >= 1) else $fatal(1, "DATA_WIDTH must be >= 1");
  end
`endif

`ifdef ENABLE_SVA
  property p_wr_gray_one_bit;
    @(posedge wr_clk) disable iff (!wr_rst_n) $onehot0(wr_gray ^ $past(wr_gray));
  endproperty
  property p_rd_gray_one_bit;
    @(posedge rd_clk) disable iff (!rd_rst_n) $onehot0(rd_gray ^ $past(rd_gray));
  endproperty
  assert property (p_wr_gray_one_bit);
  assert property (p_rd_gray_one_bit);
`endif
endmodule
