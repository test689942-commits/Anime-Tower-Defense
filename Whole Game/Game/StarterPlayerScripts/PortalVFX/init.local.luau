--// Services \\--

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

--// Modules \\--

local Effect = require(script.Effect)
local Steps = require(script.Steps)
local Textures = require(script.Textures)

--// Variables \\--

local KEY = Enum.KeyCode.H
local MIN_DISTANCE = 14
local MAX_DISTANCE = 600
local KEPT_STEPS = { 2, 4, 5, 6, 11, 12, 13, 14 }

local player = Players.LocalPlayer
local portal

--// Functions \\--

local function getSpawnCFrame(screenPoint)
	local camera = workspace.CurrentCamera
	local ray = camera:ViewportPointToRay(screenPoint.X, screenPoint.Y)

	local forward = ray.Direction * Vector3.new(1, 0, 1)
	if forward.Magnitude < 0.05 then
		forward = camera.CFrame.UpVector * Vector3.new(1, 0, 1)
	end
	forward = forward.Unit

	local characters = {}
	for _, other in Players:GetPlayers() do
		table.insert(characters, other.Character)
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = characters

	local position = ray.Origin + ray.Direction * 60
	local hit = workspace:Raycast(ray.Origin, ray.Direction * MAX_DISTANCE, params)
	if hit then
		position = hit.Position
		if hit.Normal.Y < 0.5 then
			position -= forward * 6
		end
	end

	local offset = position - ray.Origin
	if (offset * Vector3.new(1, 0, 1)).Magnitude < MIN_DISTANCE and math.abs(offset.Y) < MIN_DISTANCE then
		position = Vector3.new(ray.Origin.X, position.Y, ray.Origin.Z) + forward * MIN_DISTANCE
	end

	local ground = workspace:Raycast(position + Vector3.new(0, 4, 0), Vector3.new(0, -1000, 0), params)
	if ground then
		position = Vector3.new(position.X, ground.Position.Y, position.Z)
	end
	return CFrame.lookAlong(position, forward)
end

local version = {
	from = 2,
	to = 150,
	hold = 60,
	shows = function(object)
		for _, number in KEPT_STEPS do
			if Steps[number].shows(object) then
				return true
			end
		end

		return false
	end,
}

local function togglePortal()
	if portal then
		portal.release()
		return
	end

	local spawnCFrame = getSpawnCFrame(UserInputService:GetMouseLocation())

	portal = Effect.play(spawnCFrame, function()
		portal = nil
	end, version)
end

--// Events \\--

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == KEY then
		togglePortal()
	end
end)

--// Setup \\--

local images = {}
for _, texture in Textures do
	table.insert(images, texture.id)
end
ContentProvider:PreloadAsync(images)
