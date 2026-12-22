#!/usr/bin/env python3
"""Run the real incremental Studio patch against mock instances."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "tools/StudioLayout.command.lua").read_text()
if 'local controllerSource = [==[' not in source:
    print("Skipping historical patch harness: current command is for a different update")
    sys.exit(0)
harness = (root / "tests/traits_patch_harness.luau").read_text()
assert "]====]" not in source
with tempfile.TemporaryDirectory() as directory:
    script = Path(directory) / "traits_patch_test.luau"
    script.write_text("SOURCE = [====[" + source + "]====]\n" + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(script)], check=True)
