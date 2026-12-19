# Anime Defense — Lobby framework

A Roblox Studio lobby blockout and server-side foundation based on the supplied design document. This is **only the lobby**: no ScreenGuis, prompts, client remotes, battles, summoning, persistence, matchmaking, or other feature implementations are included.

## Install in Studio

**With Rojo:** Run `rojo serve default.project.json` from this folder and connect using the Rojo Studio plugin. Alternatively, build a place with `rojo build default.project.json -o Lobby.rbxlx` and open it in Studio. This project maps only the two folders shown below; use a new place or merge carefully into an existing one.

**Without Rojo:** Create the following instances and paste each file's contents into the corresponding script. Names and hierarchy matter.

```text
ReplicatedStorage
  Lobby (Folder)
    LobbyConfig (ModuleScript)
    UnitData (ModuleScript)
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

`ReplicatedStorage.Lobby.UnitData` contains one placeholder catalog entry, `TrainingFighter`: an F-rank DPS unit with Single Hit attacks. Its damage, range, and SPA use the design document's example; its placement cost is provisional. Access it with `require(ReplicatedStorage.Lobby.UnitData).TrainingFighter`. This is shared reference data only: it does not grant the unit to players, save inventory, summon, or implement combat. Treat server-owned copies or validation as authoritative when those systems are added.
