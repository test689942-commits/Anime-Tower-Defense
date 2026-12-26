from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
installer = (root / "tools/StudioLayout.command.lua").read_text()
expected = {
    "spawnerSource": root / "Whole Game/Game/ServerScriptService/EnemySpawner.legacy.luau",
    "effectsSource": root / "Whole Game/Game/StarterPlayerScripts/SpawnEffects.local.luau",
}
blocks = re.findall(r"local (\w+Source) = \[==\[\n(.*?)\]==\]", installer, re.DOTALL)
assert len(blocks) == len(expected) and {name for name, _ in blocks} == set(expected)
for name, source in blocks:
    assert source == expected[name].read_text(), name
assert len(list((root / "tools").glob("*.command.lua"))) == 1
print("Game path installer matches the two changed scripts")
