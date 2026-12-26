--// Setup \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local config = require(script:WaitForChild("Config"))
local models = require(script:WaitForChild("ModelUtil"))
local Progression = require(script:WaitForChild("Progression"))
local LobbyAdmin = require(script:WaitForChild("LobbyAdmin"))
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
			RedeemedCodes = {},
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

local function summonRarity(state)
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
	local featured, possible, odds = {}, {}, {}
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
	local pity = {
		Legendary = state.Pity.Legendary,
		Mythic = state.Pity.Mythic,
		Omega = state.Pity.Omega,
	}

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

	local limits = config.StudioPityLimits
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

local function validAmount(amount, maximum)
	return type(amount) == "number"
		and amount == amount
		and amount > 0
		and amount <= maximum
		and amount % 1 == 0
end

local function notifyInventory(player)
	player:SetAttribute(
		"LobbyInventoryRevision",
		(player:GetAttribute("LobbyInventoryRevision") or 0) + 1
	)
end

local function resolveAdminUnit(state, argument)
	local unit
	if type(argument) == "table" then
		local unitId, copy = argument.UnitId, argument.Copy
		if
			type(unitId) ~= "string" or (copy ~= nil and not validAmount(copy, config.MaxInventory))
		then
			return nil, "Invalid unit or copy number."
		end
		local matches = {}
		for _, owned in ipairs(state.Inventory) do
			local isBaseVariant = unitId == config.Unit.Id
				and owned.UnitId == config.Unit.Id .. "_" .. owned.Rarity
				and config.RarityRank[owned.Rarity] ~= nil
			if owned.UnitId == unitId or isBaseVariant then
				table.insert(matches, owned)
			end
		end
		if #matches > 1 and copy == nil then
			return nil,
				"Multiple copies found: specify a copy number from 1 to "
					.. #matches
					.. " in inventory order."
		end
		unit = matches[copy or 1]
	else
		local index = type(argument) == "string" and tonumber(argument)
		unit = index and index % 1 == 0 and state.Inventory[index] or findUnit(state, argument)
	end
	if not unit then
		return nil, "Unit or copy not found in this player's inventory."
	end
	return unit
end

