interface async_fifo_if #(parameter int W=8)(input logic clk);
  logic rst_n, en; logic [W-1:0] data; logic flag, accepted;
  clocking drv_cb @(negedge clk); output en, data; input flag, accepted; endclocking
  clocking mon_cb @(posedge clk); input rst_n, en, data, flag, accepted; endclocking
endinterface
