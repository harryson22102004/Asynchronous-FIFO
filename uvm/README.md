# UVM integration notes

The synthesizable DUT and plain SystemVerilog self-checking smoke test are in `rtl/` and `tb/`. The interface stub documents the intended class-based agent boundary; this is not a complete UVM environment. The next UVM milestone is to implement independent write/read agents with separate clocking blocks, monitor analysis ports, a queue-based scoreboard, virtual sequences for asynchronous clocks, and covergroups sampled from observed transactions.

Do not call this repository “UVM verified” until the package, agents, sequences, scoreboard, tests and coverage compile and run under a named UVM simulator.
