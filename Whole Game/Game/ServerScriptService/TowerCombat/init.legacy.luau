--// Services \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local EnemyRoute = require(ReplicatedStorage:WaitForChild("EnemyRoute"))
local MatchClock = require(ReplicatedStorage:WaitForChild("GameTowers"):WaitForChild("MatchClock"))
local CombatMath = require(script:WaitForChild("CombatMath"))
local definitions = require(ServerScriptService:WaitForChild("GameTowers"):WaitForChild("UnitDefinitions"))
local towerFolder = Workspace:WaitForChild("PlacedTowers")
local enemyFolder = Workspace:WaitForChild("ActiveEnemies")
local animations = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Animations"):WaitForChild("Sukuna's Anims")
local effectsEvent = ReplicatedStorage:FindFirstChild("TowerAttackEffects")
if not effectsEvent then
	effectsEvent = Instance.new("RemoteEvent")
	effectsEvent.Name = "TowerAttackEffects"
	effectsEvent:SetAttribute("GameTowersOwned", true)
	effectsEvent.Parent = ReplicatedStorage
end
assert(effectsEvent:IsA("RemoteEvent") and effectsEvent:GetAttribute("GameTowersOwned") == true, "Unexpected TowerAttackEffects")

--// Configuration \\--

local UPDATE_INTERVAL = 0.15
local CLEAVE_LAUNCH_DELAY = 0.6
local CLEAVE_TRAVEL_TIME = 0.8
local CLEAVE_EXPLOSION_DELAY = 0.1
local CLEAVE_STEP = 0.05
local CLEAVE_EXPLOSION_RADIUS = 5
local ENEMY_HEALTH = { Enemie = 200, ["Queen Ghoul"] = 2000 }
local ATTACKS = {
	{ Width = 0, Radius = 5, Windup = 1.5, Hits = 1 },
	{ Width = 5, Radius = 0, Windup = 1.5, Hits = 1 },
	{ Width = 0, Radius = 9, Windup = 1.93, Hits = 1 },
	{ Width = 0, Radius = 0, Windup = 1, Hits = 7 },
}
local routes = {}
local cooldowns = {}
local tracked = {}
local tracks = {}
local castLocks = {}
local invalidAimTargets = {}
local castSerial = 0

--// Routes \\--

local function buildRoute(index)
	local name = index == 1 and "EnemyCorners" or "EnemyCorners" .. index
	local folder = ReplicatedStorage:WaitForChild(name)
	local points = {}
	for pointIndex = 1, #folder:GetChildren() do
		points[pointIndex] = folder:WaitForChild(tostring(pointIndex)).Value
	end
	return EnemyRoute.Build(points)
end

for index = 1, 3 do
	routes[index] = buildRoute(index)
end

--// Match Statistics \\--

local function applyDamage(model, humanoid, amount)
	local before = humanoid.Health
	humanoid:TakeDamage(amount)
	local dealt = math.clamp(before - humanoid.Health, 0, math.max(0, before))
	local userId = model:GetAttribute("OwnerUserId")
	local player = type(userId) == "number" and Players:GetPlayerByUserId(userId)
	if not player or dealt <= 0 or ReplicatedStorage:GetAttribute("MatchState") ~= "Playing" then
		return
	end
	player:SetAttribute("MatchDamageDealt", (player:GetAttribute("MatchDamageDealt") or 0) + dealt)
	if before > 0 and humanoid.Health <= 0 then
		player:SetAttribute("MatchEnemiesKilled", (player:GetAttribute("MatchEnemiesKilled") or 0) + 1)
	end
end

--// Enemy Health \\--

local function watchEnemy(model)
	if tracked[model] or not model:IsA("Model") then
		return
	end
	local health = model:GetAttribute("MatchEnemyHealth")
	local configured = type(health) == "number" and health == health and health > 0 and health <= 10000000
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not configured then
		health = ENEMY_HEALTH[model.Name]
	end
	if not health or not humanoid then
		return
	end
	tracked[model] = humanoid
	if not configured then
		humanoid.MaxHealth = health
		humanoid.Health = health
	end
	humanoid.Died:Connect(function()
		if model.Parent == enemyFolder then
			model:Destroy()
		end
	end)
end

enemyFolder.ChildAdded:Connect(watchEnemy)
enemyFolder.ChildRemoved:Connect(function(model)
	tracked[model] = nil
end)
for _, model in ipairs(enemyFolder:GetChildren()) do
	watchEnemy(model)
end

--// Enemy Positions \\--