local function adminGrant(target, action, argument, amount)
	local state = states[target]
	if not state or not state.Ready or (state.Profile and not state.Profile:IsActive()) then
		return "Player data is still loading or unavailable."
	end
	if action == "Items" then
		return "Items are not implemented yet; no item was granted."
	end
	if action == "Coins" or action == "Gems" then
		if not validAmount(argument, 9000000000000) then
			return "Amount must be a positive whole number."
		end
		local stats = target:FindFirstChild("leaderstats")
		local balance = stats and stats:FindFirstChild(action)
		if not balance or not (balance:IsA("IntValue") or balance:IsA("NumberValue")) then
			return action .. " is unavailable."
		end
		if
			not validAmount(balance.Value + argument, 9000000000000)
			or balance.Value < 0
			or balance.Value % 1 ~= 0
		then
			return "The resulting balance would be invalid or exceed the limit."
		end
		balance.Value += argument
		return "Gave " .. argument .. " " .. action .. " to " .. target.Name .. "."
	end
	if action == "TraitTokens" then
		if
			not validAmount(argument, 9000000000000)
			or state.Progress.TraitTokens + argument > 9000000000000
		then
			return "Invalid amount or Trait Token limit exceeded."
		end
		state.Progress.TraitTokens += argument
		updatePlayerProgress(target, state)
		notifyInventory(target)
		return "Gave " .. argument .. " Trait Tokens to " .. target.Name .. "."
	end
	if action == "PlayerLevels" then
		if
			not validAmount(argument, Progression.PlayerLevelCap)
			or state.Progress.Level + argument > Progression.PlayerLevelCap
		then
			return "Invalid amount or player level cap exceeded."
		end
		state.Progress.Level += argument
		if state.Progress.Level == Progression.PlayerLevelCap then
			state.Progress.XP = 0
		end
		updatePlayerProgress(target, state)
		notifyInventory(target)
		return "Player level is now " .. state.Progress.Level .. "."
	end
	if action == "UnitLevels" then
		local unit, problem = resolveAdminUnit(state, argument)
		if not unit then
			return problem
		end
		if
			not validAmount(amount, Progression.UnitLevelCap)
			or unit.Level + amount > Progression.UnitLevelCap
		then
			return "Invalid amount or unit level cap exceeded."
		end
		unit.Level += amount
		if unit.Level == Progression.UnitLevelCap then
			unit.XP = 0
		end
		notifyInventory(target)
		return unit.Name .. " is now level " .. unit.Level .. "."
	end
	if action == "UnitTrait" then
		if type(argument) ~= "table" or type(argument.Trait) ~= "string" then
			return "Invalid unit or trait."
		end
		local trait = Progression.Traits[argument.Trait]
		if not trait then
			return "Unknown trait."
		end
		local unit, problem = resolveAdminUnit(state, argument)
		if not unit then
			return problem
		end
		unit.Trait = argument.Trait
		unit.PendingTrait = nil
		unit.TraitLocked = nil
		notifyInventory(target)
		return unit.Name .. " trait is now " .. trait.DisplayName .. "."
	end
	if action == "UnitStatTier" then
		if type(argument) ~= "table" then
			return "Invalid unit selection."
		end
		local requested = {}
		if argument.Tiers ~= nil then
			if type(argument.Tiers) ~= "table" then
				return "Invalid tiers."
			end
			for _, stat in ipairs({ "Damage", "Range", "SPA" }) do
				requested[stat] = argument.Tiers[stat]
				if requested[stat] == nil then
					return "Choose a tier for each stat."
				end
			end
		elseif argument.Stat == "All" then
			requested = { Damage = argument.Tier, Range = argument.Tier, SPA = argument.Tier }
			if argument.Tier == nil then
				return "Choose a tier from F to S."
			end
		elseif argument.Stat == "Damage" or argument.Stat == "Range" or argument.Stat == "SPA" then
			if argument.Tier == nil then
				return "Choose a tier from F to S."
			end
			requested[argument.Stat] = argument.Tier
		else
			return "Choose Damage, Range, SPA, or All."
		end
		local unit, problem = resolveAdminUnit(state, argument)
		if not unit then
			return problem
		end
		local isBase = unit.UnitId == config.Unit.Id
			or (
				unit.UnitId == config.Unit.Id .. "_" .. unit.Rarity
				and config.RarityRank[unit.Rarity] ~= nil
			)
		if not isBase then
			return "Base stats are not available for this unit."
		end
		local values = {}
		for stat, tier in pairs(requested) do
			if
				tier ~= "F"
				and tier ~= "E"
				and tier ~= "D"
				and tier ~= "C"
				and tier ~= "B"
				and tier ~= "A"
				and tier ~= "S"
			then
				return "Choose a tier from F to S."
			end
			local multiplier, base = config.Multipliers[tier], config.Unit[stat]
			if not multiplier or type(base) ~= "number" then
				return "Base stats are not available for this unit."
			end
			values[stat] = stat == "SPA" and round(base / multiplier.Speed)
				or round(base * multiplier.Power)
		end
		for stat, value in pairs(values) do
			unit.StatTiers[stat] = requested[stat]
			unit.Stats[stat] = value
		end
		notifyInventory(target)
		if argument.Stat and argument.Stat ~= "All" then
			return unit.Name .. " " .. argument.Stat .. " tier is now " .. argument.Tier .. "."
		end
		return unit.Name .. " stat tiers updated."
	end
	if action == "CopyUnit" then
		if type(argument) ~= "table" then
			return "Invalid unit selection."
		end
		local count = argument.Amount
		if count == nil then
			count = 1
		end
		if not validAmount(count, config.MaxInventory) then
			return "Amount must be a positive whole number."
		end
		local unit, problem = resolveAdminUnit(state, argument)
		if not unit then
			return problem
		end
		if #state.Inventory + count > config.MaxInventory then
			return "Inventory does not have enough space."
		end
		for _ = 1, count do
			local clone = {
				Id = HttpService:GenerateGUID(false),
				UnitId = unit.UnitId,
				Name = unit.Name,
				Rarity = unit.Rarity,
				Level = unit.Level,
				XP = unit.XP or 0,
				Trait = unit.Trait,
				StatTiers = table.clone(unit.StatTiers),
				Stats = table.clone(unit.Stats),
				PurchaseCost = 0,
			}
			table.insert(state.Inventory, clone)
		end
		notifyInventory(target)
		return "Copied " .. unit.Name .. " " .. count .. " time(s)."
	end
	if action == "Units" then
		if type(argument) ~= "string" or not validAmount(amount, config.MaxInventory) then
			return "Specify a valid unit ID and positive amount."
		end
		if #state.Inventory + amount > config.MaxInventory then
			return "Inventory does not have enough space."
		end
		local entry
		if argument ~= config.Unit.Id then
			for rarity in pairs(config.RarityRank) do
				if argument == "TempUnit_" .. rarity then
					entry = testUnit(rarity)
					break
				end
			end
			if not entry then
				return "Unknown unit ID. Currently available: TempUnit and TempUnit_<rarity>."
			end
		end
		for _ = 1, amount do
			local unit = newUnit(entry)
			unit.PurchaseCost = 0
			table.insert(state.Inventory, unit)
		end
		notifyInventory(target)
		return "Gave " .. amount .. " " .. argument .. " to " .. target.Name .. "."
	end
	return "Unknown grant action."
