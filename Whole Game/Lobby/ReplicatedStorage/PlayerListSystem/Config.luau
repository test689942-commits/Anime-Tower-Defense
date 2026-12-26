local Config = {}

Config.ToggleKey = Enum.KeyCode.Tab
Config.DefaultOpen = true
Config.DisableCorePlayerList = true

Config.LevelStatName = "Level"
Config.DefaultLevel = 1

Config.PlaytimeSyncInterval = 10
Config.TradeCooldown = 3

Config.ShowPremiumBadge = false
Config.PremiumIcon = "rbxasset://textures/ui/PlayerList/PremiumIcon.png"

Config.PopupButtons = {
	AddFriend = true,
	Trade = true,
	ExamineAvatar = true,
	Block = true,
}

Config.UserThemes = {} :: { [number]: string }
Config.UserAnimations = {} :: { [number]: string }

Config.RotateThemesOnJoin = true
Config.DefaultTheme = "CosmicNebula"

Config.Animation = {
	RowOpenStagger = 0.048,
	RowCloseStagger = 0.032,
	MaxInitialStaggerRows = 10,
	SparklesPerRow = 5,
	SparklesInPopup = 4,
}

Config.PreviewDummies = {
	Enabled = false,
	StudioOnly = true,
	List = {
		{ Id = "Dummy_01", DisplayName = "NebulaX",      Username = "CosmicNebula",   Theme = "CosmicNebula",   Anim = "Float",  Level = 120, Playtime = 1225080 },
		{ Id = "Dummy_02", DisplayName = "NovaPrime",    Username = "Supernova",      Theme = "Supernova",      Anim = "Ripple", Level = 115, Playtime = 1064640 },
		{ Id = "Dummy_03", DisplayName = "EclipseV",     Username = "VoidEclipse",    Theme = "VoidEclipse",    Anim = "Pulse",  Level = 108, Playtime = 936720 },
		{ Id = "Dummy_04", DisplayName = "AuroraSky",    Username = "GalacticAurora", Theme = "GalacticAurora", Anim = "Wave",   Level = 102, Playtime = 809460 },
		{ Id = "Dummy_05", DisplayName = "Starlight",    Username = "StarlightGold",  Theme = "StarlightGold",  Anim = "Swing",  Level = 96,  Playtime = 714600 },
		{ Id = "Dummy_06", DisplayName = "PhoenixZ",     Username = "CrimsonPhoenix", Theme = "CrimsonPhoenix", Anim = "Bounce", Level = 94,  Playtime = 666420 },
		{ Id = "Dummy_07", DisplayName = "FrostByte",    Username = "AbyssalFrost",   Theme = "AbyssalFrost",   Anim = "Float",  Level = 91,  Playtime = 620700 },
		{ Id = "Dummy_08", DisplayName = "JadeWyrm",     Username = "EmeraldDragon",  Theme = "EmeraldDragon",  Anim = "Wiggle", Level = 89,  Playtime = 578940 },
		{ Id = "Dummy_09", DisplayName = "44Xynn",       Username = "HyperPop",       Theme = "HyperPop",       Anim = "Wave",   Level = 84,  Playtime = 534180 },
		{ Id = "Dummy_10", DisplayName = "Revvvuun",     Username = "NeonTwilight",   Theme = "NeonTwilight",   Anim = "Bounce", Level = 80,  Playtime = 476100 },
		{ Id = "Dummy_11", DisplayName = "AaLL_NA",      Username = "SolarBlaze",     Theme = "SolarBlaze",     Anim = "Ripple", Level = 77,  Playtime = 430800 },
		{ Id = "Dummy_12", DisplayName = "椎名芽依",      Username = "ElectricDusk",   Theme = "ElectricDusk",   Anim = "Swing",  Level = 73,  Playtime = 374700 },
		{ Id = "Dummy_13", DisplayName = "Viup",         Username = "CyberAurora",    Theme = "CyberAurora",    Anim = "Float",  Level = 69,  Playtime = 328140 },
		{ Id = "Dummy_14", DisplayName = "SallzDEM1GOD", Username = "TropicalPrism",  Theme = "TropicalPrism",  Anim = "Pulse",  Level = 66,  Playtime = 295920 },
		{ Id = "Dummy_15", DisplayName = "AHA",          Username = "PeachHorizon",   Theme = "PeachHorizon",   Anim = "Wiggle", Level = 62,  Playtime = 269400 },
		{ Id = "Dummy_16", DisplayName = "SakuraMei",    Username = "SakuraPink",     Theme = "SakuraPink",     Anim = "Wave",   Level = 58,  Playtime = 242580 },
		{ Id = "Dummy_17", DisplayName = "GoldenRay",    Username = "SunsetGold",     Theme = "SunsetGold",     Anim = "Ripple", Level = 52,  Playtime = 213060 },
		{ Id = "Dummy_18", DisplayName = "Xwillz",       Username = "IceLavender",    Theme = "IceLavender",    Anim = "Float",  Level = 47,  Playtime = 174960 },
		{ Id = "Dummy_19", DisplayName = "luvleyNay",    Username = "NeonMint",       Theme = "NeonMint",       Anim = "Pulse",  Level = 43,  Playtime = 141540 },
		{ Id = "Dummy_20", DisplayName = "KiraCyan",     Username = "CyberCyan",      Theme = "CyberCyan",      Anim = "Bounce", Level = 38,  Playtime = 111840 },
		{ Id = "Dummy_21", DisplayName = "PrismKing",    Username = "Rainbow",        Theme = "Rainbow",        Anim = "Jitter", Level = 34,  Playtime = 89700 },
	},
}

Config.Attributes = {
	Theme = "NameTheme",
	Anim = "NameAnim",
	Playtime = "PlaytimeSeconds",
}

return Config
