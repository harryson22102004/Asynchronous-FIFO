IVERILOG ?= iverilog
VVP ?= vvp
.PHONY: sim lint sanity clean
sanity:
	python3 scripts/sanity_check.py
sim:
	mkdir -p results
	$(IVERILOG) -g2012 -o results/fifo.vvp rtl/async_fifo.sv tb/tb_async_fifo.sv
	$(VVP) results/fifo.vvp
lint:
	$(IVERILOG) -g2012 -tnull rtl/async_fifo.sv
clean:
	rm -rf results
