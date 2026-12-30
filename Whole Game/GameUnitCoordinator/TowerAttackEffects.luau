--// Services \\--

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MatchClock = require(ReplicatedStorage:WaitForChild("GameTowers"):WaitForChild("MatchClock"))
local assets = ReplicatedStorage:WaitForChild("Assets")
local vfxFolder = assets:WaitForChild("VFX")
local vfx = vfxFolder:WaitForChild("Sukuna's VFX")
local sounds = assets:WaitForChild("Sounds"):WaitForChild("Sukuna's SFX")
local TowerAttackEffects = {}
local casts = {}
local started = false

--// Effect Speed \\--

local speedObjects = setmetatable({}, { __mode = "k" })
local particleFrames = 0

local function trackSpeed(root)
	local items = root:GetDescendants()
	table.insert(items, root)
	for _, item in ipairs(items) do
		if item:IsA("ParticleEmitter") then
			speedObjects[item] = { Kind = "Particle", Base = item.TimeScale }
			item.TimeScale = math.clamp(item.TimeScale * MatchClock.Rate(), 0, 1)
		elseif item:IsA("Sound") then
			speedObjects[item] = { Kind = "Sound", Base = item.PlaybackSpeed }
			item.PlaybackSpeed = math.clamp(item.PlaybackSpeed * MatchClock.Rate(), 0.01, 20)
		elseif item:IsA("Beam") then
			speedObjects[item] = { Kind = "Beam", Base = item.TextureSpeed }
			item.TextureSpeed = math.clamp(item.TextureSpeed * MatchClock.Rate(), -1000, 1000)
		end
	end
end

ReplicatedStorage:GetAttributeChangedSignal("MatchClock"):Connect(function()
	local speed = MatchClock.Rate()
	for item, data in pairs(speedObjects) do
		if not item.Parent then
			speedObjects[item] = nil
		elseif data.Kind == "Particle" then
			item.TimeScale = math.clamp(data.Base * speed, 0, 1)
		elseif data.Kind == "Sound" then
			item.PlaybackSpeed = math.clamp(data.Base * speed, 0.01, 20)
		elseif data.Kind == "Beam" then
			item.TextureSpeed = math.clamp(data.Base * speed, -1000, 1000)
		end
	end
end)

RunService.Heartbeat:Connect(function(delta)
	particleFrames += delta * 60 * math.max(MatchClock.Rate() - 1, 0)
	local frames = math.min(math.floor(particleFrames), 30)
	if frames < 1 then
		return
	end
	particleFrames = math.min(particleFrames - frames, 1)
	for item, data in pairs(speedObjects) do
		if data.Kind == "Particle" and item.Parent then
			pcall(item.FastForward, item, frames)
		end
	end
end)

--// Helpers \\--

local function sound(name, parent)
	local template = sounds:FindFirstChild(name)
	if not parent or not template or not template:IsA("Sound") then
		return
	end
	local clone = template:Clone()
	if clone then
		clone.Parent = parent
		trackSpeed(clone)
		clone:Play()
		Debris:AddItem(clone, math.max(clone.TimeLength, 6))
	end
end

local function emit(root)
	if not root then
		return
	end
	for _, item in ipairs(root:GetDescendants()) do
		if item:IsA("ParticleEmitter") then
			local count = item:GetAttribute("EmitCount")
			if type(count) == "number" and count > 0 then
				item:Emit(math.clamp(math.floor(count), 1, 100))
			end
		end
	end
end

local function enabled(root, value)
	if not root then
		return
	end
	for _, item in ipairs(root:GetDescendants()) do
		if item:IsA("ParticleEmitter") or item:IsA("Beam") then
			item.Enabled = value
		end
	end
end

local function body(model, ...)
	if not model or not model:IsA("Model") then
		return nil
	end
	for _, name in ipairs({ ... }) do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part
		end
	end
end

local function attachment(name, parent)
	local source = vfx:FindFirstChild(name)
	if not parent or not source or not source:IsA("Attachment") then
		return nil
	end
	local clone = source:Clone()
	if not clone then
		return nil
	end
	for _, item in ipairs(clone:GetDescendants()) do
		if item:IsA("BaseScript") or item:IsA("ModuleScript") then
			item:Destroy()
		end
	end
	clone.Parent = parent
	trackSpeed(clone)
	return clone
end

local function cleanPart(effect)
	effect.Anchored = true
	effect.CanCollide = false
	effect.CanTouch = false
	effect.CanQuery = false
	for _, item in ipairs(effect:GetDescendants()) do
		if item:IsA("BaseScript") or item:IsA("ModuleScript") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		elseif item:IsA("ParticleEmitter") or item:IsA("Beam") then
			item.Enabled = false
		end
	end
