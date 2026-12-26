--// Variables \\--

local activeEnemies = workspace:WaitForChild("ActiveEnemies")

local path = workspace:WaitForChild("Map"):WaitForChild("Path")
local mainEffect = path:WaitForChild("Entrance"):WaitForChild("SpawnEffect")
local branchEffect = path:WaitForChild("SecondPath"):WaitForChild("Entrance"):WaitForChild("SpawnEffect")

--// Functions \\--

local function getEffect(model)
	if (model:GetAttribute("Path") or 1) == 1 then
		return mainEffect
	end

	return branchEffect
end

local function playEffect(model)
	for _, emitter in ipairs(getEffect(model):GetDescendants()) do
		if emitter:IsA("ParticleEmitter") then
			emitter:Emit(emitter:GetAttribute("EmitCount") or 1)
		end
	end
end

--// Events \\--

activeEnemies.ChildAdded:Connect(playEffect)
