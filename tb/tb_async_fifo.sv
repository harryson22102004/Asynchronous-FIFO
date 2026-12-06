`timescale 1ns/1ps
module tb_async_fifo;
  localparam int W=8, A=3, D=(1<<A);
  logic wr_clk=0, rd_clk=0, wr_rst_n=0, rd_rst_n=0;
  logic wr_en, rd_en; logic [W-1:0] wr_data, rd_data;
  logic full, empty, almost_full, almost_empty, wr_accept, rd_valid;
  logic [W-1:0] expected[$];
  int writes=0, reads=0, errors=0;
  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;
  async_fifo #(.DATA_WIDTH(W),.ADDR_WIDTH(A)) dut(.*);

  task automatic write_word(input logic [W-1:0] value);
    @(negedge wr_clk); wr_en=1; wr_data=value;
    @(posedge wr_clk);
    if (wr_accept) begin expected.push_back(value); writes++; end
    @(negedge wr_clk); wr_en=0;
  endtask
  task automatic read_word;
    @(negedge rd_clk); rd_en=1;
    @(posedge rd_clk);
    if (rd_valid) begin
      logic [W-1:0] exp;
      exp=expected.pop_front(); #1; reads++;
      if (rd_data !== exp) begin $error("Read mismatch: got %h expected %h",rd_data,exp); errors++; end
    end
    @(negedge rd_clk); rd_en=0;
  endtask
  initial begin
    wr_en=0; rd_en=0; wr_data='0;
    repeat(4) @(posedge wr_clk); wr_rst_n=1; rd_rst_n=1;
    repeat(4) @(posedge wr_clk);
    for (int i=0;i<D;i++) write_word(8'(i*13+7));
    repeat(5) @(posedge wr_clk);
    if (!full) begin $error("Expected full after filling FIFO"); errors++; end
    for (int i=0;i<D;i++) read_word();
    repeat(5) @(posedge rd_clk);
    if (!empty) begin $error("Expected empty after draining FIFO"); errors++; end
    fork
      begin for (int i=0;i<4*D;i++) write_word(8'(i ^ 8'hA5)); end
      begin repeat(2) @(posedge rd_clk); for (int i=0;i<4*D;i++) read_word(); end
    join
    repeat(5) @(posedge rd_clk);
    if (expected.size()!=0) begin $error("Reference queue not empty: %0d",expected.size()); errors++; end
    $display("FIFO summary: writes=%0d reads=%0d errors=%0d",writes,reads,errors);
    if(errors) $fatal(1,"FIFO test failed");
    $finish;
  end
endmodule
