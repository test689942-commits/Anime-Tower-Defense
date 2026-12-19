-- Temporary base definition; summoned copies will have their own stat tier.
return {
    Id = "TrainingFighter",
    Name = "Training Fighter",
    IsTemporary = true,
    Rarity = "Common",
    Level = 1,
    Role = "DPS",
    AttackType = "Single Hit",
    BaseStats = {
        Damage = 5,
        Range = 10,
        SPA = 5, -- Seconds per attack; DPS is Damage / SPA (1 here).
    },
    PlacementCost = 250, -- Placeholder, not final balance.
    MaxBattleUpgrades = 5,
}
