from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
rtl = (root / "rtl/async_fifo.sv").read_text()
tb = (root / "tb/tb_async_fifo.sv").read_text()
checks = {
    "binary-to-gray conversion": "bin_to_gray" in rtl,
    "read-pointer two-flop synchronizer": all(x in rtl for x in ("rd_gray_wr_sync1", "rd_gray_wr_sync2")),
    "write-pointer two-flop synchronizer": all(x in rtl for x in ("wr_gray_rd_sync1", "wr_gray_rd_sync2")),
    "full and empty next-state logic": "full_next" in rtl and "empty_next" in rtl,
    "write acceptance gates memory write": "if (wr_accept) mem" in rtl,
    "read acceptance gates memory read": "if (rd_valid) rd_data" in rtl,
    "reference queue scoreboard": "expected[$]" in tb and "expected.pop_front()" in tb,
    "independent clock periods": "always #5 wr_clk" in tb and "always #7 rd_clk" in tb,
    "pointer wraparound stimulus": "4*D" in tb,
}
for name, ok in checks.items():
    print(f"{'PASS' if ok else 'FAIL'}: {name}")
if not all(checks.values()):
    sys.exit(1)
print(f"{len(checks)} structural checks passed; this is not an HDL simulation.")
