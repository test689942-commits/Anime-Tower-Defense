# Studio smoke test

1. Install the files as described in README and press Play. Check Output for errors, and verify one LobbyWorld with a floor, spawn and 11 uniquely named stations. Stop and Play again: only one world is created per session.
2. Create an empty `Workspace.LobbyWorld` before Play and verify the script does not overwrite it. Remove it after the test.
3. In a server-side test Script, require `ServerScriptService.Lobby.LobbyService`, wait for a player, and check: `CanAccess(player, "Play")` succeeds; `CanAccess(player, "Summon")` returns false, `Locked`; unknown IDs return `UnknownDestination`; `Open(player, "Play")` returns `NotImplemented`.
4. Set the player's `LobbyLevel` attribute to 5 on the server and verify Summon is accessible, Traits is still locked. Set it to 20 and check Traits and Evolution. Set a custom level provider that returns nil and verify `ProfileUnavailable`.
5. Register a test handler for Play, call `Open`, and verify it runs once with the correct player and definition. Verify duplicate registration errors, and a handler that throws produces `HandlerFailed` without crashing the server.
6. Test with multiple Studio players; each player's level/access should be independent. Confirm there are no custom UI elements or client remotes.
