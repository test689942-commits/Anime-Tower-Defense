from pathlib import Path
import subprocess
import sys
import tempfile
root = Path(__file__).resolve().parents[1]
source = (root / 'Whole Game/Game/ServerScriptService/EnemySpawner.legacy.luau').read_text()
source = source[source.index('--// Match Waves'):]
harness = (root / 'tests/match_waves_harness.luau').read_text()
for scenario in ('win', 'lose', 'immediate', 'timeout', 'hard', 'extreme', 'admin', 'retry'):
    with tempfile.TemporaryDirectory() as d:
        path = Path(d) / 'test.luau'
        path.write_text('WAVES = [====[' + source + ']====]\nSCENARIO = "' + scenario + '"\n' + harness)
        subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(path)], check=True)
print('Waves advance immediately or after timeout, final victory waits, and enemy leaks cause defeat')
