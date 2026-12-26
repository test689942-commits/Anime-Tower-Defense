from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
installer = (root / "tools/StudioLayout.command.lua").read_text()
if "Before solo match launch update" not in installer:
    print("Skipping historical installer check: current command is for a different update")
    raise SystemExit(0)
expected = {
    "serverSource": root / "Whole Game/Lobby/ServerScriptService/LobbyPartyServer/init.legacy.luau",
    "configSource": root / "Whole Game/Lobby/ServerScriptService/LobbyPartyServer/PartyConfig.luau",
    "selectionSource": root / "Whole Game/Lobby/ServerScriptService/LobbyPartyServer/PartySelection.luau",
    "controllerSource": root / "Whole Game/Lobby/StarterGui/GuiAnimator/PartyController.luau",
}
blocks = re.findall(r"local (\w+Source) = \[==\[\n(.*?)\]==\]", installer, re.DOTALL)
assert len(blocks) == len(expected) and {name for name, _ in blocks} == set(expected)
for name, source in blocks:
    assert source == expected[name].read_text(), name
assert len(list((root / "tools").glob("*.command.lua"))) == 1
print("Solo match installer matches the four updated lobby scripts")
