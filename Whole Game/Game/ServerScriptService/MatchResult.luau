--// Services \\--

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local MatchResult = {}
local LOBBY_PLACE_ID = 110906534535723
local RETURN_DELAY = 15
local REWARDS = {
	Normal = { Coins = 100, Gems = 10, TraitTokens = 0 },
	Hard = { Coins = 200, Gems = 20, TraitTokens = 1 },
	Extreme = { Coins = 350, Gems = 35, TraitTokens = 2 },
}
local rewards = DataStoreService:GetDataStore("MatchRewardInbox_v1")
local states = {}
local retryHandler
local requests = ReplicatedStorage:FindFirstChild("MatchResultRequest")
if not requests then
	requests = Instance.new("RemoteEvent")
	requests.Name = "MatchResultRequest"
	requests:SetAttribute("MatchResultOwned", true)
	requests.Parent = ReplicatedStorage
end
assert(requests:IsA("RemoteEvent") and requests:GetAttribute("MatchResultOwned") == true, "Unexpected MatchResultRequest")

--// Delivery \\--

local function queueReward(player, id, difficulty)
	local key = tostring(player.UserId)
	local ok, result = pcall(function()
		return rewards:UpdateAsync(key, function(inbox)
			if inbox ~= nil and type(inbox) ~= "table" then
				return nil
			end
			inbox = inbox or {}
			local count = 0
			for _ in pairs(inbox) do
				count += 1
			end
			if count >= 50 and not inbox[id] then
				return nil
			end
			inbox[id] = { Version = 1, Mode = "Story", Map = "Chapter1", Difficulty = difficulty }
			return inbox
		end)
	end)
	return ok and type(result) == "table" and result[id] ~= nil
end

local function returnPlayer(player, outcome, state)
	local studio = RunService:IsStudio()
	local deadline = Workspace:GetServerTimeNow() + RETURN_DELAY
	player:SetAttribute("MatchReturnAt", deadline)
	player:SetAttribute("MatchReturnStatus", "Countdown")
	if not studio and outcome == "Victory" then
		local difficulty = player:GetAttribute("MatchDifficulty")
		if player:GetAttribute("MatchLoadoutStatus") ~= "Ready" or not REWARDS[difficulty] then
			player:SetAttribute("MatchReturnStatus", "Unverified")
			return
		end
		local id = HttpService:GenerateGUID(false)
		while player.Parent == Players and states[player] == state do
			player:SetAttribute("MatchReturnStatus", "SavingReward")
			if queueReward(player, id, difficulty) then
				player:SetAttribute("MatchRewardQueued", true)
				break
			end
			player:SetAttribute("MatchReturnStatus", "RewardRetry")
			task.wait(5)
		end
	end
	if player.Parent ~= Players or states[player] ~= state then
		return
	end
	player:SetAttribute("MatchReturnStatus", "Countdown")
	while player.Parent == Players and states[player] == state do
		local action = state.action
		if action == "Retry" then
			state.action = nil
			state.busy = true
			player:SetAttribute("MatchReturnStatus", "Retrying")
			local ok, restarted = pcall(function()
				return retryHandler and retryHandler(player)
			end)
			if ok and restarted == true then
				states[player] = nil
				return
			end
			state.busy = false
			player:SetAttribute("MatchReturnStatus", "RetryUnavailable")
		elseif action == "Leave" or (deadline and Workspace:GetServerTimeNow() >= deadline) then
			state.action = nil
			if studio then
				deadline = nil
				player:SetAttribute("MatchReturnStatus", "ReturnUnavailable")
			else
				state.busy = true
				player:SetAttribute("MatchReturnStatus", "Returning")
				local ok = pcall(TeleportService.TeleportAsync, TeleportService, LOBBY_PLACE_ID, { player })
				task.wait(ok and 10 or 2)
				if player.Parent ~= Players or states[player] ~= state then
					return
				end
				state.busy = false
				deadline = Workspace:GetServerTimeNow() + 10
				player:SetAttribute("MatchReturnAt", deadline)
				player:SetAttribute("MatchReturnStatus", "TeleportRetry")
			end
		end
		task.wait(0.2)
	end
end

--// Match Results \\--

requests.OnServerEvent:Connect(function(player, action)
	local state = states[player]
	if not state or state.busy or (action ~= "Leave" and action ~= "Retry") then
		return
	end
	state.action = action
end)

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)

function MatchResult.RegisterRetry(callback)
	assert(type(callback) == "function" and not retryHandler, "Invalid match retry handler")
	retryHandler = callback
end

function MatchResult.Finish(outcome)
	if outcome ~= "Victory" and outcome ~= "Defeat" then
		return
	end
	local reward = REWARDS[ReplicatedStorage:GetAttribute("MatchDifficulty")] or REWARDS.Normal
	local startTime = ReplicatedStorage:GetAttribute("MatchStartedAt")
	ReplicatedStorage:SetAttribute("MatchDuration", type(startTime) == "number" and math.max(0, Workspace:GetServerTimeNow() - startTime) or 0)
	ReplicatedStorage:SetAttribute("MatchRewardCoins", outcome == "Victory" and reward.Coins or 0)
	ReplicatedStorage:SetAttribute("MatchRewardGems", outcome == "Victory" and reward.Gems or 0)
	ReplicatedStorage:SetAttribute("MatchRewardTraitTokens", outcome == "Victory" and reward.TraitTokens or 0)
	local players = Players:GetPlayers()
	local soloPlayer = players[1]
	ReplicatedStorage:SetAttribute("MatchResultDamage", soloPlayer and (soloPlayer:GetAttribute("MatchDamageDealt") or 0) or 0)
	ReplicatedStorage:SetAttribute("MatchResultKills", soloPlayer and (soloPlayer:GetAttribute("MatchEnemiesKilled") or 0) or 0)
	for _, player in ipairs(players) do
		local state = { busy = false }
		states[player] = state
		task.spawn(returnPlayer, player, outcome, state)
	end
	ReplicatedStorage:SetAttribute("MatchResultRound", ReplicatedStorage:GetAttribute("MatchRound") or 1)
	ReplicatedStorage:SetAttribute("MatchResultReady", true)
end

return MatchResult
