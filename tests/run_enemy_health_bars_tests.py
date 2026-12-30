from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / 'Whole Game/Game/StarterGui/GameUnitCoordinator/EnemyHealthBars.luau').read_text()
harness = (root / 'tests/enemy_health_bars_harness.luau').read_text()
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / 'bars.luau'
    path.write_text('SOURCE = [====[' + source + ']====]\n' + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(path)], check=True)
print('Authored enemy bar health, lag tween, labels, and cleanup checks passed')
