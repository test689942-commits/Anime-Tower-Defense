--!strict
-- PlayerListSystem configuration.
-- Edit values here without touching internal Core modules.

local Config = {}

Config.ToggleKey = Enum.KeyCode.Tab
Config.DefaultOpen = true
Config.DisableCorePlayerList = true

-- Stat reading: checks player.leaderstats[LevelStatName], then player:GetAttribute(LevelStatName)
Config.LevelStatName = "Level"
Config.DefaultLevel = 1

Config.TradeCooldown = 3 -- seconds

-- Optional Roblox Premium badge beside player name
Config.ShowPremiumBadge = false
Config.PremiumIcon = "rbxasset://textures/ui/PlayerList/PremiumIcon.png"

-- Toggle individual popup action buttons
Config.PopupButtons = {
	AddFriend = true,
	Trade = true,
	ExamineAvatar = true,
	Block = true,
}

-- Per-UserId theme and animation overrides (server-enforced)
-- Example: [12345678] = "CosmicNebula"
Config.UserThemes = {} :: { [number]: string }
Config.UserAnimations = {} :: { [number]: string }

-- If true, players without a UserThemes override rotate through Themes.Order on join.
-- If false, they receive Config.DefaultTheme.
Config.RotateThemesOnJoin = true
Config.DefaultTheme = "CosmicNebula"

-- Animation timings (seconds)
Config.Animation = {
	RowOpenStagger = 0.048,
	RowCloseStagger = 0.032,
	MaxInitialStaggerRows = 10,
	SparklesPerRow = 5,
	SparklesInPopup = 4,
}


-- Shared attribute keys used between server and client
Config.Attributes = {
	Theme = "NameTheme",
	Anim = "NameAnim",
	Money = "MatchCash",
	Damage = "MatchDamageDealt",
}

return Config
