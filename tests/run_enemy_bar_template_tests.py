from pathlib import Path
import subprocess
import sys
import tempfile
root=Path(__file__).resolve().parents[1]
source=(root/'Whole Game/Game/ServerScriptService/EnemySpawner.legacy.luau').read_text()
source=source[source.index('local function prepareEnemy('):source.index('\n--// Boss Spawning')]
harness=(root/'tests/enemy_bar_template_harness.luau').read_text()
with tempfile.TemporaryDirectory() as d:
    path=Path(d)/'test.luau';path.write_text('PREPARE = [====['+source+']====]\n'+harness)
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(path)],check=True)
print('Each spawned enemy receives an independent clone of the shared health bar')
