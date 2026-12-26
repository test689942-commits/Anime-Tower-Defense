# Game map path correction

Run `tools/StudioLayout.command.lua` in **Edit mode in the game place**, not the lobby. Back up custom edits to `ServerScriptService.EnemySpawner` and `StarterPlayer.StarterPlayerScripts.SpawnEffects` first; those two sources are replaced. The installer verifies `Workspace.Map.Paths["1"]`, `Workspace.Map.Paths["2"]` and `Workspace.Map.Path` before writing, and leaves the map, UI, models and other scripts untouched.

The spawner now reads both waypoint folders under `Workspace.Map.Paths`. Spawn effects read `Workspace.Map.Path`. The spawner accepts the existing `PathVisualizer` in `ReplicatedStorage` or `Workspace`; it does not create a replacement.

The installer reports editable properties and script sources referencing asset `203785492` without changing those assets. Search results are limited to the first 30. A missing reference can still be inserted at runtime or stored in a property not covered by the scan.

In Studio, press Play and inspect Output. Confirm that `ActiveEnemies`, `PreloadBossAssets`, `EnemyCorners`, the preview and Start button initialize, and that both main and branch spawn particles work. The missing `Paths` wait previously blocked the creation of several of these objects, but additional missing assets can still cause separate waits. If the installer warns that `PathVisualizer` is missing, locate it before attempting a full path-preview test. Verify the mismatched asset's actual type and replace or correct its relevant property manually only after identifying it. Publish the game place and test a lobby-to-game teleport in the Roblox app after Studio testing.
