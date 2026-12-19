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
