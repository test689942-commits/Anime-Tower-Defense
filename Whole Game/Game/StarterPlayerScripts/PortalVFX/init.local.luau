--// Services \\--

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

--// Modules \\--

local Effect = require(script:WaitForChild("Effect"))
local Steps = require(script:WaitForChild("Steps"))
local Textures = require(script:WaitForChild("Textures"))

--// Variables \\--

local portalReady = ReplicatedStorage:WaitForChild("PortalOpeningReady")
local KEPT_STEPS = { 2, 4, 5, 6, 11, 12, 13, 14 }
local portals = {}
local opened = false
local finished = false
local destroyed = false
local round = ReplicatedStorage:GetAttribute("MatchRound") or 1

local version = {
	from = 2,
	to = 150,
	hold = 60,
	shows = function(object)
		for _, number in ipairs(KEPT_STEPS) do
			if Steps[number].shows(object) then
				return true
			end
		end
		return false
	end,
}

--// Functions \\--

local function getEntranceCFrame(entrance)
	if entrance:IsA("BasePart") then
		return entrance.CFrame
	end
	if entrance:IsA("Attachment") then
		return entrance.WorldCFrame
	end
	if entrance:IsA("Model") then
		return entrance:GetPivot()
	end
	return nil
end

local function openPortals()
	if opened or finished then
		return
	end
	opened = true
	local openingRound = round
	local map = workspace:WaitForChild("Map")
	local path = map:WaitForChild("Path")
	local first = path:WaitForChild("Entrance")
	local second = path:WaitForChild("SecondPath"):WaitForChild("Entrance")
	if finished or openingRound ~= round then
		return
	end
	local started = 0
	for _, entrance in ipairs({ first, second }) do
		local placement = getEntranceCFrame(entrance)
		if placement then
			local handle
			local ok, result = pcall(Effect.play, placement, function()
				if handle then
					portals[handle] = nil
				end
			end, version)
			if ok then
				handle = result
				portals[handle] = true
				started += 1
			else
				warn("Portal effect could not start: " .. tostring(result))
			end
		else
			warn("Portal entrance must be a BasePart, Attachment, or Model: " .. entrance:GetFullName())
		end
	end
	if started == 2 then
		local openingTime = 0.1 + (version.hold - version.from) / 30
		task.delay(openingTime + 0.05, function()
			RunService.PreRender:Wait()
			RunService.PreRender:Wait()
			if not destroyed and not finished and openingRound == round
				and ReplicatedStorage:GetAttribute("MatchState") == "Playing"
				and ReplicatedStorage:GetAttribute("WavesStarted") == true
			then
				portalReady:FireServer(openingRound)
			end
		end)
	end
end

local function finishPortals()
	if finished then
		return
	end
	finished = true
	for handle in pairs(portals) do
		handle.release()
	end
end

local function updateMatch()
	local currentRound = ReplicatedStorage:GetAttribute("MatchRound") or 1
	if currentRound ~= round then
		round = currentRound
		for handle in pairs(portals) do
			handle.stop()
		end
		opened = false
		finished = false
	end
	local state = ReplicatedStorage:GetAttribute("MatchState")
	if state == "Victory" or state == "Defeat" then
		if opened then
			finishPortals()
		end
	elseif state == "Playing" and ReplicatedStorage:GetAttribute("WavesStarted") == true then
		openPortals()
	end
end

--// Events \\--

ReplicatedStorage:GetAttributeChangedSignal("MatchRound"):Connect(updateMatch)
ReplicatedStorage:GetAttributeChangedSignal("WavesStarted"):Connect(updateMatch)
ReplicatedStorage:GetAttributeChangedSignal("MatchState"):Connect(updateMatch)
script.Destroying:Connect(function()
	destroyed = true
	for handle in pairs(portals) do
		handle.stop()
	end
end)

--// Setup \\--

task.spawn(function()
	local images = {}
	for _, texture in pairs(Textures) do
		table.insert(images, texture.id)
	end
	local ok, problem = pcall(ContentProvider.PreloadAsync, ContentProvider, images)
	if not ok then
		warn("Portal textures could not be preloaded: " .. tostring(problem))
	end
end)

updateMatch()
