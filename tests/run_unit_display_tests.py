#!/usr/bin/env python3
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
gui = root / "integrations/GuiAnimator/UnitsSystem"
inventory = (gui / "InventoryController.lua").read_text()
hotbar = inventory.split("\tlocal function renderHotbar()", 1)[1].split("\n\tlocal function render()", 1)[0]
hotbar = "local function renderHotbar()" + hotbar
icons = (gui / "TraitIcons.lua").read_text()
harness = (root / "tests/unit_display_harness.luau").read_text()
with tempfile.TemporaryDirectory() as directory:
    script = Path(directory) / "unit_display_test.luau"
    script.write_text("ICONS_SOURCE = [====[" + icons + "]====]\nHOTBAR_SOURCE = [====[" + hotbar + "]====]\n" + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(script)], check=True)
