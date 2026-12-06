IVERILOG ?= iverilog
VVP ?= vvp
.PHONY: all test sanity reference sim lint clean
all: test
test: sanity sim
sanity:
	python3 scripts/sanity_check.py
reference:
	python3 scripts/reference_model.py
sim:
	mkdir -p results
	$(IVERILOG) -g2012 -Wall -s tb_async_fifo -o results/fifo.vvp rtl/async_fifo.sv tb/tb_async_fifo.sv
	$(VVP) results/fifo.vvp
lint:
	$(IVERILOG) -g2012 -Wall -tnull rtl/async_fifo.sv
clean:
	rm -rf results
