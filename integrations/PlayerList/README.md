# Existing PlayerList integration

The UI and original PlayerListSystem stay in Studio. The source here contains optional currency integration scripts and reference bootstrap scripts; copy them into the appropriate locations manually if needed. Existing Studio scripts and GUI objects are not changed by this repository.

`CurrencyStats.server.lua` creates missing `leaderstats.Gems` and `leaderstats.Coins` IntValues, starting at zero. They are server-owned and session-only, and existing values are left alone. Replace this with profile data later; do not create a competing second currency source.

`CurrencyRows.client.lua` attaches two live labels to real-player rows created by the existing Controller. It handles stat creation/replacement and disconnects listeners when a row is destroyed. It lays out People, Level, Gems, Coins, and Playtime as five columns with matching headers. Adjust the shared `columns` table if the Studio layout has different padding. It changes the local runtime UI, not the saved templates. It expects the PlayerList tree in the supplied Controller and `Row_<UserId>` names. Studio preview dummies are turned off by the Config edit. No UI objects are committed here.

The two bootstrap scripts and MenuController are reference copies; do not install duplicates if yours already exist. The provided Controller, PlayerListService, Config, Themes, Animator, WaveText, SparkleEmitter, camera and Utilities modules are still required in Studio; they are not included as full source copies in this integration. The user supplied them in chat, but this patch only contains the integration and installer, not a complete export of the original scripts.

## Smoke test in Studio

1. Run the installer in Edit mode and check Output. Play with two players; only real players appear (no preview names).
2. Under each server-side player, check `leaderstats.Gems` and `Coins` start at 0, and change one value. Its row should update without affecting the other player. Leave/rejoin to confirm the temporary values reset.
3. Check text motion, row removal, respawn and scroll. Adjust currency placement if it overlaps your layout. If your UI uses existing balances or a profile service, replace the temporary stats script rather than running both.

The installed PlayerListCurrency module reuses an existing Gems/Coins text label in each row and wires each row only once. If older code left identically named `LobbyGems` or `LobbyCoins` duplicates, it hides the extras at runtime without deleting Studio objects. If a legacy `LobbyCurrencyRows` LocalScript exists directly under PlayerList, the installer disables it to prevent a second updater.
