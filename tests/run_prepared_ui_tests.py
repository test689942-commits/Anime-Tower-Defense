#!/usr/bin/env python3
"""Run the historical full installer's preflight and UI preparation code with mock Studio instances."""
from pathlib import Path
import subprocess
import sys
import tempfile
root = Path(__file__).resolve().parents[1]
installer = (root / "tests/fixtures/legacy_full_installer.txt").read_text()
preflight = installer.split("-- Validate prepared-UI prerequisites before modifying the place.\n", 1)[1].split("local history = game:GetService", 1)[0]
setup = installer.split("-- Prepare all lobby UI once in Edit mode; runtime only updates these instances.\n", 1)[1].split("-- Preserve unfinished menu frames", 1)[0]
def literal(source):
    assert "]====]" not in source
    return "[====[" + source + "]====]"
script = "PREFLIGHT_SOURCE = " + literal(preflight) + "\nUI_SETUP_SOURCE = " + literal(setup) + "\n" + (root / "tests/prepared_ui_harness.luau").read_text()
with tempfile.TemporaryDirectory() as directory:
    file = Path(directory) / "prepared_ui_test.luau"
    file.write_text(script)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(file)], check=True)
