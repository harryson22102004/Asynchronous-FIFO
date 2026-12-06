module tb_async_fifo;
  timeunit 1ns;
  timeprecision 1ps;
  localparam int W = 8, A = 3, D = (1 << A);
  logic wr_clk = 0, rd_clk = 0;
  logic wr_rst_n = 0, rd_rst_n = 0;
  logic wr_en = 0, rd_en = 0;
  logic [W-1:0] wr_data = 0, rd_data;
  logic full, empty, almost_full, almost_empty, wr_accept, rd_valid;
  logic [A:0] wr_level_est, rd_level_est;
  logic [W-1:0] expected[$];
  int writes = 0, reads = 0, blocked_writes = 0, blocked_reads = 0, errors = 0;

  // Different non-harmonic periods and phase offset avoid a shared sampling edge.
  always #5 wr_clk = ~wr_clk;
  initial begin
    #1.5;
    forever #6.5 rd_clk = ~rd_clk;
  end

  async_fifo #(.DATA_WIDTH(W), .ADDR_WIDTH(A)) dut (.*);

  task automatic write_one(input logic [W-1:0] value);
    @(negedge wr_clk);
    wr_data = value;
    wr_en = 1;
    @(posedge wr_clk);
    if (wr_accept) begin
      expected.push_back(value);
      writes++;
    end else blocked_writes++;
    @(negedge wr_clk);
    wr_en = 0;
  endtask

  task automatic read_one;
    logic [W-1:0] exp;
    @(negedge rd_clk);
    rd_en = 1;
    @(posedge rd_clk);
    if (rd_valid) begin
      if (expected.size() == 0) begin
        $error("FIFO accepted a read while scoreboard was empty");
        errors++;
      end else begin
        exp = expected.pop_front();
        #1;
        reads++;
        if (rd_data !== exp) begin
          $error("FIFO order/data mismatch: got=%h expected=%h", rd_data, exp);
          errors++;
        end
      end
    end else blocked_reads++;
    @(negedge rd_clk);
    rd_en = 0;
  endtask

  task automatic concurrent_stress;
    logic [31:0] wr_lfsr, rd_lfsr;
    wr_lfsr = 32'h13579BDF;
    rd_lfsr = 32'h2468ACE1;
    fork
      begin
        for (int i = 0; i < 300; i++) begin
          @(negedge wr_clk);
          wr_lfsr = {wr_lfsr[30:0], wr_lfsr[31] ^ wr_lfsr[21] ^ wr_lfsr[1] ^ wr_lfsr[0]};
          wr_data = wr_lfsr[7:0];
          wr_en = (wr_lfsr[3:1] != 0);
          @(posedge wr_clk);
          if (wr_accept) begin
            expected.push_back(wr_data);
            writes++;
          end else if (wr_en) blocked_writes++;
          @(negedge wr_clk);
          wr_en = 0;
        end
      end
      begin
        for (int i = 0; i < 380; i++) begin
          @(negedge rd_clk);
          rd_lfsr = {rd_lfsr[30:0], rd_lfsr[31] ^ rd_lfsr[21] ^ rd_lfsr[1] ^ rd_lfsr[0]};
          rd_en = (rd_lfsr[2:0] != 0);
          @(posedge rd_clk);
          if (rd_valid) begin
            logic [W-1:0] exp;
            if (expected.size() == 0) begin
              $error("stress read accepted before reference write");
              errors++;
            end else begin
              exp = expected.pop_front();
              #1;
              reads++;
              if (rd_data !== exp) begin
                $error("stress data mismatch: got=%h expected=%h", rd_data, exp);
                errors++;
              end
            end
          end else if (rd_en) blocked_reads++;
          @(negedge rd_clk);
          rd_en = 0;
        end
      end
    join
  endtask

  initial begin
    repeat (4) @(posedge wr_clk);
    @(negedge wr_clk); wr_rst_n = 1; rd_rst_n = 1;
    repeat (5) @(posedge rd_clk);

    // Fill to exact capacity and prove that the next write is rejected.
    for (int i = 0; i < D; i++) write_one(8'(i*13+7));
    repeat (3) @(posedge wr_clk);
    if (!full || !almost_full || wr_level_est != D) begin
      $error("full/level did not assert at capacity: full=%b level=%0d",
             full, wr_level_est);
      errors++;
    end
    write_one(8'hEE);
    if (expected.size() != D) begin
      $error("overflow attempt changed reference queue size");
      errors++;
    end

    // Drain in order and prove that an empty read is not accepted.
    repeat (5) @(posedge rd_clk);
    for (int i = 0; i < D; i++) read_one();
    repeat (5) @(posedge rd_clk);
    if (!empty || !almost_empty || rd_level_est != 0) begin
      $error("empty/level did not assert after drain: empty=%b level=%0d",
             empty, rd_level_est);
      errors++;
    end
    read_one();

    // Independent-clock stress with deterministic pseudo-random enables and data.
    concurrent_stress();
    repeat (5) @(posedge rd_clk);
    while (expected.size() != 0) read_one();
    repeat (5) @(posedge rd_clk);
    if (!empty) begin
      $error("FIFO did not return to empty after stress");
      errors++;
    end

    // Contract test: asserting both resets flushes outstanding contents.
    for (int i = 0; i < 3; i++) write_one(8'hC0+i);
    repeat (4) @(posedge rd_clk);
    @(negedge wr_clk); wr_rst_n = 0; rd_rst_n = 0;
    expected.delete();
    repeat (3) @(posedge wr_clk);
    @(negedge wr_clk); wr_rst_n = 1; rd_rst_n = 1;
    repeat (5) @(posedge rd_clk);
    if (!empty || full || expected.size() != 0) begin
      $error("FIFO did not recover to empty after coordinated reset");
      errors++;
    end

    $display("ASYNC_FIFO_RESULT writes=%0d reads=%0d blocked_writes=%0d blocked_reads=%0d errors=%0d",
             writes, reads, blocked_writes, blocked_reads, errors);
    if (errors != 0) $fatal(1, "asynchronous FIFO regression failed");
    $finish;
  end

  initial begin
    #200000;
    $fatal(1, "testbench watchdog expired");
  end
endmodule
