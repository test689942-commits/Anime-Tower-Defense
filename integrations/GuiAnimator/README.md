# Modular lobby GUI controller

`tools/StudioLayout.command.lua` updates sell interactions. Run it in Studio's Command Bar with Play stopped, after the shared-template update. It replaces `GuiAnimator.Shared`, `UnitsSystem.SellVisual`, `SellController`, and `RewardsController`; back up custom module edits first. Selected inventory cards and auto-sold rewards animate the shared sell gradient; existing rarity animations resume after selection. Dragging from an unselected card selects visited cards, while dragging from a selected card deselects them. The user's shared assets, templates and sell icon size are unchanged.

The Party UI is **work in progress** and remains a layout only. The user is refining it in Studio; difficulty selection, reward scaling and match starting are not wired.

The earlier HUD currency patch uses the authored `Hud.Towers.Currency.Gems.Text`, `Gold.Text`, and `Traits.Text` labels. Gems reads the Gems balance, Gold reads the saved Coins balance, and Traits reads server-replicated Trait Tokens; unloaded values show an em dash. The player list hides its currency headers and row values while retaining People, Level and Playtime.
A historical full-installer snapshot lives in the test fixtures only; this patch does not install a new place from scratch.

The existing coordinator starts menu navigation, animation, teleporting, followers, summons, inventory, sounds, and currency display through its submodules. Runtime GUI modules use prebuilt interfaces and may clone the authored inventory and received reward card templates; 3D viewport models and sounds may also be created during Play. The separately authored PlayerList controller remains independent and may still clone player rows.

See `Teleport/README.md`, `UnitsSystem/README.md`, and `tests/LobbyPlaytest.md` for behavior and test details. Studio validation of this update remains necessary.
