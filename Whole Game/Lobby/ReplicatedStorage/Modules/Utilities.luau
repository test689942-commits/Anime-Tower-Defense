local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local CollectionService = game:GetService('CollectionService')
local TweenService = game:GetService('TweenService')
local RunService = game:GetService('RunService')
local UIS = game:GetService('UserInputService')
local Debris = game:GetService("Debris")
local RenderStepped = RunService.Heartbeat

local Remotes = ReplicatedStorage.Remotes
local Modules = ReplicatedStorage.Modules

local Utilities = {}

_G.Debris = function(Item,Duration)
	coroutine.resume(coroutine.create(function()
		wait(Duration)
		Item:Destroy()
	end))
end;

local Cooldowns = {}

function Utilities:Transparency(Data)
	local Part = Data.Part
	local Visibility = Data.Transparency
	local Speed = Data.Speed

	local t1 = TweenInfo.new(Speed,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,0,false,0)

	local tween = TweenService:Create(Part,t1,{Transparency = Visibility})
	tween:Play()
	return tween
end

local RenderStepped = game:GetService("RunService").Heartbeat

function Utilities:BTWait(waitTime)
	local startTime = os.clock()

	local currentTime = os.clock()
	while os.clock() - startTime <= waitTime do
		if os.clock() - currentTime >= 0.01 then
			RenderStepped:Wait()
			currentTime = os.clock()
		end
	end
	return os.clock() - startTime
end

function Utilities.DecimalRandom(minimum, maximum)
	return math.random()*(maximum-minimum) + minimum
end

function Utilities:CloneDictionary(Dictionary)
	local NewDictionary = {}

	for i,v in pairs(Dictionary) do
		NewDictionary[i] = typeof(v) == "table" and Utilities:CloneDictionary(v) or v
	end

	return NewDictionary
end

