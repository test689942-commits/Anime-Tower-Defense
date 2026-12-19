-- Shared, presentation-independent lobby definitions.
-- Unlock levels come from the design document; 1 means available from the start.
local LobbyConfig = {}

LobbyConfig.Destinations = {
    { Id = "Play", DisplayName = "Play", UnlockLevel = 1 },
    { Id = "Summon", DisplayName = "Summon", UnlockLevel = 5 },
    { Id = "Units", DisplayName = "Units", UnlockLevel = 1 },
    { Id = "Traits", DisplayName = "Traits", UnlockLevel = 10 },
    { Id = "Evolution", DisplayName = "Evolution", UnlockLevel = 20 },
    { Id = "Inventory", DisplayName = "Inventory", UnlockLevel = 1 },
    { Id = "Quests", DisplayName = "Quests", UnlockLevel = 1 },
    { Id = "Achievements", DisplayName = "Achievements", UnlockLevel = 1 },
    { Id = "Shop", DisplayName = "Shop", UnlockLevel = 1 },
    { Id = "Events", DisplayName = "Events", UnlockLevel = 1 },
    { Id = "Settings", DisplayName = "Settings", UnlockLevel = 1 },
}

-- These are definitions only; the modes and their matchmaking are not implemented.
LobbyConfig.Modes = {
    { Id = "Story", UnlockLevel = 1 },
    { Id = "Infinite", UnlockLevel = 15 },
    { Id = "Raid", UnlockLevel = 25 },
    { Id = "Dungeon", UnlockLevel = 1 },
    { Id = "Challenge", UnlockLevel = 1 },
    { Id = "AdvancedChallenge", UnlockLevel = 40 },
    { Id = "Event", UnlockLevel = 1 },
    { Id = "Coop", UnlockLevel = 30 },
}

return LobbyConfig