local function currentEnemies(now)
	local result = {}
	for model, humanoid in pairs(tracked) do
		local speed = model:GetAttribute("Speed")
		local start = model:GetAttribute("StartTime")
		local height = model:GetAttribute("RootHeight")
		local path = routes[model:GetAttribute("Path") or 1]
		if model.Parent ~= enemyFolder or humanoid.Health <= 0 or not path
			or type(speed) ~= "number" or type(start) ~= "number" or type(height) ~= "number"
		then
			continue
		end
		local distance = (now - start) * speed + (model:GetAttribute("DistanceOffset") or 0)
		if distance < 0 or distance >= path.Length then
			continue
		end
		local offset = model:GetAttribute("LateralOffset") or 0
		local position = EnemyRoute.GetOffsetCFrame(path, distance, height, offset).Position
		table.insert(result, { Model = model, Humanoid = humanoid, Position = position, Remaining = path.Length - distance })
	end
	return result
end

local function betterTarget(candidate, current, mode)
	if not current then
		return true
	end
	if mode == "Last" then
		return candidate.Remaining > current.Remaining
	end
	if mode == "Weakest" then
		if candidate.Humanoid.Health ~= current.Humanoid.Health then
			return candidate.Humanoid.Health < current.Humanoid.Health
		end
	elseif mode == "Strongest" then
		if candidate.Humanoid.Health ~= current.Humanoid.Health then
			return candidate.Humanoid.Health > current.Humanoid.Health
		end
	end
	return candidate.Remaining < current.Remaining
end

local function canTargetAir(model, definition, index)
	local metadata = definition and definition.Attacks[index]
	local level = model:GetAttribute("UpgradeLevel")
	local maximum = model:GetAttribute("MaxUpgradeLevel")
	return metadata ~= nil and metadata.CanTargetAir == true
		and type(level) == "number" and type(maximum) == "number" and maximum > 0 and level >= maximum
end

local function canHitEnemy(enemy, hitAir)
	return enemy.Model:GetAttribute("EnemyType") ~= "Air" or hitAir == true
end

local function selectTarget(origin, range, enemies, mode, hitAir)
	local target
	for _, enemy in ipairs(enemies) do
		if enemy.Model.Parent == enemyFolder and enemy.Humanoid.Health > 0
			and canHitEnemy(enemy, hitAir)
			and CombatMath.InRange(origin, enemy.Position, range)
			and betterTarget(enemy, target, mode)
		then
			target = enemy
		end
	end
	return target
end

--// Animation \\--

local function animate(model, name)
	local humanoid = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildOfClass("AnimationController")
	local animation = animations:FindFirstChild(name)
	if not humanoid or not animation or not animation:IsA("Animation") then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local cached = tracks[model]
	if not cached then
		cached = {}
		tracks[model] = cached
	end
	local track = cached[name]
	if not track then
		local ok, result = pcall(animator.LoadAnimation, animator, animation)
		if not ok then
			warn("Tower attack animation failed: " .. tostring(result))
			return
		end
		track = result
		track.Priority = Enum.AnimationPriority.Action
		cached[name] = track
	end
	for _, previous in pairs(cached) do
		if previous.IsPlaying then
			previous:Stop(0.1)
		end
	end
	track:Play(0.1)
	track:AdjustSpeed(math.clamp(MatchClock.Rate(), 0, 1000))
end

--// Attacks \\--

local function cleaveEndpoint(origin, position, range)
	local x = position.X - origin.X
	local z = position.Z - origin.Z
	local distance = math.sqrt(x * x + z * z)
	if distance > range then
		local factor = range / distance
		return Vector3.new(origin.X + x * factor, position.Y, origin.Z + z * factor)
	end
	return position
end

