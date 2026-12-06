# Design specification — asynchronous FIFO

`DATA_WIDTH` is the payload width. `ADDR_WIDTH` sets depth to `2**ADDR_WIDTH`; supported values are >=2. Write and read clocks are unrelated. Resets are active-low and applied to their respective clock domains. `wr_accept` and `rd_valid` qualify accepted transfers. `rd_data` updates on an accepted read.

Binary pointers address the dual-clock storage. Gray-coded copies cross domains through two-flop synchronizer chains. Full/empty are registered locally using the next Gray pointer and synchronized remote Gray pointer.

Both domains must be reset before normal use. Recovery when only one side resets while the other continues is not guaranteed by this baseline. Product use requires explicit reset sequencing, flush semantics, CDC review, synchronizer placement, Gray-bus timing constraints and MTBF analysis. RTL simulation cannot model analog metastability.
