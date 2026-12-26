from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "Whole Game/Lobby/StarterGui/GuiAnimator/PartyController.luau").read_text()
harness = (root / "tests/solo_launch_client_harness.luau").read_text()
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / "client_test.luau"
    path.write_text("SOURCE = [====[" + source + "]====]\n" + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True)
