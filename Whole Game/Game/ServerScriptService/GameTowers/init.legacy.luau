--// Services \\--

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local MatchLoadouts = require(ServerScriptService:WaitForChild("MatchHandoff"):WaitForChild("MatchLoadouts"))
local definitions = require(script:WaitForChild("UnitDefinitions"))
local geometry = require(ReplicatedStorage:WaitForChild("GameTowers"):WaitForChild("PlacementGeometry"))
local MatchClock = require(ReplicatedStorage:WaitForChild("GameTowers"):WaitForChild("MatchClock"))
local MatchAdmin = require(ServerScriptService:WaitForChild("Cmdr"):WaitForChild("MatchAdmin"))
local models = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("Units")
local path = Workspace:WaitForChild("Map"):WaitForChild("Path")
local highlightTemplate = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("VFX"):WaitForChild("AoeAssets"):WaitForChild("HighLight")

--// Configuration \\--

local TOWER_COLLISION_GROUP = "TD_UnitNonColliding"
local SELECTION_COLLISION_GROUP = "TD_UnitSelectRay"
for _, name in ipairs({ TOWER_COLLISION_GROUP, SELECTION_COLLISION_GROUP }) do
	if not PhysicsService:IsCollisionGroupRegistered(name) then
		PhysicsService:RegisterCollisionGroup(name)
	end
end
for _, group in ipairs(PhysicsService:GetRegisteredCollisionGroups()) do
	PhysicsService:CollisionGroupSetCollidable(TOWER_COLLISION_GROUP, group.name, group.name == SELECTION_COLLISION_GROUP)
	PhysicsService:CollisionGroupSetCollidable(SELECTION_COLLISION_GROUP, group.name, true)
end

local STARTING_CASH = 9999999
local MAX_TOWERS = 50
local MAX_REQUESTS_PER_SECOND = 4
local SELL_FRACTION = 0.5
local TARGET_MODES = { "First", "Last", "Weakest", "Strongest" }
local cash, placed, lastRequest, lastGet, busy, unlimited = {}, {}, {}, {}, {}, {}

local remote = ReplicatedStorage:FindFirstChild("GameTowersRequest")
if not remote then
	remote = Instance.new("RemoteFunction")
	remote.Name = "GameTowersRequest"
	remote:SetAttribute("GameTowersOwned", true)
	remote.Parent = ReplicatedStorage
end
assert(remote:IsA("RemoteFunction") and remote:GetAttribute("GameTowersOwned") == true, "Unexpected GameTowersRequest")

local towerFolder = Workspace:FindFirstChild("PlacedTowers")
if not towerFolder then
	towerFolder = Instance.new("Folder")
	towerFolder.Name = "PlacedTowers"
	towerFolder:SetAttribute("GameTowersOwned", true)
	towerFolder.Parent = Workspace
end
assert(towerFolder:IsA("Folder") and towerFolder:GetAttribute("GameTowersOwned") == true, "Unexpected PlacedTowers")

--// Studio Test Loadout \\--

local function loadoutFor(player)
	if RunService:IsStudio() then
		return {
			{
				Id = "StudioTestSukuna",
				UnitId = "Sukuna",
				Name = "Sukuna",
				Rarity = "Mythic",
				Level = 1,
				StatTiers = { Damage = "F", Range = "F", SPA = "F" },
				Stats = { Damage = 50, Range = 18, SPA = 6 },
			},
		}
	end
	return MatchLoadouts.Get(player)
end

--// Helpers \\--

local function finite(value)
	return type(value) == "number" and value == value and math.abs(value) < 1000000
end

local function statsValid(stats)
	return type(stats) == "table" and finite(stats.Damage) and stats.Damage >= 0
		and finite(stats.Range) and stats.Range > 0 and finite(stats.SPA) and stats.SPA > 0
end

