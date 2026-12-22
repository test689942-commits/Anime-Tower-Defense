#!/usr/bin/env python3
"""Run actual UnitServer Luau against lightweight Roblox mocks; not a Studio substitute.

Usage: python3 tests/run_unit_server_tests.py /path/to/luau
"""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
unit = root / "integrations/GuiAnimator/UnitsSystem"
harness = (root / "tests/unit_server_harness.luau").read_text()
def literal(source):
    assert "]====]" not in source
    return "[====[" + source + "]====]"
script = "SERVER_SOURCE = " + literal((unit / "UnitServer.server.lua").read_text())
script += "\nPROGRESSION_SOURCE = " + literal((unit / "Progression.lua").read_text())
script += "\nCONFIG_SOURCE = " + literal((unit / "Config.lua").read_text())
script += "\nLOBBY_PROFILE_SOURCE = " + literal((unit / "LobbyProfile.lua").read_text()) + "\n" + harness
with tempfile.TemporaryDirectory() as directory:
    file = Path(directory) / "unit_server_test.luau"
    file.write_text(script)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(file)], check=True)
