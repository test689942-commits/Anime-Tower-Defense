# Anime Defense — Lobby framework

A Roblox Studio lobby blockout and server-side foundation based on the supplied design document. This is **only the lobby**: no ScreenGuis, prompts, client remotes, battles, summoning, persistence, matchmaking, or other feature implementations are included.

## Install in Studio

**Command Bar (quick setup):** Open a place in Roblox Studio, stop Play mode, then enable **View → Command Bar**. Copy the entire `tools/InstallLobby.command.lua` file, paste it into the Command Bar, and run it. It creates all folders and scripts with their source. Press Play to generate the temporary lobby world. The installer checks for existing target scripts and cancels before making changes rather than overwriting them; remove those scripts manually if you want a fresh install. Existing unrelated objects are preserved. The installer is a snapshot of the source files; update it whenever the source changes.

**With Rojo:** Run `rojo serve default.project.json` from this folder and connect using the Rojo Studio plugin. Alternatively, build a place with `rojo build default.project.json -o Lobby.rbxlx` and open it in Studio. This project maps only the two folders shown below; use a new place or merge carefully into an existing one.

**Without Rojo:** Create the following instances and paste each file's contents into the corresponding script. Names and hierarchy matter.

```text
ReplicatedStorage
  Lobby (Folder)
    LobbyConfig (ModuleScript)
    UnitData (ModuleScript)
    UnitClassifications (ModuleScript)
    Units (Folder)
      Rarities (ModuleScript)
      StatTiers (ModuleScript)
      Definitions (Folder)
        TrainingFighter (ModuleScript)
ServerScriptService
  Lobby (Folder)
    Bootstrap (Script)          <- Bootstrap.server.lua
    LobbyService (ModuleScript)
    LobbyWorld (ModuleScript)
```

Press Play. The server creates `Workspace.LobbyWorld`, a floor, spawn, and eleven named placeholder station blocks. They are intentionally non-interactive and have `DestinationId` and `UnlockLevel` attributes for future integrations. If a `LobbyWorld` already exists, generation is skipped, so a designer can replace the blockout without it being overwritten. Remove a default Baseplate/SpawnLocation if it interferes. The generated world is runtime-only; build your permanent lobby in Studio if desired.

## Extending the framework

`LobbyConfig` lists the document's main lobby destinations and game modes. Unlocks explicitly mentioned in player progression are represented; other level-1 values are provisional. Advanced challenges unlock at level 40; the general Challenge entry is provisional. Modes are metadata only.

`LobbyService` is a server-only module. Trusted server systems can register a destination handler and call `Open(player, destinationId)`; `CanAccess` validates the connected player, destination and authoritative level. Calls return `false` with `InvalidPlayer`, `UnknownDestination`, `ProfileUnavailable`, `Locked`, `NotImplemented`, or `HandlerFailed` as applicable. A successful handler invocation returns `true` and its first return value. Handler errors are caught and logged. No handler is registered by default, so an unlocked destination returns `NotImplemented` rather than pretending to work. Register handlers once during server startup.

For the blockout only, `Start()` initializes a session-only `LobbyLevel` player attribute to 1. It is **not saved**. Before using this framework in a real game, connect the real server-owned profile system with `LobbyService.SetLevelProvider(function(player) ... end)`; return the loaded level or nil when unavailable. Do not accept levels or access decisions from the client. Future remotes should be rate-limited and validated on the server, including proximity if tied to stations.

See `tests/StudioChecklist.md` for a manual smoke test. Roblox Studio is required to run the experience.

## Temporary unit data

`ReplicatedStorage.Lobby.UnitData` contains one placeholder catalog entry, `TrainingFighter`: a Common-rarity DPS unit with Single Hit attacks. Its damage, range, and SPA use the design document's example; its placement cost is provisional. Access it with `require(ReplicatedStorage.Lobby.UnitData).TrainingFighter`. This is shared reference data only: it does not grant the unit to players, save inventory, summon, or implement combat. Treat server-owned copies or validation as authoritative when those systems are added.

### Rarity and stat tiers

Unit rarity and stat tier are separate: rarity is Common, Uncommon, Rare, Epic, Legendary, Mythic, or Omega; stat tier is F through S. `UnitClassifications` lists both in ascending order. `UnitData` contains a unit's rarity and base stats, not a fixed stat tier: a future summon should assign a stat tier to the individual summoned copy, independently of its rarity. The tier is intended to affect all applicable stats, including stats added later; derived values such as DPS should be recalculated from the resulting stats. Lower SPA means faster attacks, so stat scaling must account for stat direction rather than blindly multiplying everything upward.

Summoning, tier probabilities and exact per-stat scaling are not implemented or specified here. No tier is rolled or applied yet.

## Module layout

Keep features in ModuleScripts and use the bootstrap Script only to start them. `UnitData` and `UnitClassifications` are stable entry points; their individual definitions and ordered classification lists live in the `Units` subfolder. To add a unit, create a ModuleScript under `Units/Definitions` and register it in `UnitData`. Keep server-only logic in `ServerScriptService/Lobby`; share only non-secret definitions via `ReplicatedStorage`. These lists are reference data, not authoritative client input.

## Existing Studio PlayerList

For the supplied PlayerList system, see `integrations/PlayerList/README.md` and `tools/UpdatePlayerList.command.lua`. This is an integration for an existing Studio GUI and scripts, not a full export of that system.
