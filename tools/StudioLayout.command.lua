--// Island Whale Mini Boss Installer \\--

local RunService = game:GetService("RunService")
assert(not RunService:IsRunning(), "Stop Play before installing Island Whale.")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

--// Validation \\--

local function optional(parent, name, class)
	local found
	for _, child in ipairs(parent:GetChildren()) do
		if child.Name == name then
			assert(not found, "Duplicate " .. name .. "; no changes made.")
			found = child
		end
	end
	assert(not found or found:IsA(class), "Unexpected " .. name .. "; no changes made.")
	return found
end
local function one(parent, name, class)
	local object = optional(parent, name, class)
	assert(object, "Missing " .. name .. "; no changes made.")
	return object
end
local assets = one(ReplicatedStorage, "Assets", "Folder")
local models = one(assets, "Models", "Folder")
local enemies = one(models, "Enemies", "Folder")
local whale = one(enemies, "Island Whale", "Model")
one(whale, "HumanoidRootPart", "BasePart")
assert(whale:FindFirstChildOfClass("Humanoid"), "Island Whale needs a Humanoid; no changes made.")
local animations = one(assets, "Animations", "Folder")
local enemyAnimations = one(animations, "Enemies", "Folder")
local miniBosses = optional(enemyAnimations, "Mini Bosses", "Folder")
local whaleAnimation = miniBosses and optional(miniBosses, "Island Whale", "Animation")
assert(not whaleAnimation or whaleAnimation.AnimationId == "rbxassetid://82395487200370",
	"Island Whale animation already has another ID; no changes made.")
local utils = one(ReplicatedStorage, "Utils", "Folder")
local cmdr = one(utils, "Cmdr", "ModuleScript")
local builtins = one(cmdr, "BuiltInCommands", "Folder")
local admin = one(builtins, "Admin", "Folder")
local playerScripts = one(StarterPlayer, "StarterPlayerScripts", "StarterPlayerScripts")
local scripts = {
	spawner = one(ServerScriptService, "EnemySpawner", "Script"),
	movement = one(playerScripts, "EnemyMovement", "LocalScript"),
	command = one(admin, "gameSpawnEnemy", "ModuleScript"),
}

--// Source Patches \\--

