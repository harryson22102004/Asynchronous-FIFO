# Asynchronous FIFO — SystemVerilog RTL and Verification

A dual-clock, power-of-two FIFO with Gray-pointer clock-domain crossing and a self-checking SystemVerilog smoke test.

## Implemented
- Parameterized payload width and FIFO depth.
- Binary pointers with Gray-coded CDC pointers.
- Two-stage synchronizers marked with `ASYNC_REG`.
- Registered full and empty flags; accepted-transfer qualifiers.
- Queue-based ordering checker and independent write/read clocks.
- Structural Python checks and GitHub Actions workflow.

## Layout
- `rtl/async_fifo.sv` — FIFO RTL.
- `tb/tb_async_fifo.sv` — directed SystemVerilog testbench.
- `uvm/` — interface stub and UVM extension notes.
- `docs/` — design contract, verification plan and results status.
- `scripts/sanity_check.py` — structural checks.

## Run
```sh
python3 scripts/sanity_check.py
make sim
```
Install Icarus Verilog for `make sim`. Concurrent SVA is guarded by `ENABLE_SVA` and is opt-in.

## Verification status
Python structural checks are executable. No HDL simulation, UVM regression, functional coverage closure, CDC sign-off or MTBF analysis is claimed. The UVM directory is an integration stub, not a completed UVM environment.

## CDC limitations
Both clock domains must be reset before traffic. Product use requires an explicit reset/flush contract, CDC analysis, Gray-bus timing constraints, synchronizer placement review and MTBF analysis. RTL simulation cannot model analog metastability.
