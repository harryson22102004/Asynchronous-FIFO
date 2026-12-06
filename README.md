# Asynchronous FIFO — Gray-Pointer CDC Design

A parameterized dual-clock FIFO in synthesizable SystemVerilog. The design uses binary local pointers, Gray-coded cross-domain pointers, two-stage synchronizers, registered full/empty flags, accepted-transfer qualifiers and local occupancy estimates.

## Architecture

- Depth is 2**ADDR_WIDTH; ADDR_WIDTH must be at least 2.
- The write domain owns the binary/Gray write pointer and storage write port.
- The read domain owns the binary/Gray read pointer and registered read-data output.
- Only Gray-coded pointers cross clock domains. Each crossing passes through two destination-clock flops marked with ASYNC_REG attributes.
- Full uses the standard Gray-pointer comparison with the two most-significant synchronized read-pointer bits inverted. Empty compares the next read Gray pointer to the synchronized write Gray pointer.
- wr_accept is asserted only for a requested write when not full. rd_valid is asserted only for a requested read when not empty.
- almost_full and almost_empty use local occupancy estimates; the remote pointer is synchronized and can lag, so these are estimates rather than globally instantaneous counts.
- Read data is registered on an accepted read and holds its previous value otherwise. This is not a first-word-fall-through FIFO.

## Files

- rtl/async_fifo.sv — synthesizable asynchronous FIFO.
- tb/tb_async_fifo.sv — independent-clock self-checking regression with full/empty, order, backpressure/rejection, concurrent pseudo-random traffic, pointer wrap and coordinated-reset tests.
- scripts/reference_model.py — independent Gray-code and pointer-comparator model.
- scripts/sanity_check.py — structure and feature checks.
- docs/ — design contract, verification plan and result status.
- uvm/ — integration notes/interface stub only; no completed UVM environment is claimed.

## Run

Install Icarus Verilog and Python 3.10+, then run:

    make test

The GitHub Actions workflow runs Python checks and compiles/runs the RTL testbench. The testbench uses asynchronous clocks with different periods and phase.

## Interface summary

| Signal | Clock domain | Meaning |
|---|---|---|
| wr_en / wr_data | wr_clk | Write request and payload |
| wr_accept | wr_clk | Accepted write = wr_en && !full |
| full / almost_full | wr_clk | Write-side flags |
| wr_level_est | wr_clk | Local occupancy estimate |
| rd_en | rd_clk | Read request |
| rd_valid | rd_clk | Accepted read = rd_en && !empty |
| rd_data | rd_clk | Registered output on accepted read |
| empty / almost_empty | rd_clk | Read-side flags |
| rd_level_est | rd_clk | Local occupancy estimate |

## Reset and CDC contract

Both active-low resets must be asserted to initialize or flush the FIFO, and both domains must be released before normal traffic. This baseline does not guarantee safe recovery if only one side resets while the other continues. The synchronizer attributes are placement hints, not a substitute for implementation constraints.

For FPGA/ASIC integration, add the vendor/library-specific asynchronous clock groups and Gray-bus max-delay/skew constraints, confirm synchronizer placement and MTBF targets, and run a CDC analysis on the implemented netlist. RTL simulation cannot model analog metastability. The repository does not claim CDC sign-off, MTBF proof, formal verification, synthesis, timing, area, power or PPA results.
