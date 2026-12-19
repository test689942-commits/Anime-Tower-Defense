# Existing PlayerList integration

The UI and original PlayerListSystem stay in Studio. With the supplied original scripts already installed, stop Play and run `tools/UpdatePlayerList.command.lua` in the Studio Command Bar. It updates Config to disable Studio preview names, softens the Jitter and Ripple motions in the supplied WaveText, and adds the two currency scripts. The installer checks exact source snippets and existing script names first; if your scripts differ, it stops rather than guessing or overwriting them. Back up the place first.

`CurrencyStats.server.lua` creates missing `leaderstats.Gems` and `leaderstats.Coins` IntValues, starting at zero. They are server-owned and session-only, and existing values are left alone. Replace this with profile data later; do not create a competing second currency source.

`CurrencyRows.client.lua` attaches two live labels to real-player rows created by the existing Controller. It handles stat creation/replacement and disconnects listeners when a row is destroyed. The lower-right placement is a starting point; adjust `container.Position`, `container.Size`, and `TextSize` to fit your Studio UI. It does not modify the GUI templates. It expects the PlayerList tree in the supplied Controller and `Row_<UserId>` names. Studio preview dummies are turned off by the Config edit. No UI objects are committed here.

The two bootstrap scripts and MenuController are reference copies; do not install duplicates if yours already exist. The provided Controller, PlayerListService, Config, Themes, Animator, WaveText, SparkleEmitter, camera and Utilities modules are still required in Studio; they are not included as full source copies in this integration. The user supplied them in chat, but this patch only contains the integration and installer, not a complete export of the original scripts.

## Smoke test in Studio

1. Run the installer in Edit mode and check Output. Play with two players; only real players appear (no preview names).
2. Under each server-side player, check `leaderstats.Gems` and `Coins` start at 0, and change one value. Its row should update without affecting the other player. Leave/rejoin to confirm the temporary values reset.
3. Check text motion, row removal, respawn and scroll. Adjust currency placement if it overlaps your layout. If your UI uses existing balances or a profile service, replace the temporary stats script rather than running both.
