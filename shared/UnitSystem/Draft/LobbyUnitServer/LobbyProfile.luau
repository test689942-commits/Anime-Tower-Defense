--// Setup \\--

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Progression = require(script.Parent:WaitForChild("Progression"))
local RemoveTempUnits = require(game:GetService("ReplicatedStorage"):WaitForChild("UnitSystem"):WaitForChild("RemoveTempUnits"))
local LobbyProfile = {}
local template = {
	SchemaVersion = 1,
	Gems = 0,
	Coins = 0,
	Inventory = {},
	Equipped = {},
	AutoSell = {},
	RedeemedCodes = {},
	Pity = { Legendary = 0, Mythic = 0, Omega = 0 },
	Progress = { Level = 1, XP = 0, TraitTokens = 0 },
}
local store

local function finite(value)
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function integer(value)
	return finite(value) and value >= 0 and value <= 9000000000000 and value % 1 == 0
end

local function array(t, max)
	if type(t) ~= "table" or #t > max then
		return false
	end

	local count = 0
	for key in pairs(t) do
		if type(key) ~= "number" or key % 1 ~= 0 or key < 1 or key > #t then
			return false
		end
		count += 1
	end

	return count == #t
end

local function validate(data, config)
	if
		type(data) ~= "table"
		or data.SchemaVersion ~= 1
		or not integer(data.Gems)
		or not integer(data.Coins)
		or not array(data.Inventory, config.MaxInventory)
		or not array(data.Equipped, config.MaxEquipped)
		or type(data.AutoSell) ~= "table"
		or type(data.Pity) ~= "table"
	then
		return false
	end

	if data.RedeemedCodes ~= nil then
		if type(data.RedeemedCodes) ~= "table" then
			return false
		end
		local count = 0
		for code, redeemed in pairs(data.RedeemedCodes) do
			count += 1
			if
				type(code) ~= "string"
				or #code == 0
				or #code > 64
				or redeemed ~= true
				or count > 1000
			then
				return false
			end
		end
	end

	local progress = data.Progress
	if
		progress ~= nil
		and (
			type(progress) ~= "table"
			or not integer(progress.Level)
			or progress.Level < 1
			or progress.Level > Progression.PlayerLevelCap
			or not integer(progress.XP)
			or progress.XP >= Progression.RequiredXP(progress.Level)
			or not integer(progress.TraitTokens)
		)
	then
		return false
	end

	local owned, equipped = {}, {}
	for _, unit in ipairs(data.Inventory) do
		if
			type(unit) ~= "table"
			or type(unit.Id) ~= "string"
			or #unit.Id == 0
			or #unit.Id > 80
			or owned[unit.Id]
			or type(unit.UnitId) ~= "string"
			or type(unit.Name) ~= "string"
			or type(unit.Rarity) ~= "string"
			or config.RarityRank[unit.Rarity] == nil
			or not integer(unit.Level)
			or unit.Level < 1
			or unit.Level > Progression.UnitLevelCap
			or (unit.XP ~= nil and (not integer(unit.XP) or unit.XP >= Progression.RequiredXP(
				unit.Level
			)))
			or (unit.Trait ~= nil and (type(unit.Trait) ~= "string" or not Progression.Traits[unit.Trait]))
			or (unit.PendingTrait ~= nil and (type(unit.PendingTrait) ~= "string" or not Progression.Traits[unit.PendingTrait]))
			or (unit.TraitLocked ~= nil and type(unit.TraitLocked) ~= "boolean")
			or not integer(unit.PurchaseCost)
			or type(unit.StatTiers) ~= "table"
			or type(unit.Stats) ~= "table"
		then
			return false
		end

		for _, stat in ipairs({ "Damage", "Range", "SPA" }) do
			if
				type(unit.StatTiers[stat]) ~= "string"
				or not config.Multipliers[unit.StatTiers[stat]]
				or not finite(unit.Stats[stat])
				or unit.Stats[stat] < 0
			then
				return false
			end
		end
		owned[unit.Id] = true
	end

	for _, id in ipairs(data.Equipped) do
		if type(id) ~= "string" or not owned[id] or equipped[id] then
			return false
		end
		equipped[id] = true
	end

	for rarity, enabled in pairs(data.AutoSell) do
		if
			type(rarity) ~= "string"
			or config.RarityRank[rarity] == nil
			or type(enabled) ~= "boolean"
		then
			return false
		end
	end

	for _, key in ipairs({ "Legendary", "Mythic", "Omega" }) do
		if not integer(data.Pity[key]) then
			return false
		end
	end

	return true
end

local function currency(stats, name)
	local value = stats:FindFirstChild(name)
	if not value then
		value = Instance.new("IntValue")
		value.Name = name
		value.Parent = stats
	end

	if not (value:IsA("IntValue") or value:IsA("NumberValue")) then
		return nil
	end

	return value
end

