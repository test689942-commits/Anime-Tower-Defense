# Match hotbar rarity and range VFX

## Before installing

In Studio, copy the existing `ReplicatedStorage.Assets.UIGradient` folder from the lobby place to the same location in the game place. Preserve its rarity gradients: Common, Uncommon, Rare, Epic, Legendary, Mythic and Omega. The installer does not manufacture or overwrite these templates.

Stop Play in the game place and run `tools/StudioLayout.command.lua` in the Edit-mode Command Bar. It preflights the gradient library, all six authored hotbar cards, and the `Assets.VFX.AoeAssets.Range` BasePart with its `Range` and `Max Range` attachments and their `Circle` and `Thin Dotted Outline` particle emitters. It incrementally patches only the GameUnitCoordinator LocalScript and its RangeVisuals module. If prerequisites or source anchors differ, it makes no changes and reports the issue.

## Playtest

1. Start Studio Play and verify the Mythic Sukuna hotbar card's existing stroke and glow use the Mythic gradient, not Common or plain white. Test other rarities in a published match with actual loadouts. Their stroke and glow gradients animate; the name, level, trait icon and other authored gradients are not changed.
2. Select a unit for placement. The authored Range VFX appears instead of the temporary cylinder. The Range attachment shows current range and Max Range shows final upgraded range. Combat range is a radius, so both emitter sizes use the full diameter, `range * 2`: a range of 8 uses Size 16. The same formula is applied independently to maximum range. Check whether any texture padding or emitter settings need visual calibration in Studio.
3. Place and select a tower. Upgrade it and verify current range changes, maximum range remains appropriate, and the effect follows the tower. Test at max upgrade, deselection, sell, cancellation, valid and invalid placement positions, and retry. No stale or duplicate range VFX should remain.
4. Verify appearance and height from several camera angles and devices. Particle texture, size interpretation, rate, orientation, and visual fidelity depend on the Studio-authored VFX and must be checked there.

Local mocks cover gradient copying, the two emitter sizes, cloning, parenting, hiding and guarded installer behavior. They do not prove real rendering, replication, or published loadout contents.
