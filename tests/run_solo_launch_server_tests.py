from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
base = root / "Whole Game/Lobby/ServerScriptService/LobbyPartyServer"
files = {"SERVER": "init.legacy.luau", "CONFIG": "PartyConfig.luau", "SELECTION": "PartySelection.luau"}
harness = (root / "tests/solo_launch_server_harness.luau").read_text()
source = "".join(name + " = [====[" + (base / path).read_text() + "]====]\n" for name, path in files.items())
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / "solo_launch_test.luau"
    path.write_text(source + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True)
