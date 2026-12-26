local unit = game.Workspace["Sukuna"]
local pos = game.Workspace:WaitForChild("pos")

local rt = unit:WaitForChild("HumanoidRootPart")
local humanoid = unit:WaitForChild("Humanoid")

wait()
local mesh = script:WaitForChild("Mesh")
local sounds = script:WaitForChild("Sounds")
local animations = script:WaitForChild("Animations")
local effectsfolder = game.Workspace.CurrentCamera

local tween_service = game:GetService("TweenService")
local run_service = game:GetService("RunService")
local debris_service = game:GetService("Debris")
local debris = game:GetService("Debris")

local function Sound(instance, parent, debrisTime)
	local audio = instance:Clone()
	audio.Parent = parent
	audio:Play()

	game.Debris:AddItem(audio, debrisTime)
end

wait()
local chosen_skill = 1
wait()

humanoid:LoadAnimation(animations.idle):Play()

local function returnSurface(position, value, direction)

	local parameters = RaycastParams.new()
	parameters.FilterType = Enum.RaycastFilterType.Include
	parameters.FilterDescendantsInstances = { workspace.Terrain, workspace }

	local cast = workspace:Raycast(position, direction or Vector3.new(0, value or -30, 0), parameters)
	if cast then
		return cast.Position, cast
	else
		return nil
	end
end

local RNG = Random.new()

local directions = {
	[Vector3.new(0.5, 0, 0)] = {
		["orientation"] = Vector3.new(-90, 0, 0),
	},
	[Vector3.new(-0.5, 0, 0)] = {
		["orientation"] = Vector3.new(90, 0, 0),
	},
	[Vector3.new(0, -0.5, 0)] = {
		["angles"] = CFrame.Angles(0, math.rad(math.random(0, 360)), math.rad(-90)),
	},
	[Vector3.new(0, 0.5, 0)] = {
		["angles"] = CFrame.Angles(0, math.rad(math.random(0, 360)), math.rad(90)),
	},
	[Vector3.new(0, 0, 0.5)] = {
		["orientation"] = Vector3.new(90, 90, 0),
	},
	[Vector3.new(0, 0, -0.5)] = {
		["orientation"] = Vector3.new(90, 90, 0),
	},
}

local function setupTouchedInterest(drop, xRandom, zRandom)
	local event
	event = game:GetService("RunService").RenderStepped:Connect(function()
		local surfacePosition
		local castResults

		for i, v in directions do
			surfacePosition, castResults = returnSurface(drop.Attachment.WorldPosition, nil, i)

			if surfacePosition then
				break
			end
		end

		if not surfacePosition then
			return
		end


		event:Disconnect()

		local squareSize = RNG:NextNumber(0.75, 3)
		local drop = drop
		drop.Anchored = true
		drop.Parent = effectsfolder
		drop.Orientation = game.ReplicatedStorage.Effects.Blood.Orientation
		drop.Position = Vector3.new(drop.Position.X, 0.5, drop.Position.Z)


		for i,v in pairs(drop:GetChildren()) do
			if v:IsA("ParticleEmitter") then
				v.Enabled = false
			end
		end

		task.wait(0.1)

		for i,v in pairs(drop.HitGround:GetChildren()) do
			if v:IsA("ParticleEmitter") then
				v:Emit(v:GetAttribute("EmitCount"))
			end
		end

		task.wait(3)

		drop:Destroy()
		drop = nil
	end)
end

