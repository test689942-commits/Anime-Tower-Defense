# Island Whale mini-boss

Stop Play and run `tools/StudioLayout.command.lua` in the game place's Edit-mode Command Bar. It validates `ReplicatedStorage.Assets.Models.Enemies["Island Whale"]`, its Humanoid and either HumanoidRootPart or RootPart, and the animation hierarchy before applying any changes. It incrementally patches EnemySpawner, EnemyMovement, the EnemyHealthBars module and the game `gameSpawnEnemy` command definition; it creates `ReplicatedStorage.Assets.Animations.Enemies["Mini Bosses"]["Island Whale"]` as an Animation with ID `rbxassetid://82395487200370` if absent. It leaves an existing matching animation untouched and aborts on conflicting instances or animation IDs.

- Start a solo Chapter 1 match. One Island Whale spawns at the start of wave 8. Its provisional stats are speed 3 and base health 1,200 before wave and difficulty scaling: Normal wave 8 is 2,208 HP. The wave's regular enemies still spawn.
- The installer leaves the Studio model untouched. The spawned clone accepts `RootPart` and renames it to `HumanoidRootPart` for the existing movement system; without a Head, its health bar attaches to the root. Check the health-bar placement in Studio.
- It is an air enemy: verify ground-only attacks cannot target or damage it, hybrid/air-capable attacks can, its health bar works, and its walk animation plays on its rig. Actual animation ownership, permissions and rig compatibility require Studio verification.
- Verify it follows the main path at an appropriate height; a leak damages the base like other enemies, and defeating or clearing it removes it normally. Check 1x/2x/3x motion and animation.
- Lose or win and Retry: the mini-boss should spawn once again on wave 8, without old enemies or duplicate mini-bosses carrying over. Test Hard/Extreme scaling and ensure Queen Ghoul still appears on wave 15.
- The owner can test it earlier with `spawnEnemy "Island Whale" 1` after starting a match. Cmdr-spawned whales use current-wave health scaling.

No other interface, asset or lobby change is needed. The ID is installed in Studio, not in the GitHub placeholder asset folder. If the installer reports a conflict, stop and share the exact Output message rather than overwriting the conflicting instance.