function Utilities:TweenFov(Cam,Dur,FOV)

	local fov_tween = TweenService:Create(Cam, TweenInfo.new(Dur, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {FieldOfView = FOV})
	fov_tween:Play()

	return fov_tween
end

function Utilities:RaycastDown(partPosition)
	local raycastResult = workspace:Raycast(partPosition + Vector3.new(0,200,0) , Vector3.new(0, -500, 0))
	if raycastResult then
		return raycastResult.Position.Y
	end
	return nil
end

function Utilities:quadraticBezier(t, p0, p1, p2)
	return (1 - t)^2 * p0 + 2 * (1 - t) * t * p1 + t^2 * p2
end

function Utilities:cubicBezier(t, p0, p1, p2, p3)
	return (1 - t)^3 * p0 + 3 * (1 - t)^2 * t * p1 + 3 * (1 - t) * t^2 * p2 + t^3 * p3
end

function Utilities.DamageIndicator(Victim,DamageAmount)

end

function Utilities:ParticleToggle(Particles : ParticleEmitter , Status : boolean)
	for _, Particle in Particles do
		if Particle:IsA("ParticleEmitter") then
			Particle.Enabled = Status
		end
	end
end

function Utilities:AddDebris(obj: Instance, n: number): ()
	task.delay(n, function(): ()
		if obj and obj.Parent ~= nil then
			obj:Destroy()
		end
	end)
end

function Utilities:ResetValue(WhereIstParented, Object, Duration, ResetVal)
	local ObjectTing = WhereIstParented:FindFirstChild(Object)
	coroutine.wrap(function()
		ObjectTing.Changed:Connect(function()
			local Debounce = false
			ObjectTing.Changed:Connect(function()
				if Debounce == false then
					Debounce = true
				end
			end)
			wait(Duration)
			if Debounce == false then
				ObjectTing.Value = ResetVal or 0
			end
		end)
	end)()	
end

function Utilities:AddValue(Type, Name, Value, Character, Duration)
	local CreateValue = Instance.new(Type)
	CreateValue.Name = Name
	CreateValue.Value = Value
	CreateValue.Parent  = Character

	if Duration then
		_G.Debris(CreateValue,Duration)
	end

	return CreateValue
end

function Utilities:PlaySound(Data)
	local Mode = Data.Mode
	local Sound : Sound
	if Mode == "Play" then
		local Sound = Data.Sound
		Sound:Play()
	elseif Mode == "Clone" then
		local Parent = Data.Parent
		Sound = Data.Sound:Clone()
		Sound.Parent = Parent
		Sound.Volume = Data.Volume or Sound.Volume
		Sound:Play()
		Debris:AddItem(Sound,Sound.TimeLength / Sound.PlaybackSpeed)
	elseif Mode == "Create" then
		local Parent = Data.Parent
		local SoundId = Data.SoundId
		local Volume = Data.Volume
		Sound = Instance.new("Sound")
		Sound.SoundId = SoundId
		Sound.Volume = Volume or 1
		Sound.Parent = Parent
		Sound:Play()
		Debris:AddItem(Sound,Sound.TimeLength / Sound.PlaybackSpeed)
	end
	return Sound
end

function Utilities:MakeMotor(Parent, p0, p1, c0, c1, Name)
	local wel = Instance.new("Motor6D")
	wel.Part0 = p0
	wel.Part1 = p1
	wel.C0 = c0
	if c1 ~= nil then
		wel.C1 = c1
	end
	wel.Parent = Parent
	wel.Name = Name or "Weld"
	return wel
end

function Utilities:Emit(particles: {ParticleEmitter})
	for _, particle in particles do
		if not particle:IsA("ParticleEmitter") then continue end
		local emitCount = particle:GetAttribute("EmitCount")
		local emitDelay = particle:GetAttribute("EmitDelay")
		if emitCount then
			if emitDelay and emitDelay > 0 then
				task.delay(emitDelay, particle.Emit, particle, emitCount)
			else
				particle:Emit(emitCount)
				task.delay(particle.Lifetime.Max, function()
					particle:Destroy()
				end)
			end
		end
	end
end

function Utilities:DestroyEffects(particles: {ParticleEmitter})
	for _, particle in particles do
		if not particle:IsA("ParticleEmitter") then continue end
		particle.Enabled = false
		task.delay(particle.Lifetime.Max, function()
			particle:Destroy()
		end)
	end
end

function Utilities:HasCooldown(Character : Model, Name : string) : boolean
	return Cooldowns[Character] and Cooldowns[Character][Name]
end

function Utilities:AddCooldown(Character : Model, Name : string, Duration : number)

	if not Cooldowns[Character] then
		Cooldowns[Character] = {}
	end

	Cooldowns[Character][Name] = true

	task.delay(Duration, function()
		Utilities:RemoveCooldown(Character, Name)
	end)
end

function Utilities:RemoveCooldown(Character : Model, Name : string)
	if Cooldowns[Character] and Cooldowns[Character][Name] then
		Cooldowns[Character][Name] = nil
	end
end

function Utilities:Speed(Humanoid : Humanoid, Speed : number, JumpPower : number, Lifetime : number)
	local CharacterValues = Attribute(Humanoid.Parent)
	if Humanoid.Parent:HasTag("Running") then
		if Speed == CharacterValues.DefSpeed then
			for _, v in pairs(Humanoid.Parent:GetChildren()) do
				if v.Name == "WalkSpeed" then
					v:Destroy()
				end
			end

			local WalkSpeed = Instance.new("NumberValue")
			WalkSpeed.Name = "WalkSpeed"
			WalkSpeed.Value = CharacterValues.DefSpeed + 7
			WalkSpeed.Parent = Humanoid.Parent
			if Lifetime then
				Utilities:AddDebris(WalkSpeed,Lifetime)
			end		else
			for _, v in pairs(Humanoid.Parent:GetChildren()) do
				if v.Name == "WalkSpeed" then
					v:Destroy()
				end
			end

			local WalkSpeed = Instance.new("NumberValue")
			WalkSpeed.Name = "WalkSpeed"
			WalkSpeed.Value = Speed or CharacterValues.DefSpeed + 7
			WalkSpeed.Parent = Humanoid.Parent
			if Lifetime then
				Utilities:AddDebris(WalkSpeed,Lifetime)
			end
		end
	elseif not Humanoid.Parent:HasTag("Running") then
		for _, v in pairs(Humanoid.Parent:GetChildren()) do
			if v.Name == "WalkSpeed" then
				v:Destroy()
			end
		end

		local WalkSpeed = Instance.new("NumberValue")
		WalkSpeed.Name = "WalkSpeed"
		WalkSpeed.Value = Speed or CharacterValues.DefSpeed
		WalkSpeed.Parent = Humanoid.Parent
		if Lifetime then
			Utilities:AddDebris(WalkSpeed,Lifetime)
		end
	end
	Humanoid.JumpPower = JumpPower or CharacterValues.DefSpeed
end

function Utilities:RemoveSpeed(Humanoid : Humanoid)
	local CharacterValues = Attribute(Humanoid.Parent)

	for _, v in pairs(Humanoid.Parent:GetChildren()) do
		if v.Name == "WalkSpeed" then
			v:Destroy()
		end
	end

	for _, v in pairs(Humanoid.Parent:GetChildren()) do
		if v.Name == "JumpPower" then
			v:Destroy()
		end
	end

	Humanoid.JumpPower = CharacterValues.DefSpeed or 16
	Humanoid.JumpPower = CharacterValues.DefJump or 50

end

function Utilities:StateHandle(Humanoid : Humanoid, Bool : boolean)
	for _, Item in pairs(Enum.HumanoidStateType:GetEnumItems()) do
		if Item ~= Enum.HumanoidStateType.None and Item ~= Enum.HumanoidStateType.Dead then
			Humanoid:SetStateEnabled(Item, Bool)
		end
	end
end

return Utilities
