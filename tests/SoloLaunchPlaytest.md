# Solo match launch: published playtest

This documents the first connection milestone, not a complete match system. The original lobby installer has been superseded: `tools/StudioLayout.command.lua` now contains the later game map-path update and must be run in the game place, not the lobby.

## Install

1. The earlier lobby update replaces `LobbyPartyServer`, `PartyConfig`, `PartySelection` and `GuiAnimator.PartyController`; it has already been delivered separately. Do not use the current game-path installer to install it.
2. Publish the updated lobby place `110906534535723`. Confirm the game place `87309381238658` is published as an additional place in the **same experience**, and that the game contains its existing map, paths, enemy assets and scripts.
3. Place-to-place teleports do not work in Studio play tests. Launch the published experience in the Roblox app with a permitted account instead.

## Verify

- Choose Chapter 1, Story and Normal, then Play. The authored loading screen should appear and the player should arrive in a newly reserved server of the game place.
- Try Chapter 2, Chapter 3, Infinite, Hard and Expert. Play should explain that only the test selection is available; no teleport should occur. Reward values are previews only.
- Try rapid repeat clicks. Only one launch should be requested. A failed or timed-out teleport should close the loading screen, show an error and allow a retry.
- With two permitted accounts, launch independently and confirm they arrive in different private servers.
- Verify normal lobby profiles still load and save when leaving and returning. Use a disposable test account; do not assume persistence is verified until tested in Roblox.

## Not implemented in this milestone

- Returning from game to lobby, multiplayer parties, unit placement or transferring/loading equipped units into the game.
- Match result detection, progress or payout. Selection metadata is passed for future development but the current game scripts do not consume it, and it must not be trusted to grant rewards.
- Story/Infinite rules and difficulty scaling. The existing game spawner still has its own `StartWaves` trigger; arriving alone does not implement a full match.
