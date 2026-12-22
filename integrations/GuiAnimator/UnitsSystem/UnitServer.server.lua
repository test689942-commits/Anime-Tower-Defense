--// Setup \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local config = require(script:WaitForChild("Config"))
local models = require(script:WaitForChild("ModelUtil"))
local Progression = require(script:WaitForChild("Progression"))
local testSession = RunService:IsStudio() and not config.EnableStudioSaving
local lobbyProfile, profileStore
if not testSession then
	lobbyProfile = require(script:WaitForChild("LobbyProfile"))
	profileStore = require(script:WaitForChild("ProfileStore"))
end

local remote = ReplicatedStorage:FindFirstChild("LobbyUnitsRequest")
if not remote then
	remote = Instance.new("RemoteFunction")
	remote.Name = "LobbyUnitsRequest"
	remote.Parent = ReplicatedStorage
end

assert(remote:IsA("RemoteFunction"), "LobbyUnitsRequest must be a RemoteFunction")
local states, lastRequest = {}, {}
local random = Random.new()

local function stateFor(player)
	if not states[player] then
		states[player] = {
			Inventory = {},
			Equipped = {},
			AutoSell = {},
			Pity = { Legendary = 0, Mythic = 0, Omega = 0 },
			Progress = { Level = 1, XP = 0, TraitTokens = 0 },
			Ready = false,
		}
	end

	return states[player]
end

