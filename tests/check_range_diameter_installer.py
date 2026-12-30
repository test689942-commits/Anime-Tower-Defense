from pathlib import Path
import re
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
installer = (root / 'tools/StudioLayout.command.lua').read_text()
new = (root / 'Whole Game/Game/StarterGui/GameUnitCoordinator/RangeVisuals.luau').read_text()
before = re.search(r'local before = \[==\[(.*?)\]==\]', installer, re.S).group(1)
after = re.search(r'local after = \[==\[(.*?)\]==\]', installer, re.S).group(1)
assert new.count(after) == 1
old = new.replace(after, before, 1)
harness = (root / 'tests/range_diameter_installer_harness.luau').read_text()
with tempfile.TemporaryDirectory() as directory:
    test = Path(directory) / 'test.luau'
    for case in ('old', 'installed', 'custom', 'conflict', 'duplicate', 'playing'):
        prefix = 'INSTALLER=[====[' + installer + ']====]\nOLD=[====[' + old + ']====]\nNEW=[====[' + new + ']====]\nCASE="' + case + '"\n'
        test.write_text(prefix + harness)
        subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(test)], check=True)
print('Range diameter installer preserves unrelated edits and is repeatable')
