# Lobby Studio playtest

These checks use the existing place and UI, not the separate generated lobby blockout. Runtime behavior has not yet been verified in Roblox Studio. By default Studio inventory, Gems, pity, and auto-sell settings reset on leaving/stopping Play. Live profile saving and optional isolated Studio persistence are described in `integrations/GuiAnimator/UnitsSystem/README.md`.

## Setup

1. With the prior lobby system already installed, stop Play and run the incremental `tools/StudioLayout.command.lua` sell interaction patch in the Studio Command Bar, then start a local test server with at least two players. Keep the Output window open. **Run the installer in Edit mode, not during Play.**
2. With default disposable Studio settings, confirm each player receives Level 100, 99,999 Gems, and 999,999 Coins after initialization. Verify no duplicate currency labels and no repeated reset after spending Gems.
3. Move `Workspace.LobbyTeleportPoints.Play`, `Summon`, and `Traits` to appropriate existing lobby locations. Walking into the Summon point should open its frame once, without a loading screen. Close it, step out, and walk back in. Test the three teleport buttons using the existing loading screen; teleporting to Summon should also open the frame.

Check that all six `Loadout` slots contain the authored `Unit` frame. Select units with and without traits and verify the correct icon appears in Info, inventory, and occupied hotbar slots; clear or change equipment and verify empty hotbar units hide. Confirm `LobbyTraitStatus` and old installer-created hotbar labels are gone.

## Summoning and inventory

4. With auto-sell off, note Gems and summon once. It costs 100 Gems, shows the Rewards screen, and adds one card. The first click shows all results; the second closes. Confirm the Units count increases, and the displayed rarity is separate from the independent F–S grades next to DMG, RNG, and SPA.
5. Summon 10. It costs 1,000 Gems and adds ten cards if they fit. Check all 10 rewards and inventory cards, scroll through the full collection, and confirm the bottom count matches. Check Legendary is left, Omega middle, Mythic right on the banner; rarity labels/glows should correspond.
6. Equip up to six units; check the existing hotbar and their close followers while standing, walking, turning, jumping, and respawning. Try a seventh; it should fail. Unequip and confirm the appropriate slot/follower disappears. Observe both players' followers from both clients.
7. In Units, enter Sell mode. Select some cards individually, deselect one, then hold and drag over several. Check the red rotating gradient, gray cover, and pop-in icon. Confirm the sale twice. Each selected unit refunds 50 Gems; selling equipped units removes their followers. Check cancel and closing Units without selling.

## Auto-sell and pity

8. Open Settings, scroll to the auto-sell rows and switch all rarities on. A 10-summon should cost a net 500 Gems, show ten auto-sold reward cards with the same red/gray sell styling, and add no inventory units. Switch them off and check another summon is kept. Changing the setting must not sell existing units.
9. Confirm the three pity counters update after each accepted pull. High-rarity results reset their own and lower rarity-or-better counters. Auto-sold results still count. Failed purchases and inventory-full batches must not charge Gems or advance pity. The 100/1,000/5,000 guarantees are exercised deterministically in `tests/run_unit_server_tests.py`; real long-run Studio testing requires replenishing Gems and clearing inventory.
10. Try an empty Gems balance and a full inventory. Confirm errors are understandable and no resources/units change. With the inventory full, a batch can only succeed when all units it would keep fit. Check the other player's inventory, currency, settings, and pity remain unchanged.

## UI, input, and reporting

11. Repeat selections, scrolling, Settings, and Rewards with Studio's phone and tablet emulation. Look for unreadable text, overlapping pity text, offscreen buttons, scrolling problems, hover/drag conflicts, and unresponsive clicks. The supplied older export used ImageLabels instead of banner ViewportFrames; check the actual three viewports and their temporary models.
12. Stop and restart Play to confirm default Studio session resets. For persistence, follow the separate test-experience/API-access setup in the UnitsSystem README and verify inventory, Gems, Coins, equipment, pity and auto-sell after rejoining; never use valuable live data for initial tests. Record each issue with the steps, expected/actual behavior, device, screenshot or short recording, and relevant Studio Output errors. Do not share full hierarchy exports without reviewing them for private information.

