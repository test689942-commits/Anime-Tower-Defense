#!/usr/bin/env python3
"""Run the real SellVisual module against prebuilt UI mocks; not a Studio substitute."""
from pathlib import Path
import subprocess
import sys
import tempfile
root = Path(__file__).resolve().parents[1]
source = (root / "integrations/GuiAnimator/UnitsSystem/SellVisual.lua").read_text()
assert "]====]" not in source
script = "SELL_VISUAL_SOURCE = [====[" + source + "]====]\n" + (root / "tests/sell_visual_harness.luau").read_text()
with tempfile.TemporaryDirectory() as directory:
    file = Path(directory) / "sell_visual_test.luau"
    file.write_text(script)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(file)], check=True)
