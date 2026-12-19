-- Temporary catalog data only. Ownership, summoning and combat are not implemented.
-- This is an F-rank sample using the design document's example base stats.
local UnitData = {
    TrainingFighter = {
        Id = "TrainingFighter",
        Name = "Training Fighter",
        IsTemporary = true,
        Rank = "F",
        Level = 1,
        Role = "DPS",
        AttackType = "Single Hit",
        Stats = {
            Damage = 5,
            Range = 10,
            SPA = 5, -- Seconds per attack; DPS is Damage / SPA (1 here).
        },
        -- Values below are placeholders, not final balance decisions.
        PlacementCost = 250,
        MaxBattleUpgrades = 5,
    },
}

return UnitData