local function castCleave(model, origin, target, range, damage, config, castId)
	MatchClock.Delay(CLEAVE_LAUNCH_DELAY, function()
		if model.Parent ~= towerFolder then
			return
		end
		local now = MatchClock.Now()
		local aim = target.Position
		for _, enemy in ipairs(currentEnemies(now)) do
			if enemy.Model == target.Model then
				aim = enemy.Position
				break
			end
		end
		local endpoint = cleaveEndpoint(origin, aim, range)
		local torso = model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
			or model:FindFirstChild("HumanoidRootPart")
		local start = torso and torso:IsA("BasePart") and torso.Position or origin
		local launchOrigin = Vector3.new(start.X, origin.Y, start.Z)
		local dx, dz = endpoint.X - launchOrigin.X, endpoint.Z - launchOrigin.Z
		local length = math.sqrt(dx * dx + dz * dz)
		local initial = length > 0 and math.min(3 / length, 1) or 0
		local projectileStart = Vector3.new(launchOrigin.X + dx * initial, origin.Y, launchOrigin.Z + dz * initial)
		local lastPoint = launchOrigin
		local positions = {}
		local hit = {}
		local finished = false
		local launchTime = now
		effectsEvent:FireAllClients("Launch", 2, model, launchOrigin, endpoint, target.Model,
			config.Windup, range, CLEAVE_EXPLOSION_RADIUS, 0, castId)

		local function step()
			if finished or model.Parent ~= towerFolder then
				return
			end
			local progress = math.clamp((MatchClock.Now() - launchTime) / CLEAVE_TRAVEL_TIME, 0, 1)
			local eased = (1 - math.cos(math.pi * progress)) / 2
			local point = Vector3.new(
				projectileStart.X + (endpoint.X - projectileStart.X) * eased,
				origin.Y,
				projectileStart.Z + (endpoint.Z - projectileStart.Z) * eased
			)
			for _, enemy in ipairs(currentEnemies(MatchClock.Now())) do
				local previous = positions[enemy.Model] or enemy.Position
				if not hit[enemy.Model] and enemy.Model.Parent == enemyFolder and enemy.Humanoid.Health > 0
					and canHitEnemy(enemy, false)
					and CombatMath.SweptHit(lastPoint, point, previous, enemy.Position, config.Width / 2)
				then
					hit[enemy.Model] = true
					applyDamage(model, enemy.Humanoid, damage)
				end
				positions[enemy.Model] = enemy.Position
			end
			lastPoint = point
			if progress >= 1 then
				finished = true
			else
				MatchClock.Delay(CLEAVE_STEP, step)
			end
		end
		step()
		MatchClock.Delay(CLEAVE_TRAVEL_TIME + CLEAVE_EXPLOSION_DELAY, function()
			if model.Parent ~= towerFolder then
				return
			end
			if not finished then
				step()
			end
			effectsEvent:FireAllClients("Impact", 2, model, launchOrigin, endpoint, target.Model,
				config.Windup, range, CLEAVE_EXPLOSION_RADIUS, 0, castId)
			for _, enemy in ipairs(currentEnemies(MatchClock.Now())) do
				if enemy.Model.Parent == enemyFolder and enemy.Humanoid.Health > 0
					and canHitEnemy(enemy, false)
					and CombatMath.Contains("Circle", origin, endpoint, enemy.Position, range, 0, CLEAVE_EXPLOSION_RADIUS)
				then
					applyDamage(model, enemy.Humanoid, damage)
				end
			end
		end)
	end)
end

local function attack(model, origin, target, range, damage, spa)
	local definition = definitions.Get(model:GetAttribute("UnitId"))
	local index = model:GetAttribute("AttackIndex")
	if not definition or type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #ATTACKS then
		return
	end
	local config = ATTACKS[index]
	local metadata = definition.Attacks[index]
	if not metadata then
		return
	end
	local hitAir = canTargetAir(model, definition, index)
	local pivot = model:GetPivot()
	local aim = Vector3.new(target.Position.X, pivot.Position.Y, target.Position.Z)
	if (aim - pivot.Position).Magnitude > 0.001 then
		model:PivotTo(CFrame.lookAt(pivot.Position, aim))
	end
	animate(model, metadata.Animation)
	castSerial += 1
	local castId = castSerial
	local interval = 0
	if config.Hits > 1 then
		interval = math.min(0.5, math.max(0.05, (spa - config.Windup - 0.05) / (config.Hits - 1)))
	end
	local duration = config.Hits > 1 and (config.Hits - 1) * interval or 0
	model:SetAttribute("GameTowerCastShape", metadata.Shape)
	model:SetAttribute("GameTowerCastRadius", config.Radius)
	model:SetAttribute("GameTowerCastWidth", config.Width)
	model:SetAttribute("GameTowerCastRange", range)
	model:SetAttribute("GameTowerCastUntil", MatchClock.Now() + config.Windup + duration)
	effectsEvent:FireAllClients("Cast", index, model, origin, target.Position, target.Model,
		config.Windup, range, config.Radius, duration, castId)
	if index == 2 then
		castCleave(model, origin, target, range, damage, config, castId)
		return config.Windup + 0.05, config.Windup
	end
	local targetPosition = target.Position
	for hit = 1, config.Hits do
		MatchClock.Delay(config.Windup + (hit - 1) * interval, function()
			if model.Parent ~= towerFolder then
				return
			end
			local enemies = currentEnemies(MatchClock.Now())
			for _, enemy in ipairs(enemies) do
				if enemy.Model == target.Model then
					targetPosition = enemy.Position
					break
				end
			end
			if hit == 1 then
				effectsEvent:FireAllClients("Impact", index, model, origin, targetPosition, target.Model,
					config.Windup, range, config.Radius, duration, castId)
			end
			for _, enemy in ipairs(enemies) do
				if enemy.Model.Parent == enemyFolder and enemy.Humanoid.Health > 0
					and canHitEnemy(enemy, hitAir)
					and CombatMath.Contains(metadata.Shape, origin, targetPosition, enemy.Position, range, config.Width, config.Radius)
				then
					applyDamage(model, enemy.Humanoid, damage / config.Hits)
				end
			end
		end)
	end
	return config.Windup + (config.Hits - 1) * interval + 0.05, config.Windup
