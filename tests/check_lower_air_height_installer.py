from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
installer = (root / 'tools/StudioLayout.command.lua').read_text()
harness = (root / 'tests/lower_air_height_installer_harness.luau').read_text()
with tempfile.TemporaryDirectory() as directory:
    test = Path(directory) / 'test.luau'
    for case in ('old', 'updated', 'missing', 'mismatch', 'ambiguous', 'conflict', 'duplicate', 'playing'):
        test.write_text('INSTALLER = [====[' + installer + ']====]\nCASE = "' + case + '"\n' + harness)
        subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(test)], check=True)
print('Air-height installer validates, preserves unrelated source and is repeatable')
