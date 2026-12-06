module async_fifo #(
  parameter int DATA_WIDTH = 8,
  parameter int ADDR_WIDTH = 3,
  parameter int ALMOST_FULL_LEVEL = (1 << ADDR_WIDTH) - 1,
  parameter int ALMOST_EMPTY_LEVEL = 1
) (
  input  logic wr_clk,
  input  logic wr_rst_n,
  input  logic wr_en,
  input  logic [DATA_WIDTH-1:0] wr_data,
  output logic full,
  output logic almost_full,
  output logic wr_accept,
  output logic [ADDR_WIDTH:0] wr_level_est,

  input  logic rd_clk,
  input  logic rd_rst_n,
  input  logic rd_en,
  output logic [DATA_WIDTH-1:0] rd_data,
  output logic empty,
  output logic almost_empty,
  output logic rd_valid,
  output logic [ADDR_WIDTH:0] rd_level_est
);
  localparam int PTR_WIDTH = ADDR_WIDTH + 1;
  localparam int DEPTH = 1 << ADDR_WIDTH;

  logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];
  logic [PTR_WIDTH-1:0] wr_bin, wr_gray, rd_bin, rd_gray;
  logic [PTR_WIDTH-1:0] wr_bin_next, wr_gray_next;
  logic [PTR_WIDTH-1:0] rd_bin_next, rd_gray_next;
  logic [PTR_WIDTH-1:0] rd_gray_wr_sync1, rd_gray_wr_sync2;
  logic [PTR_WIDTH-1:0] wr_gray_rd_sync1, wr_gray_rd_sync2;
  logic [PTR_WIDTH-1:0] full_compare;
  logic full_next, empty_next;

  // Tool-recognizable CDC synchronizer attributes. Keep each chain in its destination domain.
  (* ASYNC_REG = "TRUE" *) logic [PTR_WIDTH-1:0] rd_gray_wr_sync1;
  (* ASYNC_REG = "TRUE" *) logic [PTR_WIDTH-1:0] rd_gray_wr_sync2;
  (* ASYNC_REG = "TRUE" *) logic [PTR_WIDTH-1:0] wr_gray_rd_sync1;
  (* ASYNC_REG = "TRUE" *) logic [PTR_WIDTH-1:0] wr_gray_rd_sync2;

  function automatic logic [PTR_WIDTH-1:0] bin_to_gray(
    input logic [PTR_WIDTH-1:0] value
  );
    return (value >> 1) ^ value;
  endfunction

  function automatic logic [PTR_WIDTH-1:0] gray_to_bin(
    input logic [PTR_WIDTH-1:0] value
  );
    logic [PTR_WIDTH-1:0] converted;
    converted[PTR_WIDTH-1] = value[PTR_WIDTH-1];
    for (int bit_index = PTR_WIDTH-2; bit_index >= 0; bit_index--)
      converted[bit_index] = converted[bit_index+1] ^ value[bit_index];
    return converted;
  endfunction

  assign wr_accept = wr_en && !full;
  assign rd_valid  = rd_en && !empty;

  assign wr_bin_next  = wr_bin + wr_accept;
  assign wr_gray_next = bin_to_gray(wr_bin_next);
  assign rd_bin_next  = rd_bin + rd_valid;
  assign rd_gray_next = bin_to_gray(rd_bin_next);

  // Full is the write pointer one complete buffer-depth ahead of the synchronized read pointer.
  always_comb begin
    full_compare = rd_gray_wr_sync2;
    full_compare[PTR_WIDTH-1 -: 2] = ~rd_gray_wr_sync2[PTR_WIDTH-1 -: 2];
    full_next = (wr_gray_next == full_compare);
    empty_next = (rd_gray_next == wr_gray_rd_sync2);
  end

  // Occupancy outputs are local estimates. The remote pointer is synchronized and may lag.
  assign wr_level_est = wr_bin - gray_to_bin(rd_gray_wr_sync2);
  assign rd_level_est = gray_to_bin(wr_gray_rd_sync2) - rd_bin;
  assign almost_full = (wr_level_est >= ALMOST_FULL_LEVEL);
  assign almost_empty = (rd_level_est <= ALMOST_EMPTY_LEVEL);

  // Read pointer crossing into the write clock domain: Gray code + two flops.
  always_ff @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) begin
      rd_gray_wr_sync1 <= '0;
      rd_gray_wr_sync2 <= '0;
    end else begin
      rd_gray_wr_sync1 <= rd_gray;
      rd_gray_wr_sync2 <= rd_gray_wr_sync1;
    end
  end

  // Write pointer crossing into the read clock domain: Gray code + two flops.
  always_ff @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) begin
      wr_gray_rd_sync1 <= '0;
      wr_gray_rd_sync2 <= '0;
    end else begin
      wr_gray_rd_sync1 <= wr_gray;
      wr_gray_rd_sync2 <= wr_gray_rd_sync1;
    end
  end

  // Write-domain storage and pointer state.
  always_ff @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) begin
      wr_bin <= '0;
      wr_gray <= '0;
      full <= 1'b0;
    end else begin
      if (wr_accept)
        mem[wr_bin[ADDR_WIDTH-1:0]] <= wr_data;
      wr_bin <= wr_bin_next;
      wr_gray <= wr_gray_next;
      full <= full_next;
    end
  end

  // Read data is registered on an accepted read and holds its value otherwise.
  // This is a one-cycle registered-read interface, not first-word-fall-through.
  always_ff @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) begin
      rd_bin <= '0;
      rd_gray <= '0;
      empty <= 1'b1;
      rd_data <= '0;
    end else begin
      if (rd_valid)
        rd_data <= mem[rd_bin[ADDR_WIDTH-1:0]];
      rd_bin <= rd_bin_next;
      rd_gray <= rd_gray_next;
      empty <= empty_next;
    end
  end

  initial begin
    if (DATA_WIDTH < 1) $fatal(1, "DATA_WIDTH must be positive");
    if (ADDR_WIDTH < 2) $fatal(1, "ADDR_WIDTH must be at least 2 (depth >= 4)");
    if (ALMOST_FULL_LEVEL < 1 || ALMOST_FULL_LEVEL > DEPTH)
      $fatal(1, "ALMOST_FULL_LEVEL must be in [1, DEPTH]");
    if (ALMOST_EMPTY_LEVEL < 0 || ALMOST_EMPTY_LEVEL > DEPTH)
      $fatal(1, "ALMOST_EMPTY_LEVEL must be in [0, DEPTH]");
  end
endmodule
