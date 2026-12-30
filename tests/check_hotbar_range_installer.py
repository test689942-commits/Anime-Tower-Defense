from pathlib import Path
import re
import subprocess
import sys
import tempfile
root = Path(__file__).resolve().parents[1]
installer = (root / 'tools/StudioLayout.command.lua').read_text()
files = {'coordinator':'Whole Game/Game/StarterGui/GameUnitCoordinator/init.local.luau', 'range':'Whole Game/Game/StarterGui/GameUnitCoordinator/RangeVisuals.luau'}
edits = re.findall(r'\{ target = "(.*?)", before = \[==\[(.*?)\]==\], after = \[==\[(.*?)\]==\] \}', installer, re.S)
assert len(edits) == 8
olds, news = {}, {}
for name, path in files.items():
    news[name] = (root / path).read_text()
    old = news[name]
    for key, before, after in reversed(edits):
        if key == name:
            assert old.count(after) == 1, name
            old = old.replace(after, before, 1)
    olds[name] = old

def quote(value):
    for n in range(6, 15):
        eq = '=' * n
        if ']' + eq + ']' not in value:
            return '[' + eq + '[' + value + ']' + eq + ']'
    raise ValueError()

def table(name, values):
    return name + ' = {' + ','.join(key + '=' + quote(value) for key, value in values.items()) + '}\n'

prefix = 'INSTALLER=' + quote(installer) + '\n' + table('OLDS', olds) + table('NEWS', news)
exe = sys.argv[1] if len(sys.argv) > 1 else 'luau'
harness = (root / 'tests/hotbar_range_installer_harness.luau').read_text()
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / 'test.luau'
    for case in ('old', 'installed', 'custom', 'conflict', 'missingGradient', 'missingEmitter', 'missingCardGradient', 'notArchivable', 'playing'):
        path.write_text(prefix + 'CASE="' + case + '"\n' + harness)
        subprocess.run([exe, str(path)], check=True)
print('Hotbar range installer is preflighted, incremental and repeatable')
