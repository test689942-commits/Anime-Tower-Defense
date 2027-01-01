from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
lobby = root / 'Whole Game/Lobby'
system = root / 'shared/UnitSystem'
draft = system / 'Draft/LobbyUnitServer'

def wrap(name, path):
    return 'local ' + name + ' = (function()\n' + path.read_text() + '\nend)()\n'

source = wrap('config', draft / 'Config.luau')
source += wrap('UnitCatalog', system / 'UnitCatalog.luau')
source += wrap('UnitFactory', system / 'UnitFactory.luau')
source += wrap('SummonPool', system / 'SummonPool.luau')
source += wrap('Progression', lobby / 'ServerScriptService/LobbyUnitServer/Progression.luau')
transaction = (system / 'SummonTransaction.luau').read_text().replace('local SummonPool = require(script.Parent:WaitForChild("SummonPool"))', '').replace('local UnitFactory = require(script.Parent:WaitForChild("UnitFactory"))', '')
source += 'local SummonTransaction = (function()\n' + transaction + '\nend)()\n'
source += (root / 'tests/lobby_unit_backend_prelude.luau').read_text() + '\n'
server = (draft / 'init.legacy.luau').read_text()
source += server[server.index('local states, lastRequest = {}, {}'):]
source += '\n' + (root / 'tests/lobby_unit_backend_harness.luau').read_text()
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / 'test.luau'
    path.write_text(source)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(path)], check=True)
print('Lobby unit backend tests passed')
