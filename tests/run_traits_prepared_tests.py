#!/usr/bin/env python3
from pathlib import Path
import subprocess
import sys
import tempfile
root = Path(__file__).resolve().parents[1]
installer = (root / "tests/fixtures/legacy_full_installer.txt").read_text()
preflight = 'local traitsFrame = assert(gui:FindFirstChild("Traits")' + installer.split('local traitsFrame = assert(gui:FindFirstChild("Traits")', 1)[1].split('local notificationGui = starterGui:', 1)[0]
create = 'if not rollScale then' + installer.split('if not rollScale then', 1)[1].split('local controller = Instance.new("LocalScript")', 1)[0]
harness = (root / "tests/traits_prepared_harness.luau").read_text()
with tempfile.TemporaryDirectory() as directory:
    script = Path(directory) / "traits_prepared_test.luau"
    script.write_text("PREFLIGHT = [====[" + preflight + "]====]\nCREATE = [====[" + create + "]====]\n" + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(script)], check=True)
