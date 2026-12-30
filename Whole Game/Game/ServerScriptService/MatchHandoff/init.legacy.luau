--// Services \\--

local Players = game:GetService("Players")
local MemoryStoreService = game:GetService("MemoryStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local MatchLoadouts = require(script:WaitForChild("MatchLoadouts"))
local handoffs = MemoryStoreService:GetHashMap("MatchLoadoutHandoff_v1")
local LOBBY_PLACE_ID = 110906534535723
local HANDOFF_SECONDS = 300

--// Validation \\--

local function validData(data, player, launchId)
	return type(data) == "table"
		and data.Version == 1
		and data.UserId == player.UserId
		and data.LaunchId == launchId
		and data.Mode == "Story"
		and data.Map == "Chapter1"
		and (data.Difficulty == "Normal" or data.Difficulty == "Hard" or data.Difficulty == "Extreme")
		and type(data.Units) == "table"
		and #data.Units <= 6
		and data.Claim == nil
end

--// Arrival \\--

local function loadPlayer(player)
	player:SetAttribute("MatchLoadoutStatus", "Loading")
	if RunService:IsStudio() then
		player:SetAttribute("MatchLoadoutStatus", "StudioUnavailable")
		return
	end
	local join = player:GetJoinData()
	local data = join.TeleportData
	local id = type(data) == "table" and data.LaunchId
	if (join.SourcePlaceId ~= LOBBY_PLACE_ID and join.SourcePlaceId ~= game.PlaceId)
		or type(id) ~= "string" or #id == 0 or #id > 80 then
		player:SetAttribute("MatchLoadoutStatus", "Unavailable")
		return
	end
	local claim = HttpService:GenerateGUID(false)
	local ok, result = pcall(function()
		return handoffs:UpdateAsync(id, function(record)
			if not validData(record, player, id)
				or (join.SourcePlaceId == game.PlaceId and record.Origin ~= "Retry") then
				return nil
			end
			record.Claim = claim
			return record
		end, HANDOFF_SECONDS)
	end)
	if not ok or type(result) ~= "table" or result.Claim ~= claim or player.Parent ~= Players then
		player:SetAttribute("MatchLoadoutStatus", "Unavailable")
		return
	end
	MatchLoadouts.Set(player, result.Units)
	player:SetAttribute("MatchDifficulty", result.Difficulty)
	player:SetAttribute("MatchLoadoutStatus", "Ready")
end

Players.PlayerAdded:Connect(loadPlayer)
Players.PlayerRemoving:Connect(function(player)
	MatchLoadouts.Remove(player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(loadPlayer, player)
end