local function finalRange(unit, definition)
	if not definition or not definition.FinalBaseRange or not statsValid(unit.Stats) then
		return nil
	end
	local initialRange = definition.BaseStats.Range
	return math.floor(definition.FinalBaseRange * unit.Stats.Range / initialRange * 100 + 0.5) / 100
end

local function upgradeMoveMask(definition)
	local mask = 0
	local previous = definition.StartingAttack
	for index, stage in ipairs(definition.Upgrades) do
		if stage.AttackIndex ~= previous then
			mask = bit32.bor(mask, bit32.lshift(1, index - 1))
		end
		previous = stage.AttackIndex
	end
	return mask
end

local function describeLoadout(player)
	local loadout = loadoutFor(player)
	if not loadout then
		return nil
	end
	for _, unit in ipairs(loadout) do
		unit.MaxRange = finalRange(unit, definitions.Get(unit.UnitId))
	end
	return loadout
end

local function groundedPosition(point, radius)
	local ground = geometry.FindBaseplate(Workspace)
	if not ground or not ground.CanQuery or not geometry.InsideGround(ground, point, radius) then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { ground }
	local hit = Workspace:Raycast(point + Vector3.yAxis * 100, Vector3.yAxis * -200, params)
	if not hit or hit.Normal.Y < 0.98 or math.abs(hit.Position.Y - point.Y) > 5 then
		return nil
	end
	if geometry.PathBlocked(path, hit.Position, radius) then
		return nil
	end
	return hit.Position
end

local function spaceAvailable(point, radius)
	for _, towers in pairs(placed) do
		for _, tower in ipairs(towers) do
			if tower.Model.Parent then
				local delta = tower.Position - point
				if Vector2.new(delta.X, delta.Z).Magnitude < radius + tower.Radius then
					return false
				end
			end
		end
	end
	return true
end

local function prepareTowerPart(item)
	item.CollisionGroup = TOWER_COLLISION_GROUP
	item.CanCollide = false
	item.CanTouch = false
end

local function prepareModel(model)
	local root = model:FindFirstChild("HumanoidRootPart", true) or model.PrimaryPart
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BaseScript") or item:IsA("ModuleScript") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = root == nil or item == root
			prepareTowerPart(item)
			item.CanQuery = true
		end
	end
	model.DescendantAdded:Connect(function(item)
		if item:IsA("BasePart") then
			prepareTowerPart(item)
		end
	end)
end

local function addHighlight(model, point)
	local highlight = highlightTemplate:Clone()
	assert(highlight and highlight:IsA("BasePart"), "Invalid HighLight asset")
	highlight.Anchored = true
	highlight.CanCollide = false
	highlight.CanTouch = false
	highlight.CanQuery = false
	for _, item in ipairs(highlight:GetDescendants()) do
		if item:IsA("BaseScript") or item:IsA("ModuleScript") then
			item:Destroy()
		end
	end
	highlight.CFrame = CFrame.new(point + Vector3.yAxis * (highlight.Size.Y / 2)) * highlight.CFrame.Rotation
	highlight.Parent = model
end

--// Animation \\--

local function playIdle(model)
	local animations = ReplicatedStorage.Assets:FindFirstChild("Animations")
	local sukuna = animations and animations:FindFirstChild("Sukuna's Anims")
	local idle = sukuna and sukuna:FindFirstChild("Idle")
	local controller = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildOfClass("AnimationController")
	if not idle or not idle:IsA("Animation") or not controller or not model.Parent then
		return
	end
	local animator = controller:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = controller
	end
	local ok, track = pcall(animator.LoadAnimation, animator, idle)
	if ok then
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Idle
		track:Play(0.2)
		track:AdjustSpeed(math.clamp(MatchClock.Rate(), 0, 1000))
	end
end

--// Placement \\--

