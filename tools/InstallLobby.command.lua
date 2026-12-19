-- Paste the entire script into the Roblox Studio Command Bar in EDIT mode.
-- This creates the source instances; it does not create runtime lobby parts until Play.
-- Existing target scripts are never overwritten. Remove them yourself before reinstalling.
local entries = {
    { path = {"ReplicatedStorage", "Lobby"}, name = "LobbyConfig", className = "ModuleScript", source = [=[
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
]=] },
    { path = {"ReplicatedStorage", "Lobby"}, name = "UnitClassifications", className = "ModuleScript", source = [=[
-- Public entry point for unit classification submodules.
local units = script.Parent:WaitForChild("Units")
return {
    Rarities = require(units:WaitForChild("Rarities")),
    StatTiers = require(units:WaitForChild("StatTiers")),
}
]=] },
    { path = {"ReplicatedStorage", "Lobby"}, name = "UnitData", className = "ModuleScript", source = [=[
-- Public catalog: add each unit definition here under its unique ID.
-- Ownership, summoning and combat are not implemented.
local definitions = script.Parent:WaitForChild("Units"):WaitForChild("Definitions")
local trainingFighter = require(definitions:WaitForChild("TrainingFighter"))

return {
    [trainingFighter.Id] = trainingFighter,
}
]=] },
    { path = {"ReplicatedStorage", "Lobby", "Units", "Definitions"}, name = "TrainingFighter", className = "ModuleScript", source = [=[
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
]=] },
    { path = {"ReplicatedStorage", "Lobby", "Units"}, name = "Rarities", className = "ModuleScript", source = [=[
-- Ordered from lowest to highest. Odds are not defined yet.
return { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Omega" }
]=] },
    { path = {"ReplicatedStorage", "Lobby", "Units"}, name = "StatTiers", className = "ModuleScript", source = [=[
-- Ordered from lowest to highest. Scaling and roll chances are not defined yet.
return { "F", "E", "D", "C", "B", "A", "S" }
]=] },
    { path = {"ServerScriptService", "Lobby"}, name = "Bootstrap", className = "Script", source = [=[
local LobbyWorld = require(script.Parent:WaitForChild("LobbyWorld"))
local LobbyService = require(script.Parent:WaitForChild("LobbyService"))

LobbyWorld.Build()
LobbyService.Start()
]=] },
    { path = {"ServerScriptService", "Lobby"}, name = "LobbyService", className = "ModuleScript", source = [=[
-- Server-only integration point. No client remotes or UI are created yet.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Lobby"):WaitForChild("LobbyConfig"))

local LobbyService = {}
local destinations = {}
local handlers = {}
local started = false

for _, definition in ipairs(Config.Destinations) do
    assert(not destinations[definition.Id], "Duplicate lobby destination: " .. definition.Id)
    destinations[definition.Id] = definition
end

-- Replace this provider with the authoritative saved profile service when it exists.
-- Returning nil means the profile is unavailable, never an implicit unlock.
local levelProvider = function(player)
    return player:GetAttribute("LobbyLevel")
end

function LobbyService.SetLevelProvider(provider)
    assert(type(provider) == "function", "Level provider must be a function")
    levelProvider = provider
end

-- Handlers are server-side functions: handler(player, destinationDefinition).
function LobbyService.RegisterHandler(destinationId, handler)
    assert(destinations[destinationId], "Unknown destination: " .. tostring(destinationId))
    assert(type(handler) == "function", "Handler must be a function")
    assert(not handlers[destinationId], "Handler already registered: " .. destinationId)
    handlers[destinationId] = handler
end

function LobbyService.CanAccess(player, destinationId)
    if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
        return false, "InvalidPlayer"
    end
    if type(destinationId) ~= "string" or not destinations[destinationId] then
        return false, "UnknownDestination"
    end
    local level = levelProvider(player)
    if type(level) ~= "number" or level ~= level or level < 1 or level == math.huge then
        return false, "ProfileUnavailable"
    end
    if level < destinations[destinationId].UnlockLevel then
        return false, "Locked"
    end
    return true
end

-- Called by trusted server code only; future client requests must be validated server-side.
function LobbyService.Open(player, destinationId)
    local allowed, reason = LobbyService.CanAccess(player, destinationId)
    if not allowed then
        return false, reason
    end
    local handler = handlers[destinationId]
    if not handler then
        return false, "NotImplemented"
    end
    local ok, result = pcall(handler, player, destinations[destinationId])
    if not ok then
        warn("Lobby handler failed for " .. destinationId .. ": " .. tostring(result))
        return false, "HandlerFailed"
    end
    return true, result
end

function LobbyService.Start()
    if started then return end
    started = true
    -- Temporary session-only level. Do not use this to initialize a real saved profile.
    local function initialize(player)
        if player:GetAttribute("LobbyLevel") == nil then
            player:SetAttribute("LobbyLevel", 1)
        end
    end
    Players.PlayerAdded:Connect(initialize)
    for _, player in ipairs(Players:GetPlayers()) do
        initialize(player)
    end
end

return LobbyService
]=] },
    { path = {"ServerScriptService", "Lobby"}, name = "LobbyWorld", className = "ModuleScript", source = [=[
-- Generates a simple blockout, not the final art or interactive UI.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage:WaitForChild("Lobby"):WaitForChild("LobbyConfig"))

local LobbyWorld = {}

local function part(parent, name, size, position, color)
    local object = Instance.new("Part")
    object.Name = name
    object.Anchored = true
    object.Size = size
    object.Position = position
    object.Color = color
    object.TopSurface = Enum.SurfaceType.Smooth
    object.BottomSurface = Enum.SurfaceType.Smooth
    object.Parent = parent
    return object
end

function LobbyWorld.Build()
    -- An existing folder is designer-owned and is never overwritten.
    if Workspace:FindFirstChild("LobbyWorld") then return end
    local world = Instance.new("Folder")
    world.Name = "LobbyWorld"
    world.Parent = Workspace

    part(world, "Floor", Vector3.new(160, 1, 160), Vector3.new(0, -0.5, 0), Color3.fromRGB(64, 68, 80))
    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "LobbySpawn"
    spawn.Anchored = true
    spawn.Size = Vector3.new(12, 1, 12)
    spawn.Position = Vector3.new(0, 0.5, 0)
    spawn.Neutral = true
    spawn.Parent = world

    local stations = Instance.new("Folder")
    stations.Name = "Stations"
    stations.Parent = world
    for index, definition in ipairs(Config.Destinations) do
        local angle = (index - 1) * 2 * math.pi / #Config.Destinations
        local position = Vector3.new(math.cos(angle) * 50, 1, math.sin(angle) * 50)
        local station = part(stations, definition.Id, Vector3.new(12, 2, 12), position, Color3.fromRGB(92, 106, 133))
        station:SetAttribute("DestinationId", definition.Id)
        station:SetAttribute("UnlockLevel", definition.UnlockLevel)
    end
end

return LobbyWorld
]=] },
}