13. Confirm Quest, Codes, Profile, and Items buttons are hidden and their frames cannot be opened. Summon, Units, teleport, and Settings should remain available. Hover and click UI controls, then toggle SFX off and on; verify the temporary sounds are audible and muted correctly. Audio permissions can differ in a published experience.

14. With Play stopped after installing, inspect `StarterGui.Frames.Summon` for `LobbyPityProgress` and `LobbySummonOdds`, Settings for all seven auto-sell rows, Units for one hidden authored template (no installer-owned inventory slots), and Rewards for a hidden Possible Rewards section and one received reward template. Verify other existing elements remain present and unchanged after the update. During Play, verify only owned units have cards, adding/removing units creates/removes cards, and duplicate units retain their distinct identities. Test mouse/touch selection and two consecutive rewards reveals to check that reused slots and overlays reset properly. Confirm odds show the Studio base rates and explain that pity changes guaranteed pulls. The existing separate PlayerListClient may still clone its player rows.

### XP bar display
- Select a level 1 unit showing `0/100 XP`: its fill should be empty. Change the displayed XP text in a Studio test and confirm the fill follows it.
- For `Hud.Towers.Level`, check that the `XP` fill follows the ratio in `LevelXP` (for example `Level 100 (128K/129K)` is almost full), including when the text changes. Verify the authored `Bg` child still looks correct at empty and full sizes.
- The displayed values come from the provisional saved XP system; Story and enemy-kill rewards are not connected yet.

### Summon notifications
- In the existing place, check `StarterGui.Notifications` contains a hidden reusable toast. Reinstall and confirm it is not duplicated.
- With fewer than 100 Gems, try 1x; with fewer than 1,000 Gems, try 10x. The notification should show the server's total price and additional Gems needed, without opening Rewards or deducting Gems. Repeated clicks should replace the toast cleanly.
- Test other summon errors and a successful summon. Check the notification fits desktop and mobile screens and does not cover the existing loading screen.

### Traits and permanent progression
- In Edit mode, confirm the authored `Frames.Traits` hierarchy contains all fourteen named entries, their `TraitIcon` images, the unit preview, and `Remnant.Frame.Shard`; no root `Traits.TraitIcon` is required. Install twice and verify the authored UI and images are preserved, while animation scales and test/legacy controls are not duplicated.
- Walk onto `Workspace.LobbyTeleportPoints.Traits`, or teleport there. Click `UnitFrame`, select an inventory card, and confirm Units closes and Traits returns with the chosen copy's name, viewport, and rarity stroke/glow. Cancel a selection with X and check ordinary inventory clicks remain normal.
- Toggle the chances frame twice; confirm all fourteen entries show the server-provided provisional base percentages. With test tokens, reroll and confirm the names animate, the final trait automatically applies, and both trait icons use that entry's image with a pop. Test zero tokens and repeated clicks. Check inventory displays the applied trait and updated stats.
- Test a level 1 unit with **STUDIO: +250 XP**: it becomes level 2 with 150/200 unit XP, and a level 100 test player receives 250/10000 XP. The test button must not be visible or usable on published servers.
- In a separate test experience, check save/rejoin with a newly applied trait and a copied legacy profile containing a locked trait and pending roll. The prior trait stays, one token is refunded, and a later player-initiated reroll works without an unlock button, clearing the old lock flag. Never test migration against valuable live data.
- Story/Infinite reward grants and battle stat integration remain unimplemented. Confirm the Summon pad still works and move the Traits point to the visible pad if necessary.

