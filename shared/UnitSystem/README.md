# Unit system foundation — not connected yet

`UnitCatalog.luau` is a proposed shared catalog for both places. It captures the current Sukuna stats, upgrades, attacks, model names and an explicit combat-handler key. The lobby model is `ReplicatedStorage.Asset.Model.Sukuna`; the match model is `ReplicatedStorage.Assets.Models.Units.Sukuna`. The combat handler key does not itself implement combat dispatch.

`RemoveTempUnits.luau` is a migration for **already validated** profile data. It removes `TempUnit` and `TempUnit_...` inventory entries and their equipped references in place, with no currency compensation. It does not modify currencies or other units. It must be called only after existing profile validation has succeeded, before the profile becomes available to lobby clients. Existing profiles migrate as players load; offline profiles are not changed until then.

These modules are not installed or used by the game yet. Current Temp Unit summoning and inventory behavior remains unchanged. Do not apply the migration until the lobby summon pool, previews, followers, handoff and match combat are connected and tested together. A single Sukuna-only summon pool must report 100% Mythic rather than the old placeholder odds; pity behavior for unavailable rarities also needs an explicit implementation. Unit combat needs handler dispatch before non-Sukuna units can safely be placed. The existing Edit-mode installer remains the previous hotbar patch and does not install this foundation.

Run `luau tests/unit_system_foundation_harness.luau` to check catalog parity against the existing Sukuna definition and migration preservation/idempotence. Studio testing, including saving and loading a migrated profile, is still required before release.
