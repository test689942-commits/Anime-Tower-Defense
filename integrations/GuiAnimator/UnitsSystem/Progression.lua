--// Configuration \\--

local Progression = {}

Progression.UnitLevelCap = 100
Progression.PlayerLevelCap = 200
Progression.TraitCost = 1
Progression.StudioTraitTokens = 50
Progression.StudioXP = 250
Progression.Traits = {
	Powerful = {
		DisplayName = "Powerful",
		Rarity = "Rare",
		Weight = 2800,
		TierChance = 40,
		Description = "+10% Damage",
		Damage = 1.10,
	},
	Swift = {
		DisplayName = "Swift",
		Rarity = "Rare",
		Weight = 2450,
		TierChance = 35,
		Description = "+8% Attack Speed",
		AttackSpeed = 1.08,
	},
	Range = {
		DisplayName = "Rang",
		Rarity = "Rare",
		Weight = 1750,
		TierChance = 25,
		Description = "+15% Range",
		Range = 1.15,
	},
	Adept = {
		DisplayName = "Adapt",
		Rarity = "Legendary",
		Weight = 625,
		TierChance = 25,
		Description = "+15% Damage, +10% Range",
		Damage = 1.15,
		Range = 1.10,
	},
	Radiant = {
		DisplayName = "Radiant",
		Rarity = "Legendary",
		Weight = 500,
		TierChance = 20,
		Description = "+20% Boss Damage",
		BossDamage = 1.20,
	},
	Lighting = {
		DisplayName = "Lightning",
		Rarity = "Legendary",
		Weight = 500,
		TierChance = 20,
		Description = "+15% Attack Speed",
		AttackSpeed = 1.15,
	},
	Ascension = {
		DisplayName = "Acceleration",
		Rarity = "Legendary",
		Weight = 500,
		TierChance = 20,
		Description = "+20% Attack Speed",
		AttackSpeed = 1.20,
	},
	Fortune = {
		DisplayName = "Fortune",
		Rarity = "Legendary",
		Weight = 375,
		TierChance = 15,
		Description = "+20% Coin Generation",
		CoinGeneration = 1.20,
	},
	Ethereal = {
		DisplayName = "Ethereal",
		Rarity = "Mythic",
		Weight = 125,
		TierChance = 25,
		Description = "+30% Damage, +15% Range",
		Damage = 1.30,
		Range = 1.15,
	},
	Celestial = {
		DisplayName = "Celestial",
		Rarity = "Mythic",
		Weight = 100,
		TierChance = 20,
		Description = "+25% Damage, +15% Critical Chance",
		Damage = 1.25,
		CriticalChanceBonus = 0.15,
	},
	Golden = {
		DisplayName = "Golden",
		Rarity = "Mythic",
		Weight = 100,
		TierChance = 20,
		Description = "+35% Coin Generation",
		CoinGeneration = 1.35,
	},
	Astral = {
		DisplayName = "Astral",
		Rarity = "Mythic",
		Weight = 75,
		TierChance = 15,
		Description = "+30% Damage, +20% Attack Speed",
		Damage = 1.30,
		AttackSpeed = 1.20,
	},
	Aurora = {
		DisplayName = "Aurora",
		Rarity = "Mythic",
		Weight = 50,
		TierChance = 10,
		Description = "+25% Range, +20% Damage",
		Range = 1.25,
		Damage = 1.20,
	},
	Xenith = {
		DisplayName = "Xenith",
		Rarity = "Mythic",
		Weight = 50,
		TierChance = 10,
		Description = "+100% Damage, +50% Attack Speed, +50% Range, 1 Placement",
		Damage = 2,
		AttackSpeed = 1.50,
		Range = 1.50,
		MaxPlacements = 1,
	},
	Warrior = {
		DisplayName = "Warrior",
		Rarity = "Common",
		Description = "+10% Damage (legacy)",
		Damage = 1.10,
	},
	Hunter = {
		DisplayName = "Hunter",
		Rarity = "Rare",
		Description = "+15% Range (legacy)",
		Range = 1.15,
	},
}
Progression.TraitOrder = {
	"Adept",
	"Ascension",
	"Astral",
	"Aurora",
	"Celestial",
	"Ethereal",
	"Fortune",
	"Golden",
	"Lighting",
	"Powerful",
	"Radiant",
	"Range",
	"Swift",
	"Xenith",
}

--// Functions \\--

function Progression.RequiredXP(level)
	return 100 * level
end

function Progression.AddXP(progress, amount, levelCap)
	if progress.Level >= levelCap then
		progress.XP = 0
		return
	end

	progress.XP += amount
	while progress.Level < levelCap and progress.XP >= Progression.RequiredXP(progress.Level) do
		progress.XP -= Progression.RequiredXP(progress.Level)
		progress.Level += 1
	end

	if progress.Level >= levelCap then
		progress.XP = 0
	end
end

function Progression.EffectiveStats(unit)
	local trait = Progression.Traits[unit.Trait]
	local levelMultiplier = 1 + (unit.Level - 1) * 0.05
	local function rounded(value)
		return math.floor(value * 100 + 0.5) / 100
	end

	return {
		Damage = rounded(unit.Stats.Damage * levelMultiplier * (trait and trait.Damage or 1)),
		Range = rounded(unit.Stats.Range * (trait and trait.Range or 1)),
		SPA = rounded(unit.Stats.SPA / (trait and trait.AttackSpeed or 1)),
	}
end

return Progression
