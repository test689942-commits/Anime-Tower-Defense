from pathlib import Path
import re
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
installer = (root / 'tools/StudioLayout.command.lua').read_text()
new = (root / 'Whole Game/Game/StarterGui/GameUnitCoordinator/init.local.luau').read_text()
edits = re.findall(r'\{ before = \[==\[(.*?)\]==\], after = \[==\[(.*?)\]==\] \}', installer, re.S)
assert len(edits) == 3
old = new
for before, after in reversed(edits):
    assert old.count(after) == 1
    old = old.replace(after, before, 1)
harness = (root / 'tests/hotbar_rotation_installer_harness.luau').read_text()
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / 'test.luau'
    for case in ('old', 'installed', 'custom', 'conflict', 'duplicate', 'playing'):
        prefix = 'INSTALLER=[====[' + installer + ']====]\nOLD=[====[' + old + ']====]\nNEW=[====[' + new + ']====]\nCASE="' + case + '"\n'
        path.write_text(prefix + harness)
        subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(path)], check=True)
print('Hotbar rotation installer preserves unrelated changes and is repeatable')
