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
