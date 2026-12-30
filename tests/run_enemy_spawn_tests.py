from pathlib import Path
import subprocess
import sys
import tempfile
root=Path(__file__).resolve().parents[1]
source=(root/'Whole Game/Game/ServerScriptService/EnemySpawner.legacy.luau').read_text()
assert 'local AIR_HEIGHT = 4' in source
boss=source[source.index('local function spawnBoss('):source.index('\nlocal function despawnBoss()')]
swarm=source[source.index('local function spawnSwarmEnemy('):source.index('\n--// Match Waves')]
harness=(root/'tests/enemy_spawn_harness.luau').read_text()
with tempfile.TemporaryDirectory() as d:
    path=Path(d)/'test.luau';path.write_text('BOSS = [====['+boss+']====]\nSWARM = [====['+swarm+']====]\n'+harness)
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'luau',str(path)],check=True)
print('Scaled enemy and boss health is initialized before replication and combat tracking')
