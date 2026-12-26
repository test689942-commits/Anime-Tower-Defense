from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "tools/StudioLayout.command.lua").read_text()
if "Before solo match launch update" not in source:
    print("Skipping historical patch harness: current command is for a different update")
    sys.exit(0)
harness = (root / "tests/solo_launch_patch_harness.luau").read_text()
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / "patch_test.luau"
    path.write_text("SOURCE = [====[" + source + "]====]\n" + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True)
