--// Services \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
local selected, lastRequest = {}, {}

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
		return {
			Ok = false,
			Error = "The game area is not ready yet.",
			Code = "GameAreaUnavailable",
		}
	end
	return { Ok = false, Error = "Unknown request." }
end

Players.PlayerRemoving:Connect(function(player)
	selected[player] = nil
	lastRequest[player] = nil
end)