### Equipped and trait indicators
- Equip several units, including duplicate names: their inventory cards should show `EQUIPPED` and their actual loadout slot number. Unequip and sell a unit and verify badges and slot numbers refresh correctly.
- Select a unit in inventory and check its current trait (or `None`) and equipped slot status. In Traits, select duplicate units and check the selected unit's slot status and current trait; rerolling should refresh the inventory detail.
- Check the new labels do not obscure the unit name, rarity, level, or sell-selection visuals at desktop and mobile sizes.

- Equip and unequip multiple copies: inventory cards should show only a small green dot when equipped, and Traits unit names should not include a slot. Roll and confirm each cycling trait and the landed trait use their authored `TraitName` colors, `TraitIcon` gradients and entry stroke colors on the text and the existing Remnant Frame Glow and UIStroke gradients; unknown or absent traits restore the default text appearance.

- Verify multiple traits with different icon gradients on the inventory cards, Units Info, all six hotbar positions, any Traits preview icon, and Shard. Test no trait, a trait without a gradient, changing traits, and unequipping. Confirm the authored Remnant Frame Glow and UIStroke retain their styling and rotation.

- Confirm trait list names Rang, Adapt, Lightning, and Acceleration while their existing icon/color entries remain unchanged. Check displayed overall odds (e.g. Powerful 28%, Adapt 6.25%, Xenith 0.50%), save/rejoin old mapped traits, and compare the displayed Damage/Range/SPA for each trait. Boss, critical, coin-generation, and placement effects require future battle integration.

- Equip six distinct units, save/rejoin with Studio saving enabled in a separate test experience, and confirm slot six and its follower persist. Unequip/sell a middle unit and verify slots compact correctly, the freed slot can be reused, and a seventh equipped unit is rejected.

- Confirm `Hud.Towers.Currency` shows the local player’s Gems, saved Coins as Gold, and Trait Tokens. Summon/sell and reroll to verify live updates, test missing/replaced leaderstats and rejoin with Studio saving enabled, and check two players do not see each other’s HUD values. The player list should retain People, Level, and Playtime without any Gems/Coins columns or headers.

- Enter sell mode and select inventory cards; confirm the supplied coin image replaces the check mark and the overlay and pop animation still work. Auto-sell a summon and confirm received cards use the same coin image. Confirm the image loads in the published experience.

- Confirm selected inventory and auto-sold reward coin icons are larger and centered, without clipping or disrupting the pop animation.

- Confirm only one installer-owned `LobbyReceivedSlot` template remains in Edit mode. Summon once and ten times, including auto-sold rewards, then repeat: received clones should match the result count, preserve the template sell icon and size, and disappear after closing. Check the two-click reveal and that unrelated authored reward elements remain untouched.

- Confirm Possible Rewards does not appear or allocate cards during a reveal; only the received rewards appear. Test 1x and 10x, two-click reveal, auto-sell, and a second summon after closing.

- With one and six equipped followers, compare jitter at rest, slow walking, running, sharp turns, uneven floors, jumping and teleporting. Repeat with two clients and varying frame rates; check followers remain grounded, preserve their horseshoe, and switch smoothly between idle and walking.

- In Studio Edit mode, inspect `StarterGui.Frames.Party` at different aspect ratios. Story and Infinite, three placeholder chapters, difficulty choices, reward tiles and Start/Close are layout-only; no Event/Raid or match/reward mechanics are implemented. The menu coordinator hides it during Play until navigation is wired.

- Confirm inventory and 1x/10x summon rewards clone `Assets.UITemp.UnitTemp`, use `Units obtained`, show shared rarity gradients and the authored Equipped label, and apply/restore `UIGradient.Sell` and the resized icon for selling and auto-sold rewards. Test trait icons, six hotbar slots, repeated reveals, and leave Items, `secret` and Reward-Mini Pop UP untouched.

- Confirm selected inventory cards and auto-sold units obtained animate the shared Sell gradient. Drag from an unselected card to select, then from a selected card to deselect across a mixture of cards; test mouse and touch, revisiting cards, cancel, confirmation, and a second reveal. Check normal rarity styling and the existing sell icon return correctly.
