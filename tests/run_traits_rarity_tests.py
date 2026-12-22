#!/usr/bin/env python3
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "integrations/GuiAnimator/UnitsSystem/TraitsRarityPreview.lua").read_text()
harness = (root / "tests/traits_rarity_harness.luau").read_text()
with tempfile.TemporaryDirectory() as directory:
    script = Path(directory) / "rarity_test.luau"
    script.write_text("SOURCE = [====[" + source + "]====]\n" + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(script)], check=True)
