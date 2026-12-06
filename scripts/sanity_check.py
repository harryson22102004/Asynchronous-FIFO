#!/usr/bin/env python3
"""Repository integrity checks; they do not model analog metastability or prove CDC safety."""
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
rtl = (ROOT / "rtl/async_fifo.sv").read_text()
tb = (ROOT / "tb/tb_async_fifo.sv").read_text()
checks = {
    "binary-to-Gray conversion": "bin_to_gray" in rtl,
    "Gray-to-binary conversion": "gray_to_bin" in rtl,
    "two-flop read-pointer synchronizer": "rd_gray_wr_sync1" in rtl and "rd_gray_wr_sync2" in rtl,
    "two-flop write-pointer synchronizer": "wr_gray_rd_sync1" in rtl and "wr_gray_rd_sync2" in rtl,
    "synchronizer attributes": rtl.count('ASYNC_REG = "TRUE"') == 4,
    "standard top-two-bit full compare": "full_compare[PTR_WIDTH-1 -: 2]" in rtl,
    "registered empty/full flags": "full <= full_next" in rtl and "empty <= empty_next" in rtl,
    "write/read acceptance gating": "wr_en && !full" in rtl and "rd_en && !empty" in rtl,
    "independent clock periods": "always #5 wr_clk" in tb and "forever #7 rd_clk" in tb,
    "queue reference scoreboard": "expected.push_back" in tb and "expected.pop_front" in tb,
    "coordinated reset recovery test": "coordinated reset" in tb,
}
for name, passed in checks.items():
    print(f"{'PASS' if passed else 'FAIL'}: {name}")
if not all(checks.values()):
    sys.exit(1)
subprocess.run([sys.executable, str(ROOT / "scripts/reference_model.py")], check=True)
print(f"PASS: {len(checks)} structural checks; Python Gray-pointer model passed")
