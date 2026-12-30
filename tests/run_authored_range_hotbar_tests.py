from pathlib import Path
import subprocess
import sys
import tempfile
root = Path(__file__).resolve().parents[1]
base = root / 'Whole Game/Game/StarterGui/GameUnitCoordinator'
coordinator = (base / 'init.local.luau').read_text()
coordinator = coordinator[coordinator.index('local function text('):coordinator.index('\nlocal function refresh()')]
for source, harness in ((base.joinpath('RangeVisuals.luau').read_text(), 'authored_range_harness.luau'), (coordinator, 'hotbar_rarity_harness.luau')):
    with tempfile.TemporaryDirectory() as directory:
        test = Path(directory) / 'test.luau'
        test.write_text('SOURCE=[====[' + source + ']====]\n' + (root / 'tests' / harness).read_text())
        subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(test)], check=True)
print('Authored range sizes, lifecycle, and match hotbar rarity gradients passed')