end

local function effectPart(name, cframe)
	local template = vfx:FindFirstChild(name)
	if not template or not template:IsA("BasePart") then
		return nil
	end
	local clone = template:Clone()
	if not clone then
		return nil
	end
	local offsets = {}
	for _, item in ipairs(clone:GetDescendants()) do
		if item:IsA("BasePart") then
			offsets[item] = clone.CFrame:ToObjectSpace(item.CFrame)
		end
	end
	cleanPart(clone)
	clone.CFrame = cframe
	for part, offset in pairs(offsets) do
		part.CFrame = cframe * offset
	end
	clone.Parent = Workspace.CurrentCamera
	trackSpeed(clone)
	Debris:AddItem(clone, 12)
	return clone
end

local function animateProperty(instance, property, target, duration, ease)
	local initial = instance[property]
	local startedAt = MatchClock.Now()
	task.spawn(function()
		while instance.Parent do
			local progress = math.clamp((MatchClock.Now() - startedAt) / duration, 0, 1)
			local alpha = ease == "Sine" and (1 - math.cos(math.pi * progress)) / 2 or 1 - (1 - progress) ^ 2
			if typeof(initial) == "number" then
				instance[property] = initial + (target - initial) * alpha
			else
				instance[property] = initial:Lerp(target, alpha)
			end
			if progress >= 1 then
				return
			end
			RunService.Heartbeat:Wait()
		end
	end)
end

local function aimFrame(origin, position)
	local flat = Vector3.new(origin.X, position.Y, origin.Z)
	if (position - flat).Magnitude > 0.001 then
		return CFrame.lookAt(position, position + (position - flat))
	end
	return CFrame.new(position)
end

local function safeDelay(state, delay, callback)
	MatchClock.Delay(delay, function()
		if state.Alive and state.Model.Parent then
			callback()
		end
	end)
end

--// Casts \\--

local function release(state)
	if not state or not state.Alive then
		return
	end
	state.Alive = false
	for _, name in ipairs({ "Flame", "Burst", "FlameEnable", "Shrine", "Projectile" }) do
		local item = state[name]
		if item then
			item:Destroy()
		end
	end
	casts[state.Id] = nil
end

local function beginCleave(state)
	local torso = body(state.Model, "Torso", "UpperTorso", "HumanoidRootPart")
	if not torso then
		return
	end
	local target = state.TargetPosition
	local direction = Vector3.new(target.X, torso.Position.Y, target.Z)
	local start = CFrame.new(torso.Position)
	if (direction - torso.Position).Magnitude > 0.001 then
		local launchOffset = math.min(3, (direction - torso.Position).Magnitude)
		start = CFrame.lookAt(torso.Position, direction) * CFrame.new(Vector3.new(0, 0, -launchOffset))
	end
	local projectile = effectPart("Cleave", start)
	if not projectile then
		return
	end
	state.Projectile = projectile
	enabled(projectile:FindFirstChild("Enable"), true)
	sound("Cleave", projectile)
	animateProperty(projectile, "CFrame", aimFrame(torso.Position, target), 0.8, "Sine")
end

local function beginFlame(state)
	local torso = body(state.Model, "Torso", "UpperTorso", "HumanoidRootPart")
	state.Burst = attachment("FlameArrowBurst", torso)
	state.FlameEnable = attachment("FlameArrowEnable", torso)
	emit(state.Burst)
	enabled(state.FlameEnable, true)
	sound("FlameArrow", torso)
	safeDelay(state, 0.5, function()
		local arm = body(state.Model, "Left Arm", "LeftHand", "LeftLowerArm")
		state.Flame = attachment("FlameArrow", arm)
		enabled(state.Flame, true)
		sound("Fire", torso)
	end)
end

local function begin(phaseIndex, model, origin, targetPosition, target, windup, range, radius, duration, castId)
	if casts[castId] then
		release(casts[castId])
	end
	local state = {
		Id = castId,
		Model = model,
		Target = target,
		Origin = origin,
		TargetPosition = targetPosition,
		Alive = true,
	}
	casts[castId] = state
	if phaseIndex == 3 then
		safeDelay(state, 0.63, function() beginFlame(state) end)
	elseif phaseIndex == 4 then
		local root = body(model, "HumanoidRootPart", "Torso", "UpperTorso")
		state.Shrine = attachment("MalevolentShrine", root)
		enabled(state.Shrine, true)
		sound("Malevolent Shrine", root)
	end
	MatchClock.Delay(math.max(windup + 3, windup + duration + 1), function()
		release(state)
	end)
end