end

LobbyAdmin.Configure(adminGrant)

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

	if action == "RedeemCode" then
		if type(argument) ~= "string" or #argument > 64 then
			return { Ok = false, Error = "Invalid code." }
		end
		local code = string.upper(string.match(argument, "^%s*(.-)%s*$"))
		if code ~= "TEST" then
			return { Ok = false, Error = "That code is invalid or expired." }
		end
		local stats = player:FindFirstChild("leaderstats")
		local coins = stats and stats:FindFirstChild("Coins")
		local gems = stats and stats:FindFirstChild("Gems")
		if
			not coins
			or not gems
			or not (coins:IsA("IntValue") or coins:IsA("NumberValue"))
			or not (gems:IsA("IntValue") or gems:IsA("NumberValue"))
		then
			return { Ok = false, Error = "Your currency is unavailable. Please rejoin." }
		end
		if
			not validAmount(coins.Value + 1000, 9000000000000)
			or not validAmount(gems.Value + 500, 9000000000000)
			or not validAmount(state.Progress.TraitTokens + 5, 9000000000000)
			or coins.Value < 0
			or gems.Value < 0
			or state.Progress.TraitTokens < 0
		then
			return { Ok = false, Error = "The reward would exceed your balance limit." }
		end
		coins.Value += 1000
		gems.Value += 500
		state.Progress.TraitTokens += 5
		updatePlayerProgress(player, state)
		if state.Profile then
			state.Profile:Save()
		end
		return { Ok = true, Rewards = { Coins = 1000, Gems = 500, TraitTokens = 5 } }
	end

	if action == "Get" then
		return { Ok = true, Data = snapshot(state), Banner = bannerSnapshot() }
	end

	if action == "RerollTrait" or action == "ResolveTrait" then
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
			local entry = testUnit(summonRarity(staged))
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
		local state = stateFor(player)
		local coins = stats:FindFirstChild("Coins")
		if not coins then
			coins = Instance.new("IntValue")
			coins.Name = "Coins"
			coins.Parent = stats
		end
		local gems = stats:FindFirstChild("Gems")
		state.Ready = (gems:IsA("IntValue") or gems:IsA("NumberValue"))
			and (coins:IsA("IntValue") or coins:IsA("NumberValue"))
		updatePlayerProgress(player, state)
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
