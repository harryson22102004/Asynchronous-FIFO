# Verification results

## Included automated checks

- Python Gray-to-binary round-trip checks across pointer widths 3 through 9.
- One-bit Gray transition checks including pointer wrap.
- Full-comparator checks for a write pointer exactly one FIFO depth ahead.
- Self-checking RTL simulation with separate write/read clocks, queue scoreboard, fill/drain, rejected full/empty operations, concurrent deterministic pseudo-random traffic, pointer wrap and coordinated reset recovery.
- GitHub Actions workflow for Python checks and Icarus Verilog simulation.

## Evidence and limitations

Wait for the latest GitHub Actions Icarus job before claiming simulation success. Python checks validate pointer mathematics; they do not test the RTL implementation. RTL simulation does not model metastability and is not CDC sign-off. No UVM regression, formal proof, synthesis, timing, area, power, MTBF or PPA results are claimed.

## Reproduce

    python3 scripts/reference_model.py
    python3 scripts/sanity_check.py
    make sim

For an engineering sign-off, record tool versions, simulator logs, seed/traffic counts, CDC constraints and implementation-aware CDC/MTBF reports.