--// Impacts \\--

local function constrainExplosion(effect, radius)
	if not effect or type(radius) ~= "number" or radius <= 0 then
		return
	end
	local particles = {}
	local maximum = 0
	for _, item in ipairs(effect:GetDescendants()) do
		if item:IsA("ParticleEmitter") then
			table.insert(particles, item)
			for _, key in ipairs(item.Size.Keypoints) do
				maximum = math.max(maximum, key.Value + key.Envelope)
			end
		end
	end
	local scale = maximum > 0 and math.min(1, radius * 2 / maximum) or 1
	for _, emitter in ipairs(particles) do
		local keys = {}
		local largest = 0
		for _, key in ipairs(emitter.Size.Keypoints) do
			local value = key.Value * scale
			local envelope = key.Envelope * scale
			largest = math.max(largest, value + envelope)
			table.insert(keys, NumberSequenceKeypoint.new(key.Time, value, envelope))
		end
		emitter.Size = NumberSequence.new(keys)
		local lifetime = math.max(emitter.Lifetime.Max, 0.001)
		local maxSpeed = math.max(0, radius - largest / 2) / lifetime
		local minSpeed = math.clamp(emitter.Speed.Min * scale, 0, maxSpeed)
		local speed = math.clamp(emitter.Speed.Max * scale, minSpeed, maxSpeed)
		emitter.Speed = NumberRange.new(minSpeed, speed)
		emitter.Acceleration = Vector3.zero
		emitter.VelocityInheritance = 0
	end
end

local function domain(origin, range, duration)
	local main = effectPart("MalevolentMain", CFrame.new(origin + Vector3.new(0, 13, 0)))
	local barrier = effectPart("DomainBarrier", CFrame.new(origin + Vector3.new(0, 5.5, 0)))
	if main then
		enabled(main, true)
		Debris:AddItem(main, duration + 3)
		for index = 0, 6 do
			MatchClock.Delay(duration * index / 6, function()
				if main.Parent then
					sound("CleavesInMalevolent", main)
				end
			end)
		end
	end
	if barrier then
		Debris:AddItem(barrier, duration + 3)
		local diameter = range * 2
		barrier.Size = Vector3.new(0.01, 0.01, 0.01)
		animateProperty(barrier, "Size", Vector3.new(diameter, diameter, diameter), 0.4)
	end
	MatchClock.Delay(duration + 0.1, function()
		if main and main.Parent then
			enabled(main, false)
		end
		if barrier and barrier.Parent then
			sound("DomainBreak", barrier)
			animateProperty(barrier, "Transparency", 1, 1)
			emit(barrier)
		end
	end)
end

local function impact(index, state, origin, position, range, radius, duration)
	local names = { "DismantleExplosion", "Cleave", "FlameArrowExplosion" }
	if index == 4 then
		domain(origin, range, duration)
	else
		local effect = effectPart(names[index], aimFrame(origin, position))
		if effect then
			if index == 1 or index == 3 then
				constrainExplosion(effect, radius)
			end
			if index == 2 then
				emit(effect:FindFirstChild("Emit"))
				sound("CleaveExplosion", effect)
				sound("Shockwave", effect)
			else
				emit(effect)
				sound(index == 1 and "Dismantle" or "Explosion", effect)
				if index == 1 then
					sound("DismantleBlood", effect)
				end
			end
		end
	end
	release(state)
end

--// Events \\--

local function onAttack(phase, index, model, origin, targetPosition, target, windup, range, radius, duration, castId)
	if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > 4
		or typeof(model) ~= "Instance" or not model:IsA("Model") or typeof(origin) ~= "Vector3"
		or typeof(targetPosition) ~= "Vector3" or type(windup) ~= "number" or type(range) ~= "number"
		or type(radius) ~= "number" or type(duration) ~= "number" or type(castId) ~= "number"
	then
		return
	end
	if phase == "Cast" then
		begin(index, model, origin, targetPosition, target, windup, range, radius, duration, castId)
	elseif phase == "Launch" and index == 2 then
		local state = casts[castId]
		if state and state.Alive and state.Model.Parent then
			state.TargetPosition = targetPosition
			beginCleave(state)
		end
	elseif phase == "Impact" then
		impact(index, casts[castId], origin, targetPosition, range, radius, duration)
	end
end

function TowerAttackEffects.Start()
	if started then
		return
	end
	started = true
	local event = ReplicatedStorage:WaitForChild("TowerAttackEffects")
	assert(event:IsA("RemoteEvent"), "TowerAttackEffects must be a RemoteEvent")
	event.OnClientEvent:Connect(onAttack)
end

return TowerAttackEffects
