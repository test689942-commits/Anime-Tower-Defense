#!/usr/bin/env python3
"""Exercise the actual XP bar module against lightweight GUI mocks."""
from pathlib import Path
import subprocess
import sys
import tempfile
root = Path(__file__).resolve().parents[1]
source = (root / 'integrations/GuiAnimator/XPBars.lua').read_text()
harness = (root / 'tests/xp_bars_harness.luau').read_text()
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / 'xp_test.luau'
    path.write_text('SOURCE = [====[' + source + ']====]\n' + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(path)], check=True)