local edits = {
	{ target = "spawner", before = [==[	return "Spawned " .. amount .. " " .. variant.Name .. "."
end)

local function spawnWave(wave, round)
	local count = math.ceil((24 + (wave - 1) * 8) * difficulty.Count)
	local index = 1
	while index <= count and state == "Playing" and round == roundSerial do
		spawnOne(wave, index, 1)
]==], after = [==[	return "Spawned " .. amount .. " " .. variant.Name .. "."
end)

local function spawnWave(wave, round)
	if wave == MINI_BOSS_WAVE and state == "Playing" and round == roundSerial then
		local health = scaledHealth(MINI_BOSS.Health, wave, difficulty.Health)
		track(spawnSwarmEnemy(1, 0, 0, MINI_BOSS, health))
	end
	local count = math.ceil((24 + (wave - 1) * 8) * difficulty.Count)
	local index = 1
	while index <= count and state == "Playing" and round == roundSerial do
		spawnOne(wave, index, 1)
]==] },
	{ target = "spawner", before = [==[		end
		track(spawnBoss(scaledHealth(2000, wave, difficulty.Health)))
		return "Spawned Queen Ghoul."
	end
	local variant
	for _, candidate in ipairs(VARIANTS) do
		if string.lower(candidate.Name) == lower then variant = candidate break end
	end
	if not variant then
		return "Choose Grunt, Runner, Brute, or Queen Ghoul."
	end
	for _ = 1, amount do
		local lateral = rng:NextNumber(-SWARM_WIDTH / 2, SWARM_WIDTH / 2)
		local offset = rng:NextNumber(0, DISTANCE_VARIATION)
]==], after = [==[		end
		track(spawnBoss(scaledHealth(2000, wave, difficulty.Health)))
		return "Spawned Queen Ghoul."
	end
	local variant = lower == "island whale" and MINI_BOSS or nil
	for _, candidate in ipairs(VARIANTS) do
		if string.lower(candidate.Name) == lower then variant = candidate break end
	end
	if not variant then
		return "Choose Grunt, Runner, Brute, Angel Fly, Island Whale, or Queen Ghoul."
	end
	for _ = 1, amount do
		local lateral = rng:NextNumber(-SWARM_WIDTH / 2, SWARM_WIDTH / 2)
		local offset = rng:NextNumber(0, DISTANCE_VARIATION)
]==] },
	{ target = "spawner", before = [==[	Hard = { Health = 1.5, Count = 1.25 },
	Extreme = { Health = 2, Count = 1.5 },
}
local difficulty = DIFFICULTIES.Normal
local VARIANTS = {
	{ Name = "Grunt", Speed = 4, Health = 100 },
	{ Name = "Runner", Speed = 5.5, Health = 60 },
	{ Name = "Brute", Speed = 3, Health = 400 },
]==], after = [==[	Hard = { Health = 1.5, Count = 1.25 },
	Extreme = { Health = 2, Count = 1.5 },
}
local difficulty = DIFFICULTIES.Normal
local MINI_BOSS_WAVE = 8
local MINI_BOSS = { Name = "Island Whale", Speed = 3, Health = 1200, IsAir = true, AnimationGroup = "Mini Bosses" }
local VARIANTS = {
	{ Name = "Grunt", Speed = 4, Health = 100 },
	{ Name = "Runner", Speed = 5.5, Health = 60 },
	{ Name = "Brute", Speed = 3, Health = 400 },
]==] },
	{ target = "spawner", before = [==[	model:SetAttribute("Speed", variant.Speed)
	model:SetAttribute("RootHeight", rootHeight)
	model:SetAttribute("WalkAnimation", SWARM.WalkAnimation)
	model:SetAttribute("EnemyType", variant.IsAir and "Air" or "Ground")
	model:SetAttribute("EnemyAnimationGroup", variant.IsAir and "Air" or "Normal")
	model:SetAttribute("Path", pathIndex)
	model:SetAttribute("LateralOffset", lateral)
	model:SetAttribute("DistanceOffset", distanceOffset)
	model:SetAttribute("StartTime", MatchClock.Now())
]==], after = [==[	model:SetAttribute("Speed", variant.Speed)
	model:SetAttribute("RootHeight", rootHeight)
	model:SetAttribute("WalkAnimation", SWARM.WalkAnimation)
	model:SetAttribute("EnemyType", variant.IsAir and "Air" or "Ground")
	model:SetAttribute("EnemyAnimationGroup", variant.AnimationGroup or (variant.IsAir and "Air" or "Normal"))
	model:SetAttribute("Path", pathIndex)
	model:SetAttribute("LateralOffset", lateral)
	model:SetAttribute("DistanceOffset", distanceOffset)
	model:SetAttribute("StartTime", MatchClock.Now())
]==] },
	{ target = "spawner", before = [==[--// Swarm Spawning \\--

local swarmTemplate = enemies:WaitForChild(SWARM.Name)
local angelTemplate = enemies:WaitForChild("Angel Fly")
local AIR_HEIGHT = 4

local function spawnSwarmEnemy(pathIndex, lateral, distanceOffset, variant, health)
	local pathRoute = routes[pathIndex]
	local model = (variant.IsAir and angelTemplate or swarmTemplate):Clone()
	local root = model:WaitForChild("HumanoidRootPart")
	local rootHeight = getRootHeight(model, root) + (variant.IsAir and AIR_HEIGHT or 0)

	prepareEnemy(model)
]==], after = [==[--// Swarm Spawning \\--

local swarmTemplate = enemies:WaitForChild(SWARM.Name)
local angelTemplate = enemies:WaitForChild("Angel Fly")
local whaleTemplate = enemies:WaitForChild("Island Whale")
local AIR_HEIGHT = 4

local function spawnSwarmEnemy(pathIndex, lateral, distanceOffset, variant, health)
	local pathRoute = routes[pathIndex]
	local template = variant.Name == "Island Whale" and whaleTemplate or (variant.IsAir and angelTemplate or swarmTemplate)
	local model = template:Clone()
	local root = model:WaitForChild("HumanoidRootPart")
	local rootHeight = getRootHeight(model, root) + (variant.IsAir and AIR_HEIGHT or 0)

	prepareEnemy(model)
]==] },
	{ target = "movement", before = [==[				end
			end
		end)
	end
	for _, name in ipairs({ "Air", "Normal", "Boss" }) do
		task.spawn(function()
			local group = enemies:WaitForChild(name, 15)
			if not group then
				return
]==], after = [==[				end
			end
		end)
	end
	for _, name in ipairs({ "Air", "Normal", "Boss", "Mini Bosses" }) do
		task.spawn(function()
			local group = enemies:WaitForChild(name, 15)
			if not group then
				return
]==] },
	{ target = "command", before = [==[
return {
	Name = "spawnEnemy",
	Aliases = { "sE" },
	Description = "Spawn Grunt, Runner, Brute, or Queen Ghoul during a match.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "string", Name = "Enemy", Description = "Grunt, Runner, Brute, or Queen Ghoul." },
		{ Type = "integer", Name = "Amount", Description = "How many to spawn, from 1 to 25.", Optional = true },
	},
}
]==], after = [==[
return {
	Name = "spawnEnemy",
	Aliases = { "sE" },
	Description = "Spawn Grunt, Runner, Brute, Angel Fly, Island Whale, or Queen Ghoul during a match.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "string", Name = "Enemy", Description = "Grunt, Runner, Brute, Angel Fly, Island Whale, or Queen Ghoul." },
		{ Type = "integer", Name = "Amount", Description = "How many to spawn, from 1 to 25.", Optional = true },
	},
}
]==] },
}
local changes = {}
for _, edit in ipairs(edits) do
	local object = scripts[edit.target]
	local source = changes[object] or object.Source
	local applied = string.find(source, edit.after, 1, true)
	local original = string.find(source, edit.before, 1, true)
	assert(not (applied and original), "Conflicting " .. edit.target .. " source; no changes made.")
	if applied then
		assert(not string.find(source, edit.after, applied + 1, true), "Ambiguous " .. edit.target .. " source; no changes made.")
	else
		assert(original and not string.find(source, edit.before, original + 1, true), "Unexpected " .. edit.target .. " source; no changes made.")
		source = string.sub(source, 1, original - 1) .. edit.after .. string.sub(source, original + #edit.before)
	end
	changes[object] = source
end

--// Apply \\--

if not miniBosses then
	miniBosses = Instance.new("Folder")
	miniBosses.Name = "Mini Bosses"
	miniBosses.Parent = enemyAnimations
end
if not whaleAnimation then
	whaleAnimation = Instance.new("Animation")
	whaleAnimation.Name = "Island Whale"
	whaleAnimation.AnimationId = "rbxassetid://82395487200370"
	whaleAnimation.Parent = miniBosses
end
for object, source in pairs(changes) do
	object.Source = source
end
print("Island Whale mini boss installed.")
