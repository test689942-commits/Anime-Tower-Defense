#!/usr/bin/env python3
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "integrations/GuiAnimator/UnitsSystem/TraitsController.lua").read_text()
harness = (root / "tests/traits_ui_harness.luau").read_text()
icons = (root / "integrations/GuiAnimator/UnitsSystem/TraitIcons.lua").read_text()
indicators = (root / "integrations/GuiAnimator/UnitsSystem/UnitIndicators.lua").read_text()
with tempfile.TemporaryDirectory() as directory:
    script = Path(directory) / "traits_ui_test.luau"
    script.write_text("SOURCE = [====[" + source + "]====]\nICONS = [====[" + icons + "]====]\nINDICATORS = [====[" + indicators + "]====]\n" + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(script)], check=True)