local function weightedChoice(entries, weightFor)
	local total = 0
	for _, entry in ipairs(entries) do
		total += weightFor(entry)
	end

	local rollValue, sum = random:NextNumber(0, total), 0
	for _, entry in ipairs(entries) do
		sum += weightFor(entry)
		if rollValue < sum then
			return entry[1]
		end
	end

	return entries[#entries][1]
end

local function roll(rarity)
	local bonus = config.StatRarityFactors[rarity] or 1
	return weightedChoice(config.TierWeights, function(entry)
		return entry[2] * (entry[1] == "F" and 1 or bonus)
	end)
end

local function round(value)
	return math.floor(value * 100 + 0.5) / 100
end

local function newUnit(featured)
	local base = config.Unit
	local rarity = featured and featured.Rarity or base.Rarity
	local tiers = { Damage = roll(rarity), Range = roll(rarity), SPA = roll(rarity) }
	return {
		Id = HttpService:GenerateGUID(false),
		UnitId = featured and featured.UnitId or base.Id,
		Name = featured and featured.Name or base.Name,
		Rarity = featured and featured.Rarity or base.Rarity,
		Level = base.Level,
		XP = 0,
		PurchaseCost = config.SummonPrice,
		StatTiers = tiers,
		Stats = {
			Damage = round(base.Damage * config.Multipliers[tiers.Damage].Power),
			Range = round(base.Range * config.Multipliers[tiers.Range].Power),
			SPA = round(base.SPA / config.Multipliers[tiers.SPA].Speed),
		},
	}
end

local function findUnit(state, id)
	for _, unit in ipairs(state.Inventory) do
		if unit.Id == id then
			return unit
		end
	end
end

local function refreshFollowers(player)
	local state = stateFor(player)
	local folder = player:FindFirstChild("LobbyEquippedUnits")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "LobbyEquippedUnits"
		folder.Parent = player
	end

	if not folder:IsA("Folder") then
		warn("LobbyEquippedUnits must be a Folder")
		return
	end

	folder:ClearAllChildren()
	for index, id in ipairs(state.Equipped) do
		local slot = Instance.new("StringValue")
		slot.Name = "Slot" .. index
		slot.Value = id
		slot.Parent = folder
	end
end

local function testUnit(rarity)
	return { UnitId = "TempUnit_" .. rarity, Name = config.Unit.Name, Rarity = rarity }
end

local function studioSummonRarity(state)
	local pity, limits = state.Pity, config.StudioPityLimits
	local rarity
	for _, target in ipairs({ "Omega", "Mythic", "Legendary" }) do
		if pity[target] + 1 >= limits[target] then
			rarity = target
			break
		end
	end

	if not rarity then
		rarity = weightedChoice(config.StudioRarityWeights, function(item)
			return item[2]
		end)
	end

	local rank = config.RarityRank[rarity]
	for _, target in ipairs({ "Legendary", "Mythic", "Omega" }) do
		if rank >= config.RarityRank[target] then
			pity[target] = 0
		else
			pity[target] += 1
		end
	end

	return rarity
end

local function bannerSnapshot()
	local unit = config.Unit
	local featured, possible, odds = {}, {}, {}
	if RunService:IsStudio() then
		for index, rarity in ipairs({ "Legendary", "Omega", "Mythic" }) do
			featured[index] = testUnit(rarity)
		end

		local total = 0
		for _, entry in ipairs(config.StudioRarityWeights) do
			total += entry[2]
		end

		for _, entry in ipairs(config.StudioRarityWeights) do
			table.insert(possible, testUnit(entry[1]))
			table.insert(odds, { Rarity = entry[1], Chance = entry[2] / total * 100 })
		end
	else
		for index = 1, 3 do
			featured[index] = { UnitId = unit.Id, Name = unit.Name, Rarity = unit.Rarity }
		end
		possible[1] = { UnitId = unit.Id, Name = unit.Name, Rarity = unit.Rarity }
		odds[1] = { Rarity = unit.Rarity, Chance = 100 }
	end

	local period = config.BannerRefreshSeconds
	local now = workspace:GetServerTimeNow()
	return {
		Featured = featured,
		Possible = possible,
		Odds = odds,
		RefreshAt = (math.floor(now / period) + 1) * period,
	}
end

local function updatePlayerProgress(player, state)
	local progress = state.Progress
	player:SetAttribute("LobbyTraitTokens", progress.TraitTokens)
	player:SetAttribute("LobbyPlayerLevel", progress.Level)
	player:SetAttribute("LobbyPlayerXP", progress.XP)
	player:SetAttribute("LobbyPlayerXPRequired", Progression.RequiredXP(progress.Level))
	player:SetAttribute("Level", progress.Level)
	player:SetAttribute("LobbyLevel", progress.Level)
	local stats = player:FindFirstChild("leaderstats")
	local level = stats and stats:FindFirstChild("Level")
	if stats and not level then
		level = Instance.new("IntValue")
		level.Name = "Level"
		level.Parent = stats
	end
	if level and (level:IsA("IntValue") or level:IsA("NumberValue")) then
		level.Value = progress.Level
	end
end

local function snapshot(state)
	local pity
	if RunService:IsStudio() then
		pity = {
			Legendary = state.Pity.Legendary,
			Mythic = state.Pity.Mythic,
			Omega = state.Pity.Omega,
		}
	end

	local settings = {}
	for rarity in pairs(config.RarityRank) do
		settings[rarity] = state.AutoSell[rarity] == true
	end

	local inventory = {}
	for index, unit in ipairs(state.Inventory) do
		local view = table.clone(unit)
		view.XP = unit.XP or 0
		view.XPRequired = Progression.RequiredXP(unit.Level)
		view.EffectiveStats = Progression.EffectiveStats(unit)
		inventory[index] = view
	end

	local limits = RunService:IsStudio() and config.StudioPityLimits or nil
	return {
		Inventory = inventory,
		Progress = table.clone(state.Progress),
		TraitDefinitions = Progression.Traits,
		TraitOrder = Progression.TraitOrder,
		TraitCost = Progression.TraitCost,
		Equipped = state.Equipped,
		Capacity = config.MaxInventory,
		Pity = pity,
		PityLimits = limits,
		AutoSell = settings,
	}
end

remote.OnServerInvoke = function(player, action, argument)
	if type(action) ~= "string" then
		return { Ok = false, Error = "Invalid request" }
	end

	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.2 then
		return { Ok = false, Error = "Please wait" }
	end
	lastRequest[player] = now
	local state = stateFor(player)
	if not state.Ready or (state.Profile and not state.Profile:IsActive()) then
		return { Ok = false, Error = "Player data is still loading or unavailable" }
	end

	if action == "Get" then
		return { Ok = true, Data = snapshot(state), Banner = bannerSnapshot() }
	end

	if action == "RerollTrait" or action == "ResolveTrait" or action == "StudioAwardXP" then
		if type(argument) ~= "table" or type(argument.UnitId) ~= "string" then
			return { Ok = false, Error = "Invalid unit selection" }
		end

		local unit = findUnit(state, argument.UnitId)
		if not unit then
			return { Ok = false, Error = "Unit not owned" }
		end

		if action == "RerollTrait" then
			if unit.PendingTrait then
				return { Ok = false, Error = "Keep or replace the pending trait first" }
			end
			if state.Progress.TraitTokens < Progression.TraitCost then
				return { Ok = false, Error = "Not enough Trait Tokens" }
			end

			local entries = {}
			for _, traitName in ipairs(Progression.TraitOrder) do
				table.insert(entries, { traitName, Progression.Traits[traitName].Weight })
			end
			unit.Trait = weightedChoice(entries, function(entry)
				return entry[2]
			end)
			unit.TraitLocked = nil
			state.Progress.TraitTokens -= Progression.TraitCost
			player:SetAttribute("LobbyTraitTokens", state.Progress.TraitTokens)
		elseif action == "ResolveTrait" then
			if
				not unit.PendingTrait
				or (argument.Choice ~= "Keep" and argument.Choice ~= "Replace")
			then
				return { Ok = false, Error = "No pending trait choice" }
			end
			if argument.Choice == "Replace" then
				unit.Trait = unit.PendingTrait
			end
			unit.PendingTrait = nil
		elseif action == "StudioAwardXP" then
			if not RunService:IsStudio() then
				return { Ok = false, Error = "Studio testing only" }
			end
			unit.XP = unit.XP or 0
			Progression.AddXP(unit, Progression.StudioXP, Progression.UnitLevelCap)
			Progression.AddXP(state.Progress, Progression.StudioXP, Progression.PlayerLevelCap)
			updatePlayerProgress(player, state)
		end

		return {
			Ok = true,
			Data = snapshot(state),
			Banner = bannerSnapshot(),
			RolledTrait = action == "RerollTrait" and unit.Trait or nil,
		}
	end

	if action == "SetAutoSell" then
		if
			type(argument) ~= "table"
			or type(argument.Rarity) ~= "string"
			or config.RarityRank[argument.Rarity] == nil
			or type(argument.Enabled) ~= "boolean"
		then
			return { Ok = false, Error = "Invalid auto-sell setting" }
		end

		state.AutoSell[argument.Rarity] = argument.Enabled
		return { Ok = true, Data = snapshot(state), Banner = bannerSnapshot() }
	end

	if action == "Summon" then
		local count = argument
		if count ~= 1 and count ~= 10 then
			return { Ok = false, Error = "Invalid summon amount" }
		end

		local leaderstats = player:FindFirstChild("leaderstats")
		local gems = leaderstats and leaderstats:FindFirstChild("Gems")
		local cost = config.SummonPrice * count
		if
			not gems
			or not (gems:IsA("IntValue") or gems:IsA("NumberValue"))
			or gems.Value ~= gems.Value
			or math.abs(gems.Value) == math.huge
		then
			return { Ok = false, Error = "Gems unavailable" }
		end

		if gems.Value < cost then
			return {
				Ok = false,
				Error = "Not enough Gems",
				Code = "InsufficientGems",
				RequiredGems = cost,
				CurrentGems = math.max(0, gems.Value),
			}
		end

		local banner = bannerSnapshot()
		local staged = {
			Pity = {
				Legendary = state.Pity.Legendary,
				Mythic = state.Pity.Mythic,
				Omega = state.Pity.Omega,
			},
		}
		local summoned, kept, refund = {}, {}, 0
		for _ = 1, count do
			local entry
			if RunService:IsStudio() then
				entry = testUnit(studioSummonRarity(staged))
			end

			local unit = newUnit(entry)
			if state.AutoSell[unit.Rarity] then
				unit.AutoSold = true
				unit.SellRefund = math.floor(unit.PurchaseCost * config.SellRefundRate)
				refund += unit.SellRefund
			else
				table.insert(kept, unit)
			end

			table.insert(summoned, unit)
		end

		if #state.Inventory + #kept > config.MaxInventory then
			return { Ok = false, Error = "Inventory full: not enough room for kept units" }
		end

		gems.Value = gems.Value - cost + refund
		state.Pity = staged.Pity
		if state.Profile then
			state.Profile.Data.Pity = state.Pity
		end

		if lobbyProfile then
			lobbyProfile.SyncCurrency(player, state)
		end

		for _, unit in ipairs(kept) do
			table.insert(state.Inventory, unit)
		end

		return {
			Ok = true,
			Data = snapshot(state),
			Banner = banner,
			Summoned = summoned,
			AutoSellRefund = refund,
		}
	end

	if action == "Sell" then
		if type(argument) ~= "table" or #argument < 1 or #argument > config.MaxInventory then
			return { Ok = false, Error = "Invalid selection" }
		end

		local count, seen, refund = #argument, {}, 0
		for key in pairs(argument) do
			if type(key) ~= "number" or key % 1 ~= 0 or key < 1 or key > count then
				return { Ok = false, Error = "Invalid selection" }
			end
		end

		for index = 1, count do
			local id = argument[index]
			if type(id) ~= "string" or #id > 80 or seen[id] then
				return { Ok = false, Error = "Invalid selection" }
			end

			local unit = findUnit(state, id)
			if not unit then
				return { Ok = false, Error = "Unit not owned" }
			end

			local price = unit.PurchaseCost
			if type(price) ~= "number" or price ~= price or price == math.huge or price < 0 then
				return { Ok = false, Error = "Unit purchase price unavailable" }
			end
			seen[id] = true
			refund += math.floor(price * config.SellRefundRate)
		end

		local leaderstats = player:FindFirstChild("leaderstats")
		local gems = leaderstats and leaderstats:FindFirstChild("Gems")
		if
			not gems
			or not (gems:IsA("IntValue") or gems:IsA("NumberValue"))
			or gems.Value ~= gems.Value
			or math.abs(gems.Value) == math.huge
		then
			return { Ok = false, Error = "Gems unavailable" }
		end

		local equipmentChanged = false
		for index = #state.Equipped, 1, -1 do
			if seen[state.Equipped[index]] then
				table.remove(state.Equipped, index)
				equipmentChanged = true
			end
		end

		for index = #state.Inventory, 1, -1 do
			if seen[state.Inventory[index].Id] then
				table.remove(state.Inventory, index)
			end
		end

		gems.Value += refund
		if lobbyProfile then
			lobbyProfile.SyncCurrency(player, state)
		end

		if equipmentChanged then
			refreshFollowers(player)
		end

		return { Ok = true, Data = snapshot(state), Banner = bannerSnapshot(), Refund = refund }
	end

	if action == "Equip" then
		if type(argument) ~= "string" or #argument > 80 or not findUnit(state, argument) then
			return { Ok = false, Error = "Unit not owned" }
		end

		local index = table.find(state.Equipped, argument)
		if index then
			table.remove(state.Equipped, index)
		elseif #state.Equipped < config.MaxEquipped then
			table.insert(state.Equipped, argument)
		else
			return { Ok = false, Error = "All " .. config.MaxEquipped .. " slots are occupied" }
		end

		refreshFollowers(player)
		return { Ok = true, Data = snapshot(state), Banner = bannerSnapshot() }
	end

	return { Ok = false, Error = "Unknown action" }
end

local function playerAdded(player)
	stateFor(player)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = player
	end

	if not stats:FindFirstChild("Gems") then
		local gems = Instance.new("IntValue")
		gems.Name = "Gems"
		gems.Value = 0
		gems.Parent = stats
	end

	if testSession then
		local progress = stateFor(player).Progress
		progress.Level = 100
		progress.TraitTokens = Progression.StudioTraitTokens
		player:SetAttribute("Level", 100)
		player:SetAttribute("LobbyLevel", 100)
		local level = stats:FindFirstChild("Level")
		if not level then
			level = Instance.new("IntValue")
			level.Name = "Level"
			level.Parent = stats
		end

		if level:IsA("IntValue") or level:IsA("NumberValue") then
			level.Value = 100
		end

		task.delay(1, function()
			local state = states[player]
			if not state or player.Parent ~= Players then
				return
			end

			local currentStats = player:FindFirstChild("leaderstats")
			if not currentStats then
				currentStats = Instance.new("Folder")
				currentStats.Name = "leaderstats"
				currentStats.Parent = player
			end

			local valid = true
			for name, amount in pairs({ Gems = 99999, Coins = 999999 }) do
				local value = currentStats:FindFirstChild(name)
				if not value then
					value = Instance.new("IntValue")
					value.Name = name
					value.Parent = currentStats
				end

				if value:IsA("IntValue") or value:IsA("NumberValue") then
					value.Value = amount
				else
					valid = false
					warn(
						"[LobbyUnits] Cannot set "
							.. name
							.. ": existing leaderstat must be an IntValue or NumberValue"
					)
				end
			end

			state.Ready = valid
			updatePlayerProgress(player, state)
		end)
	else
		task.spawn(function()
			local state = states[player]
			if not state then
				return
			end

			local ok, opened = pcall(lobbyProfile.Open, player, state, config, profileStore)
			if not ok then
				warn("[LobbyProfile] Unexpected load error: " .. tostring(opened))
				if not state.Leaving and player.Parent == Players then
					player:Kick("Your data could not be loaded. Please rejoin.")
				end
			elseif opened and states[player] == state then
				updatePlayerProgress(player, state)
				refreshFollowers(player)
			end
		end)
	end

	refreshFollowers(player)
end

Players.PlayerAdded:Connect(playerAdded)
Players.PlayerRemoving:Connect(function(player)
	local state = states[player]
	if state and lobbyProfile then
		lobbyProfile.Close(player, state)
	end
	states[player] = nil
	lastRequest[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(playerAdded, player)
end
