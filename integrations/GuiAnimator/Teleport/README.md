# Lobby teleport integration

The current `tools/StudioLayout.command.lua` is a Traits-only incremental update. It assumes the existing lobby teleport system and `Workspace.LobbyTeleportPoints` are already installed; it does not create or replace teleport scripts or pads. Move the existing Play, Summon, and Traits points to the desired lobby locations.

The GUI buttons call a RemoteEvent. The server accepts only the three allowlisted destination names, applies a cooldown, checks the character and destination, and moves the character above the server-owned part. The client displays a loading overlay until the server replies (with a timeout) and for at least 2.5 seconds. This is a same-place character move, not a Roblox place teleport. Failures are reported in Output.

The loading module uses the existing `StarterGui["loading screen"].Frame` and its BackGrounds, ImageBackgrounds, MouseIcon, Tips, and loadingbar children. It uses the existing ScreenGui as a full-screen overlay above other interfaces, cycles backgrounds, types tips, animates the bar, and fades in and out before restoring the original UI properties. It no longer uses the original 3D/parallax SurfaceGuis because they render behind ScreenGuis. The bar is cosmetic travel progress, not asset preload progress. The original DiamondUI transition and MainMenu slide are not reproduced because their assets/dependencies were not supplied; this avoids moving the player into a main menu after a lobby teleport. The supplied tips describe another game, so edit the Tips module if needed. Any existing loading-screen script manipulating the same elements must be disabled to prevent conflicts.

Studio test: reposition each pad; run a multi-client test, open TP and click each destination, confirm the overlay shows before movement and closes, verify other players do not move, repeated clicks are ignored while loading, and test missing point / dead character / cooldown. Verify camera, respawn, world collision, and touch. Actual Studio tests have not been run here.

After a successful teleport to Summon or Traits, the loading screen closes and the corresponding frame opens. Failed or timed-out teleports do not open it.

Walking near `Workspace.LobbyTeleportPoints.Summon` now opens the Summon frame without teleporting or showing the loading screen. Move that point to the actual summon location. The player must leave the area before walking back in can auto-open the frame again; closing the frame while standing there will not immediately reopen it. The separate teleport button retains its loading screen.

Walking near `Workspace.LobbyTeleportPoints.Traits` likewise opens Traits without teleporting.
