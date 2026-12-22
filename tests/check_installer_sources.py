#!/usr/bin/env python3
"""Check the current incremental patch embeds only its intended sources."""
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
gui = root / "integrations/GuiAnimator"
installer = (root / "tools/StudioLayout.command.lua").read_text()
expected = {
    "sharedSource": root / "integrations/GuiAnimator/Shared.lua",
    "sellVisualSource": root / "integrations/GuiAnimator/UnitsSystem/SellVisual.lua",
    "sellControllerSource": root / "integrations/GuiAnimator/UnitsSystem/SellController.lua",
    "rewardsSource": root / "integrations/GuiAnimator/UnitsSystem/RewardsController.lua",
}
blocks = re.findall(r"local (\w+Source) = \[==\[\n(.*?)\]==\]", installer, re.DOTALL)
assert len(blocks) == len(expected) and {name for name, _ in blocks} == set(expected)
for name, source in blocks:
    assert source == expected[name].read_text(), f"Out-of-date patch source: {name}"
assert len(list((root / "tools").glob("*.command.lua"))) == 1
print(f"Incremental patch matches {len(blocks)} relevant source files; one command file")