local function BloodDrop(velocityMultiplier, parent)
	velocityMultiplier = velocityMultiplier or 1

	task.spawn(function()
		local surfacePosition = returnSurface(parent.Position)

		local _tick = tick()
		local yVelocity = 25--*velocityMultiplier
		local xRandom = math.random(-10, 10)*velocityMultiplier
		local zRandom = math.random(-10, 10)*velocityMultiplier

		local dropClone = game.ReplicatedStorage.Effects.Blood:Clone()
		dropClone.CFrame = CFrame.new(
			parent.Position + Vector3.new(math.random(-1, 1), 0.2, math.random(-1, 1))
		)
		dropClone.Parent = effectsfolder

		for i,v in pairs(dropClone.Attachment:GetChildren()) do
			if v:IsA("ParticleEmitter") then
				v:Emit(v:GetAttribute("EmitCount"))
			end
		end

		setupTouchedInterest(dropClone, xRandom, zRandom)
		repeat
			game:GetService("RunService").RenderStepped:Wait()
			yVelocity -= 0.35
			dropClone.Velocity = (
				(surfacePosition + Vector3.new(xRandom, yVelocity, zRandom)) - dropClone.Position
			).Unit * 20*velocityMultiplier
		until (tick() - _tick) >= 0.35
	end)
end

