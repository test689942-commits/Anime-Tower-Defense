from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
files = {
    "SERVER": "Whole Game/Game/ServerScriptService/EnemySpawner.legacy.luau",
    "EFFECTS": "Whole Game/Game/StarterPlayerScripts/SpawnEffects.local.luau",
}
harness = (root / "tests/game_map_paths_harness.luau").read_text()
source = "".join(name + " = [====[" + (root / path).read_text() + "]====]\n" for name, path in files.items())
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / "game_paths_test.luau"
    path.write_text(source + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True)
