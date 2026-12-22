#!/usr/bin/env python3
"""Guard our runtime modules against creating or cloning UI objects.

Allowed clones are 3D models and the explicitly authorized inventory and received reward card templates.
This cannot inspect or constrain the user's separate pre-existing Studio scripts.
"""
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1] / "integrations/GuiAnimator"
allowed_instances = {"Sound", "BindableEvent", "WorldModel", "Camera", "AnimationController", "Animator", "Animation", "Folder"}
allowed_clones = {
    "UnitsSystem/InventoryController.lua": 1,
    "UnitsSystem/Followers.lua": 1,
    "UnitsSystem/InventoryCards.lua": 1,
    "UnitsSystem/RewardCards.lua": 1,
}
for path in root.rglob("*.lua"):
    rel = path.relative_to(root).as_posix()
    if "/Vendor/" in "/" + rel or path.name.endswith(".server.lua") or rel == "UnitsSystem/LobbyProfile.lua":
        continue
    source = path.read_text()
    classes = re.findall(r'Instance\.new\(\s*["\']([^"\']+)["\']', source)
    assert len(classes) == len(re.findall(r'Instance\.new\s*\(', source)), f"Dynamic Instance.new not allowed in {rel}"
    for class_name in classes:
        assert class_name in allowed_instances, f"Unexpected runtime instance {class_name} in {rel}"
    clones = len(re.findall(r':Clone\s*\(', source))
    assert clones == allowed_clones.get(rel, 0), f"Unexpected runtime Clone in {rel}"
print("Runtime GUI modules create no UI via Instance.new; only authorized inventory/reward card templates and 3D models are cloned")