local function place(player, slot, point, rotation)
	if rotation == nil then
		rotation = 0
	end
	if type(rotation) ~= "number" or rotation ~= rotation or rotation % 1 ~= 0 or rotation < 0 or rotation > 3 then
		return { Ok = false, Error = "Invalid placement rotation." }
	end
	if type(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > 6 or typeof(point) ~= "Vector3"
		or not finite(point.X) or not finite(point.Y) or not finite(point.Z)
	then
		return { Ok = false, Error = "Invalid placement." }
	end
	local loadout = loadoutFor(player)
	local unit = loadout and loadout[slot]
	local definition = unit and definitions.Get(unit.UnitId)
	if not definition or not statsValid(unit.Stats) then
		return { Ok = false, Error = "This unit cannot be placed yet." }
	end
	if not cash[player] or cash[player] < definition.PlacementCost then
		return { Ok = false, Error = "Not enough match cash." }
	end
	local towers = placed[player] or {}
	local towerLimit = unlimited[player] and 500 or MAX_TOWERS
	if #towers >= towerLimit then
		return { Ok = false, Error = "Tower limit reached." }
	end
	local template = models:FindFirstChild(definition.ModelName)
	if not template or not template:IsA("Model") then
		return { Ok = false, Error = "Unit model is unavailable." }
	end
	local clone = template:Clone()
	if not clone then
		return { Ok = false, Error = "Unit model could not be cloned." }
	end
	local success, result = pcall(function()
		prepareModel(clone)
		local foot, radius = geometry.ModelFootprint(clone)
		if not finite(radius) or radius <= 0 or radius > 20 then
			return { Ok = false, Error = "Unit footprint is invalid." }
		end
		local position = groundedPosition(point, radius)
		if not position or not spaceAvailable(position, radius) then
			return { Ok = false, Error = "Choose open ground away from the path and other units." }
		end
		clone:PivotTo(clone:GetPivot() + (position - foot))
		if rotation ~= 0 then
			local pivot = clone:GetPivot()
			local offset = pivot.Position - position
			clone:PivotTo(CFrame.new(position) * CFrame.Angles(0, rotation * math.pi / 2, 0)
				* CFrame.new(offset) * pivot.Rotation)
		end
		clone.Name = definition.Name
		clone:SetAttribute("PlacementPosition", position)
		clone:SetAttribute("PlacementRadius", radius)
		clone:SetAttribute("OwnerUserId", player.UserId)
		clone:SetAttribute("UnitId", unit.UnitId)
		clone:SetAttribute("Damage", unit.Stats.Damage)
		clone:SetAttribute("Range", unit.Stats.Range)
		clone:SetAttribute("MaxRange", finalRange(unit, definition))
		clone:SetAttribute("Rarity", unit.Rarity)
		clone:SetAttribute("Level", unit.Level)
		clone:SetAttribute("SPA", unit.Stats.SPA)
		clone:SetAttribute("UpgradeLevel", 0)
		clone:SetAttribute("MaxUpgradeLevel", #definition.Upgrades)
		clone:SetAttribute("UpgradeMoveMask", upgradeMoveMask(definition))
		clone:SetAttribute("AttackIndex", definition.StartingAttack)
		clone:SetAttribute("NextUpgradeCost", definition.Upgrades[1].Cost)
		clone:SetAttribute("SellValue", math.floor(definition.PlacementCost * SELL_FRACTION))
		clone:SetAttribute("TargetMode", TARGET_MODES[1])
		addHighlight(clone, position)
		clone.Parent = towerFolder
		table.insert(towers, {
			Model = clone,
			Position = position,
			Radius = radius,
			Definition = definition,
			UpgradeLevel = 0,
			Invested = definition.PlacementCost,
			TargetIndex = 1,
			InitialStats = {
				Damage = unit.Stats.Damage,
				Range = unit.Stats.Range,
				SPA = unit.Stats.SPA,
			},
		})
		placed[player] = towers
		cash[player] -= definition.PlacementCost
		player:SetAttribute("MatchCash", cash[player])
		task.spawn(playIdle, clone)
		return { Ok = true }
	end)
	if not success or not result.Ok then
		clone:Destroy()
		if not success then
			warn("Tower placement failed: " .. tostring(result))
			return { Ok = false, Error = "Placement failed." }
		end
	end
	return result
end

--// Upgrades \\--

local function rounded(value)
	return math.floor(value * 100 + 0.5) / 100
end

local function findOwnedTower(player, model)
	for index, tower in ipairs(placed[player] or {}) do
		if tower.Model == model and tower.Model.Parent == towerFolder then
			return tower, index
		end
	end
end

local function upgrade(player, model)
	local entry = findOwnedTower(player, model)
	if not entry then
		return { Ok = false, Error = "Select one of your placed units." }
	end
	local definition = entry.Definition
	local nextLevel = entry.UpgradeLevel + 1
	local stage = definition.Upgrades[nextLevel]
	if not stage then
		return { Ok = false, Error = "This unit is already fully upgraded." }
	end
	if not cash[player] or cash[player] < stage.Cost then
		return { Ok = false, Error = "Not enough match cash." }
	end
	local base = definition.BaseStats
	local stats = entry.InitialStats
	local damage = rounded(stats.Damage * stage.Damage / base.Damage)
	local range = rounded(stats.Range * stage.Range / base.Range)
	local spa = rounded(stats.SPA * stage.SPA / base.SPA)
	local nextStage = definition.Upgrades[nextLevel + 1]
	cash[player] -= stage.Cost
	entry.UpgradeLevel = nextLevel
	entry.Invested += stage.Cost
	model:SetAttribute("SellValue", math.floor(entry.Invested * SELL_FRACTION))
	model:SetAttribute("Damage", damage)
	model:SetAttribute("Range", range)
	model:SetAttribute("SPA", spa)
	model:SetAttribute("AttackIndex", stage.AttackIndex)
	model:SetAttribute("UpgradeLevel", nextLevel)
	model:SetAttribute("NextUpgradeCost", nextStage and nextStage.Cost or nil)
	player:SetAttribute("MatchCash", cash[player])
	return { Ok = true, UpgradeLevel = nextLevel }
end

--// Sell and Target \\--

local function sell(player, model)
	local entry, index = findOwnedTower(player, model)
	if not entry or cash[player] == nil then
		return { Ok = false, Error = "Select one of your placed units." }
	end
	local refund = math.floor(entry.Invested * SELL_FRACTION)
	table.remove(placed[player], index)
	cash[player] += refund
	player:SetAttribute("MatchCash", cash[player])
	model:Destroy()
	return { Ok = true, Refund = refund }
end

local function cycleTarget(player, model)
	local entry = findOwnedTower(player, model)
	if not entry then
		return { Ok = false, Error = "Select one of your placed units." }
	end
	entry.TargetIndex = entry.TargetIndex % #TARGET_MODES + 1
	local mode = TARGET_MODES[entry.TargetIndex]
	model:SetAttribute("TargetMode", mode)
	return { Ok = true, TargetMode = mode }
end

--// Match Admin \\--

local placementRequest = ReplicatedStorage:FindFirstChild("GameCmdrPlacement")
if not placementRequest then
	placementRequest = Instance.new("RemoteEvent")
	placementRequest.Name = "GameCmdrPlacement"
	placementRequest:SetAttribute("GameTowersOwned", true)
	placementRequest.Parent = ReplicatedStorage
end
assert(placementRequest:IsA("RemoteEvent") and placementRequest:GetAttribute("GameTowersOwned") == true, "Unexpected GameCmdrPlacement")

MatchAdmin.Register("ClearTowers", function()
	local removed = 0
	for player, towers in pairs(placed) do
		for _, tower in ipairs(towers) do
			if tower.Model and tower.Model.Parent == towerFolder then
				removed += 1
				tower.Model:Destroy()
			end
		end
		placed[player] = {}
	end
	return "Cleared " .. removed .. " towers without refunds."
end)

MatchAdmin.Register("TowerLimitOff", function(_, target)
	if not target or target.Parent ~= Players then
		return "Target player is not in this match."
	end
	unlimited[target] = true
	return "Tower limit raised to 500 for " .. target.Name .. " for this match."
end)

MatchAdmin.Register("SpawnUnit", function(executor, name)
	if type(name) ~= "string" then
		return "Choose a unit in your loadout."
	end
	local loadout = loadoutFor(executor)
	for index, unit in ipairs(loadout or {}) do
		if string.lower(unit.Name) == string.lower(name) or string.lower(unit.UnitId) == string.lower(name) then
			if unit.UnitId ~= "Sukuna" or not definitions.Get(unit.UnitId) then
				return unit.Name .. " cannot be placed yet."
			end
			placementRequest:FireClient(executor, index)
			return "Selected " .. unit.Name .. ". Place it normally on valid ground."
		end
	end
	return "That unit is not in your loadout."
end)

--// Match Reset \\--

local resetMatch = script:FindFirstChild("ResetMatch")
if not resetMatch then
	resetMatch = Instance.new("BindableFunction")
	resetMatch.Name = "ResetMatch"
	resetMatch:SetAttribute("GameTowersOwned", true)
	resetMatch.Parent = script
end
assert(resetMatch:IsA("BindableFunction") and resetMatch:GetAttribute("GameTowersOwned") == true, "Unexpected ResetMatch")
resetMatch.OnInvoke = function()
	for player, towers in pairs(placed) do
		for _, tower in ipairs(towers) do
			if tower.Model and tower.Model.Parent == towerFolder then
				tower.Model:Destroy()
			end
		end
		placed[player] = {}
	end
	for _, player in ipairs(Players:GetPlayers()) do
		cash[player] = STARTING_CASH
		lastRequest[player], lastGet[player], busy[player], unlimited[player] = nil, nil, nil, nil
		player:SetAttribute("MatchCash", STARTING_CASH)
	end
	return true
end

--// Requests \\--

remote.OnServerInvoke = function(player, action, slot, point, rotation)
	if action == "Get" then
		local now = os.clock()
		if lastGet[player] and now - lastGet[player] < 0.2 then
			return { Ok = false, Error = "Please wait." }
		end
		lastGet[player] = now
		local loadout = describeLoadout(player)
		return { Ok = loadout ~= nil, Units = loadout or {} }
	end
	if (action ~= "Place" and action ~= "Upgrade" and action ~= "Sell" and action ~= "Target") or busy[player] then
		return { Ok = false, Error = "Please wait." }
	end
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 1 / MAX_REQUESTS_PER_SECOND then
		return { Ok = false, Error = "Please wait." }
	end
	lastRequest[player] = now
	busy[player] = true
	local operations = { Place = place, Upgrade = upgrade, Sell = sell, Target = cycleTarget }
	local operation = operations[action]
	local ok, result = pcall(operation, player, slot, point, rotation)
	busy[player] = nil
	if not ok then
		warn("Tower request failed: " .. tostring(result))
		return { Ok = false, Error = "Tower request failed." }
	end
	return result
end

--// Players \\--

local function initialize(player)
	if cash[player] ~= nil then
		return
	end
	cash[player] = STARTING_CASH
	player:SetAttribute("MatchCash", STARTING_CASH)
	if RunService:IsStudio() then
		player:SetAttribute("StudioTowerTest", true)
	end
end

Players.PlayerAdded:Connect(initialize)
Players.PlayerRemoving:Connect(function(player)
	for _, tower in ipairs(placed[player] or {}) do
		tower.Model:Destroy()
	end
	cash[player], placed[player], lastRequest[player], lastGet[player], busy[player] = nil, nil, nil, nil, nil
	unlimited[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	initialize(player)
end