while wait(7) do	

	if chosen_skill == 1 then

		chosen_skill = 2
		rt.CFrame = CFrame.new(rt.Position, pos.Position)

		function movehere1()
			local animation = humanoid:LoadAnimation(animations.attk1):Play()
			wait(1.5)

			local vfx = game.ReplicatedStorage.DismantleExplosion:Clone()
			vfx.Parent = effectsfolder
			vfx.CFrame = pos.CFrame

			task.wait()
			Sound(sounds["Dismantle"], rt, 5)
			Sound(sounds["DismantleBlood"], rt, 5)

			for i,v in pairs(vfx:GetDescendants()) do
				if v:IsA("ParticleEmitter") then
					v:Emit(v:GetAttribute("EmitCount"))
				end
			end
			game.Debris:AddItem(vfx, 3)
		end

		movehere1()
	elseif chosen_skill == 2 then

		chosen_skill = 3
		rt.CFrame = CFrame.new(rt.Position, pos.Position)
		function movehere2()
			local action = humanoid:LoadAnimation(animations.attk2):Play()
			wait(0.6)
			local cleave = game.ReplicatedStorage.Cleave:Clone()
			cleave.CFrame = rt.CFrame * CFrame.new(0,0,-3)
			cleave.Parent = effectsfolder
			for i,v in pairs(cleave.Enable:GetChildren()) do
				if v:IsA("ParticleEmitter") then
					v.Enabled = true
				end
			end

			task.delay(.1, function()

				for i=1,12 do
					Sound(sounds.Cleave, cleave, 2)
					BloodDrop(math.random(1,2), cleave)
					BloodDrop(math.random(1,2), cleave)
					task.wait(.08)
				end

			end)

			local tween = game:GetService("TweenService"):Create(cleave, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, false, 0), {CFrame = pos.CFrame})
			tween:Play()

			tween.Completed:Connect(function()
				task.wait(0.1)
				Sound(sounds.CleaveExplosion, cleave, 6)
				Sound(sounds.Shockwave, cleave, 6)

				for i,v in pairs(cleave.Enable:GetChildren()) do
					if v:IsA("ParticleEmitter") then
						v.Enabled = false
					end
				end

				for i,v in pairs(cleave.Emit:GetChildren()) do
					if v:IsA("ParticleEmitter") then
						v:Emit(v:GetAttribute("EmitCount"))
					end
				end

				for i=1,15 do
					task.wait(.01)
					BloodDrop(2, cleave)
				end
			end)
			game.Debris:AddItem(cleave, 4)
		end
		movehere2()
	elseif chosen_skill == 3 then

		chosen_skill = 4
		rt.CFrame = CFrame.new(rt.Position, pos.Position)
		function movehere3()
			local action = humanoid:LoadAnimation(animations.attk3):Play()
			task.wait(0.63)
            Sound(sounds.FlameArrow, rt, 4)
			local vfx = unit.Torso.FlameArrowBurst
			for i,v in pairs(vfx:GetDescendants()) do
				if v:IsA("ParticleEmitter") then
					v:Emit(v:GetAttribute("EmitCount"))
				end
			end
			for i,v in pairs(unit.Torso.FlameArrowEnable:GetDescendants()) do
				if v:IsA("ParticleEmitter") then
					v.Enabled = true
				end
			end
            task.wait(0.5)
			for i,v in pairs(unit["Left Arm"].FlameArrow:GetDescendants()) do
				if v:IsA("ParticleEmitter") then
					v.Enabled = true
				end
			end
			for i,v in pairs(unit["Left Arm"].FlameArrow:GetDescendants()) do
				if v:IsA("Beam") then
                    v.Enabled = true
					local oldwidth = v.Width0
					local oldwidth1 = v.Width1
                    v.Width0 = 0
					v.Width0 = 1
					game:GetService("TweenService"):Create(v, TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, false, 0), {Width1 = oldwidth1, Width0 = oldwidth}):Play()
				end
			end
			Sound(sounds.Fire, rt, 4)
            task.wait(0.8)
			Sound(sounds.Explosion, rt, 4)
            local explosion = game.ReplicatedStorage.FlameArrowExplosion:Clone()
            explosion.Parent = effectsfolder
            explosion.CFrame = pos.CFrame
			for i,v in pairs(explosion:GetDescendants()) do
				if v:IsA("ParticleEmitter") then
					v:Emit(v:GetAttribute("EmitCount"))
				end
			end
            game.Debris:AddItem(explosion, 6)
			for i,v in pairs(unit["Left Arm"].FlameArrow:GetDescendants()) do
				if v:IsA("Beam") then
					v.Enabled = false
				end
			end

			for i,v in pairs(unit["Left Arm"].FlameArrow:GetDescendants()) do
				if v:IsA("ParticleEmitter") then
					v.Enabled = false
				end
			end
			for i,v in pairs(unit.Torso.FlameArrowEnable:GetDescendants()) do
				if v:IsA("ParticleEmitter") then
					v.Enabled = false
				end
			end
		end
		movehere3()
	elseif chosen_skill == 4 then

		chosen_skill = 1
		rt.CFrame = CFrame.new(rt.Position, pos.Position)
		function movehere4()
			local action = humanoid:LoadAnimation(animations.attk4):Play()

			local vfx = rt.MalevolentShrine

			-- local shrine = game.ReplicatedStorage.MalevolentShrine:Clone()

			Sound(sounds["Malevolent Shrine"], rt, 5)

			for i,v in pairs(vfx:GetChildren()) do
				v.Enabled = true
			end

			task.wait(1)

			local newvfx = game.ReplicatedStorage.MalevolentMain:Clone()
			newvfx.CFrame = rt.CFrame * CFrame.new(0, 13, 0)
			newvfx.Parent = effectsfolder

			local domainbarrier = game.ReplicatedStorage.DomainBarrier:Clone()
			domainbarrier.Parent = effectsfolder
			domainbarrier.CFrame = newvfx.CFrame * CFrame.new(0, -7.5, 0)
			domainbarrier.Size = Vector3.new(0,0,0)

			game:GetService("TweenService"):Create(domainbarrier, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Size = Vector3.new(100, 100, 100)}):Play()

			for i,v in pairs(newvfx:GetDescendants()) do
				if v:IsA("ParticleEmitter") then
					v.Enabled = true
				end
			end

			for i,v in pairs(vfx:GetChildren()) do
				v.Enabled = false
			end

			task.delay(.01, function()
				for i=1,65 do
					task.wait(.1)
					Sound(sounds.CleavesInMalevolent, rt, 3)
				end
			end)

			task.wait(7)

			Sound(sounds["DomainBreak"], rt, 5)


			game:GetService("TweenService"):Create(domainbarrier, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {Size = Vector3.new(130, 130, 130), Transparency = 1}):Play()
			for i,v in pairs(domainbarrier:GetDescendants()) do
				if v:IsA("ParticleEmitter") then
					v:Emit(v:GetAttribute("EmitCount"))
				end
			end
			game.Debris:AddItem(domainbarrier, 5)
			for i,v in pairs(newvfx:GetDescendants()) do
				if v:IsA("ParticleEmitter") then
					v.Enabled = false
				end
			end
			game.Debris:AddItem(newvfx, 4)

		end
		movehere4()
	end
end

