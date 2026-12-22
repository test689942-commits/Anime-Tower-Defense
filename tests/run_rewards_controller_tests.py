#!/usr/bin/env python3
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
units = root / "integrations/GuiAnimator/UnitsSystem"
harness = (root / "tests/rewards_controller_harness.luau").read_text()
with tempfile.TemporaryDirectory() as directory:
    script = Path(directory) / "rewards_controller_test.luau"
    script.write_text("CARDS_SOURCE = [====[" + (units / "RewardCards.lua").read_text() + "]====]\nCONTROLLER_SOURCE = [====[" + (units / "RewardsController.lua").read_text() + "]====]\n" + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(script)], check=True)
