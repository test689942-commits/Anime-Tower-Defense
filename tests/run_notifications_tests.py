#!/usr/bin/env python3
from pathlib import Path
import subprocess, sys, tempfile
root = Path(__file__).resolve().parents[1]
source = (root / 'integrations/GuiAnimator/Notifications.lua').read_text()
harness = (root / 'tests/notifications_harness.luau').read_text()
installer = (root / 'tools/StudioLayout.command.lua').read_text()
preflight = installer.split('local notificationGui = starterGui:FindFirstChild("Notifications")', 1)[1].split('-- Validate prepared-UI prerequisites', 1)[0]
preflight = 'local notificationGui = starterGui:FindFirstChild("Notifications")' + preflight

with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / 'notification_test.luau'
    path.write_text('SOURCE = [====[' + source + ']====]\nPREFLIGHT = [====[' + preflight + ']====]\n' + harness)
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else 'luau', str(path)], check=True)
