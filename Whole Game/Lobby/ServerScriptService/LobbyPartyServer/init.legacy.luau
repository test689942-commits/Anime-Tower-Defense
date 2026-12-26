--// Services \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local config = require(script:WaitForChild("PartyConfig"))
local selection = require(script:WaitForChild("PartySelection"))

--// Setup \\--

local remote = ReplicatedStorage:FindFirstChild("LobbyPartyRequest")
if not remote then
	remote = Instance.new("RemoteFunction")
	remote.Name = "LobbyPartyRequest"
	remote:SetAttribute("LobbyPartyOwnedRemote", true)
	remote.Parent = ReplicatedStorage
end
assert(
	remote:IsA("RemoteFunction") and remote:GetAttribute("LobbyPartyOwnedRemote") == true,
	"LobbyPartyRequest is not the expected party remote"
)
local selected, lastRequest, launching = {}, {}, {}

TeleportService.TeleportInitFailed:Connect(function(player, _result, _message, placeId, options)
	if placeId ~= config.GamePlaceId or not options then
		return
	end
	local ok, data = pcall(options.GetTeleportData, options)
	if ok and type(data) == "table" and data.LaunchId == launching[player] then
		launching[player] = nil
	end
end)

--// Requests \\--

remote.OnServerInvoke = function(player, action, argument)
	if type(action) ~= "string" then
		return { Ok = false, Error = "Invalid request." }
	end
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.2 then
		return { Ok = false, Error = "Please wait." }
	end
	lastRequest[player] = now

	if action == "Get" then
		local current = selected[player] or assert(selection.Validate(config, config.Default))
		return {
			Ok = true,
			Selection = current,
			Maps = config.Maps,
			Modes = config.Modes,
			Difficulties = config.Difficulties,
		}
	end
	if action == "Select" then
		local result, problem = selection.Validate(config, argument)
		if not result then
			return { Ok = false, Error = problem }
		end
		selected[player] = result
		return { Ok = true, Selection = result }
	end
	if action == "Start" then
		if RunService:IsStudio() then
			return {
				Ok = false,
				Error = "Test place teleports in the published experience, not Studio.",
			}
		end
		if game.PlaceId ~= config.LobbyPlaceId then
			return { Ok = false, Error = "This lobby is not configured for match launching." }
		end
		if launching[player] then
			return { Ok = false, Error = "Your match is already starting." }
		end
		local current = selected[player] or assert(selection.Validate(config, config.Default))
		current = selection.Validate(config, current)
		if not current or not current.LaunchAvailable then
			return { Ok = false, Error = "Only Chapter 1, Story, Normal is available for testing." }
		end
		local token = HttpService:GenerateGUID(false)
		launching[player] = token
		local ok = pcall(function()
			local options = Instance.new("TeleportOptions")
			options.ShouldReserveServer = true
			options:SetTeleportData({
				Version = 1,
				LaunchId = token,
				Mode = current.Mode,
				Map = current.Map,
				Difficulty = current.Difficulty,
			})
			TeleportService:TeleportAsync(config.GamePlaceId, { player }, options)
		end)
		if not ok then
			if launching[player] == token then
				launching[player] = nil
			end
			return { Ok = false, Error = "Could not start your match. Please try again." }
		end
		task.delay(20, function()
			if launching[player] == token then
				launching[player] = nil
			end
		end)
		return { Ok = true, LaunchId = token }
	end
	return { Ok = false, Error = "Unknown request." }
end

Players.PlayerRemoving:Connect(function(player)
	selected[player] = nil
	lastRequest[player] = nil
	launching[player] = nil
end)