end

local function updateVisualData(model)
	local index = model:GetAttribute("AttackIndex")
	local definition = definitions.Get(model:GetAttribute("UnitId"))
	local config = type(index) == "number" and ATTACKS[index]
	local metadata = definition and definition.Attacks[index]
	if not config or not metadata then
		return
	end
	local values = { AttackShape = metadata.Shape, AttackRadius = config.Radius, AttackWidth = config.Width }
	for name, value in pairs(values) do
		if model:GetAttribute(name) ~= value then
			model:SetAttribute(name, value)
		end
	end
end

local function updateAim(model, target)
	if invalidAimTargets[model] then
		return
	end
	local aim = model:FindFirstChild("GameTowerAimTarget")
	if not aim then
		aim = Instance.new("ObjectValue")
		aim.Name = "GameTowerAimTarget"
		aim:SetAttribute("GameTowersOwned", true)
		aim.Parent = model
	elseif not aim:IsA("ObjectValue") or aim:GetAttribute("GameTowersOwned") ~= true then
		invalidAimTargets[model] = true
		warn("Cannot update tower aim: unexpected GameTowerAimTarget")
		return
	end
	if aim.Value ~= target then
		aim.Value = target
	end
end

local function step()
	local now = MatchClock.Now()
	local enemies = currentEnemies(now)
	for _, model in ipairs(towerFolder:GetChildren()) do
		local range = model:GetAttribute("Range")
		local damage = model:GetAttribute("Damage")
		local spa = model:GetAttribute("SPA")
		local origin = model:GetAttribute("PlacementPosition")
		if not model:IsA("Model") or type(range) ~= "number" or type(damage) ~= "number"
			or type(spa) ~= "number" or spa <= 0 or typeof(origin) ~= "Vector3"
		then
			continue
		end
		updateVisualData(model)
		local attackIndex = model:GetAttribute("AttackIndex")
		local definition = definitions.Get(model:GetAttribute("UnitId"))
		local hitAir = type(attackIndex) == "number" and canTargetAir(model, definition, attackIndex) or false
		local target = selectTarget(origin, range, enemies, model:GetAttribute("TargetMode"), hitAir)
		local lock = castLocks[model]
		local aimTarget = target and target.Model
		if lock and now < lock.Until and lock.Target.Parent == enemyFolder then
			aimTarget = lock.Target
		end
		updateAim(model, aimTarget)
		if target and now >= (cooldowns[model] or 0) then
			local castDuration, windup = attack(model, origin, target, range, damage, spa)
			if castDuration then
				castLocks[model] = { Target = target.Model, Until = now + windup }
				updateAim(model, target.Model)
				cooldowns[model] = now + math.max(spa, castDuration)
			end
		end
	end
end

ReplicatedStorage:GetAttributeChangedSignal("MatchClock"):Connect(function()
	local speed = MatchClock.Rate()
	for _, model in ipairs(towerFolder:GetChildren()) do
		local controller = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildOfClass("AnimationController")
		local animator = controller and controller:FindFirstChildOfClass("Animator")
		if animator then
			for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
				track:AdjustSpeed(math.clamp(speed, 0, 1000))
			end
		end
	end
end)

towerFolder.ChildRemoved:Connect(function(model)
	cooldowns[model] = nil
	tracks[model] = nil
	castLocks[model] = nil
	invalidAimTargets[model] = nil
end)

local elapsed = 0
RunService.Heartbeat:Connect(function(delta)
	elapsed += delta * MatchClock.Rate()
	if elapsed >= UPDATE_INTERVAL then
		elapsed %= UPDATE_INTERVAL
		step()
	end
end)