function LobbyProfile.Open(player, state, config, profileStore)
	if RunService:IsStudio() then
		local started = os.clock()
		while
			profileStore.DataStoreState == "NotReady"
			and os.clock() - started < 20
			and not state.Leaving
		do
			task.wait(0.25)
		end

		if state.Leaving or player.Parent ~= Players then
			return false
		end

		if profileStore.DataStoreState ~= "Access" then
			warn("[LobbyProfile] Studio API access unavailable; refusing mock persistence")
			player:Kick(
				"Studio data saving needs API access. See the lobby profile setup instructions."
			)
			return false
		end
	end

	if not store then
		local name = RunService:IsStudio() and config.StudioDataStoreName
			or config.LiveDataStoreName
		store = profileStore.New(name, template)
	end

	local ok, profile = pcall(function()
		return store:StartSessionAsync(tostring(player.UserId), {
			Cancel = function()
				return state.Leaving == true or player.Parent ~= Players
			end,
		})
	end)
	if not ok or not profile then
		if not state.Leaving and player.Parent == Players then
			player:Kick("Your data could not be loaded. Please rejoin.")
		end

		return false
	end

	if state.Leaving or player.Parent ~= Players then
		profile:EndSession()
		return false
	end

	local prepared, problem = pcall(function()
		profile:AddUserId(player.UserId)
		profile:Reconcile()
	end)
	if not prepared then
		warn("[LobbyProfile] Could not prepare profile: " .. tostring(problem))
		profile:EndSession()
		player:Kick("Your data could not be loaded. Please rejoin.")
		return false
	end

	if not validate(profile.Data, config) then
		warn(
			"[LobbyProfile] Invalid or unsupported profile; refusing to replace data for "
				.. player.Name
		)
		profile:EndSession()
		player:Kick("Your saved data could not be read. Please contact support.")
		return false
	end

	if
		profile.Data.TestGrantResetComplete ~= nil
		and profile.Data.TestGrantResetComplete ~= true
	then
		profile:EndSession()
		player:Kick("Your saved data could not be read. Please contact support.")
		return false
	end

	RemoveTempUnits.Apply(profile.Data)

	if not profile.Data.Progress then
		profile.Data.Progress = { Level = 1, XP = 0, TraitTokens = 0 }
	end
	local pendingCount = 0
	for _, unit in ipairs(profile.Data.Inventory) do
		if unit.PendingTrait then
			pendingCount += 1
		end
	end

	local refund = pendingCount * Progression.TraitCost
	if profile.Data.Progress.TraitTokens + refund > 9000000000000 then
		profile:EndSession()
		player:Kick("Your trait data could not be migrated. Please contact support.")
		return false
	end

	profile.Data.Progress.TraitTokens += refund
	for _, unit in ipairs(profile.Data.Inventory) do
		unit.XP = unit.XP or 0
		unit.PendingTrait = nil
	end

	if not profile.Data.TestGrantResetComplete then
		profile.Data.Gems = 0
		profile.Data.Coins = 0
		profile.Data.Progress.Level = 1
		profile.Data.Progress.XP = 0
		profile.Data.Progress.TraitTokens = 0
		profile.Data.TestGrantResetComplete = true
	end

	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = player
	end

	local gems, coins = currency(stats, "Gems"), currency(stats, "Coins")
	if not gems or not coins then
		profile:EndSession()
		player:Kick("Currency setup failed. Please rejoin.")
		return false
	end

	gems.Value, coins.Value = profile.Data.Gems, profile.Data.Coins
	state.Inventory, state.Equipped = profile.Data.Inventory, profile.Data.Equipped
	state.AutoSell, state.Pity, state.Profile = profile.Data.AutoSell, profile.Data.Pity, profile
	state.Progress = profile.Data.Progress
	profile.Data.RedeemedCodes = profile.Data.RedeemedCodes or {}
	state.RedeemedCodes = profile.Data.RedeemedCodes

	local function syncCurrency()
		if integer(gems.Value) and integer(coins.Value) then
			profile.Data.Gems, profile.Data.Coins = gems.Value, coins.Value
		else
			warn("[LobbyProfile] Invalid currency value for " .. player.Name)
			state.Ready = false
			if player.Parent == Players then
				player:Kick("Currency error. Please rejoin.")
			end
		end
	end

	local gemsConnection = gems.Changed:Connect(syncCurrency)
	local coinsConnection = coins.Changed:Connect(syncCurrency)
	profile.OnSave:Connect(syncCurrency)
	profile.OnSessionEnd:Connect(function()
		state.Ready = false
		gemsConnection:Disconnect()
		coinsConnection:Disconnect()
		if not state.Leaving and player.Parent == Players then
			player:Kick("Your data session ended. Please rejoin.")
		end
	end)
	state.Ready = true
	return true
end

function LobbyProfile.SyncCurrency(player, state)
	local profile = state.Profile
	if not profile or not profile:IsActive() then
		return
	end

	local stats = player:FindFirstChild("leaderstats")
	local gems, coins =
		stats and stats:FindFirstChild("Gems"), stats and stats:FindFirstChild("Coins")
	if gems and coins and integer(gems.Value) and integer(coins.Value) then
		profile.Data.Gems, profile.Data.Coins = gems.Value, coins.Value
	end
end

function LobbyProfile.Close(player, state)
	state.Ready = false
	state.Leaving = true
	if state.Profile then
		LobbyProfile.SyncCurrency(player, state)
		state.Profile:EndSession()
		state.Profile = nil
	end
end

return LobbyProfile