-- Preflight all targets before making changes, so existing work is not overwritten.
for _, entry in ipairs(entries) do
    local current = game:GetService(entry.path[1])
    for index = 2, #entry.path do
        local child = current:FindFirstChild(entry.path[index])
        if not child then current = nil; break end
        assert(child:IsA("Folder"), child:GetFullName() .. " must be a Folder")
        current = child
    end
    if current then
        assert(not current:FindFirstChild(entry.name), "Already exists: " .. current:GetFullName() .. "." .. entry.name .. "; installation cancelled")
    end
end

local ChangeHistoryService = game:GetService("ChangeHistoryService")
ChangeHistoryService:SetWaypoint("Before lobby framework installation")
for _, entry in ipairs(entries) do
    local parent = game:GetService(entry.path[1])
    for index = 2, #entry.path do
        local name = entry.path[index]
        local folder = parent:FindFirstChild(name)
        if not folder then
            folder = Instance.new("Folder")
            folder.Name = name
            folder.Parent = parent
        end
        parent = folder
    end
    local instance = Instance.new(entry.className)
    instance.Name = entry.name
    instance.Source = entry.source
    instance.Parent = parent
end
ChangeHistoryService:SetWaypoint("Installed lobby framework")
print("Anime Defense lobby framework installed. Press Play to generate the lobby blockout.")
