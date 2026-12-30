--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MatchClock = require(ReplicatedStorage:WaitForChild("GameTowers"):WaitForChild("MatchClock"))
local aoe = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("VFX"):WaitForChild("AoeAssets")
local AttackIndicators = {}

--// Helpers \\--

local function destroy(state)
	if state and state.Visual then
		state.Visual:Destroy()
		state.Visual = nil
	end
end

local function resize(sequence, diameter, fullSize)
	local maximum = 0
	for _, key in ipairs(sequence.Keypoints) do
		maximum = math.max(maximum, key.Value + key.Envelope)
	end
	local factor = 1
	if maximum > 0 then
		factor = fullSize and diameter / maximum or math.min(1, diameter / maximum)
	end
	local keys = {}
	for _, key in ipairs(sequence.Keypoints) do
		table.insert(keys, NumberSequenceKeypoint.new(key.Time, key.Value * factor, key.Envelope * factor))
	end
	return NumberSequence.new(keys)
end

local function preparePart(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Transparency = 1
	for _, item in ipairs(part:GetDescendants()) do
		if item:IsA("BaseScript") or item:IsA("ModuleScript") then
			item:Destroy()
		end
	end
end

local function createCircle(state, shape, radius)
	local template = aoe:FindFirstChild("Circle")
	local visual = template and template:Clone()
	if not visual or not visual:IsA("BasePart") then
		return nil
	end
	local centre = visual:FindFirstChild("Centre")
	local arrow = visual:FindFirstChild("Arrows")
	local endpoint = visual:FindFirstChild("A")
	local centreEndpoint = visual:FindFirstChild("B")
	if not centre or not centre:IsA("Attachment") or not endpoint or not endpoint:IsA("Attachment")
		or not centreEndpoint or not centreEndpoint:IsA("Attachment") or not arrow or not arrow:IsA("Beam")
	then
		visual:Destroy()
		return nil
	end
	preparePart(visual)
	visual.Size = Vector3.new(radius * 2, visual.Size.Y, radius * 2)
	for _, item in ipairs(centre:GetDescendants()) do
		if item:IsA("ParticleEmitter") then
			item.Size = resize(item.Size, radius * 2, item.Name == "Range")
			item.Speed = NumberRange.new(0.001)
			item.Acceleration = Vector3.zero
			item.VelocityInheritance = 0
			item.LockedToPart = true
			item.Enabled = true
		end
	end
	arrow.FaceCamera = false
	arrow.Enabled = shape ~= "FullAoE"
	state.Centre = centre
	state.Endpoint = endpoint
	state.CentreEndpoint = centreEndpoint
	state.Arrow = arrow
	return visual
end

local function createLine(state, width)
	local template = aoe:FindFirstChild("Line")
	local visual = template and template:Clone()
	if not visual or not visual:IsA("BasePart") then
		return nil
	end
	local first = visual:FindFirstChild("A")
	local last = visual:FindFirstChild("B")
	local beam = visual:FindFirstChild("Beam", true)
	if not first or not first:IsA("Attachment") or not last or not last:IsA("Attachment")
		or not beam or not beam:IsA("Beam")
	then
		visual:Destroy()
		return nil
	end
	preparePart(visual)
	for _, item in ipairs(visual:GetDescendants()) do
		if item:IsA("ParticleEmitter") then
			item.Size = resize(item.Size, width, false)
		end
	end
	beam.Width0 = width
	beam.Width1 = width
	beam.CurveSize0 = 0
	beam.CurveSize1 = 0
	beam.Enabled = true
	state.First = first
	state.Last = last
	return visual
end

local function build(state, shape, radius, width)
	destroy(state)
	state.Shape, state.Radius, state.Width = shape, radius, width
	state.Centre, state.Endpoint, state.CentreEndpoint, state.First, state.Last, state.Arrow = nil, nil, nil, nil, nil, nil
	local visual
	if shape == "Circle" then
		visual = createCircle(state, shape, radius)
	elseif shape == "Line" then
		visual = createLine(state, width)
	end
	if visual then
		state.Rotation = visual.CFrame.Rotation
		visual.Parent = Workspace.CurrentCamera
		state.Visual = visual
	end
end

local function part(model, ...)
	for _, name in ipairs({ ... }) do
		local item = model:FindFirstChild(name)
		if item and item:IsA("BasePart") then
			return item
		end
	end
end

local function targetPosition(model, origin, range)
	local target = model:FindFirstChild("GameTowerAimTarget")
	local enemy = target and target:IsA("ObjectValue") and target.Value
	local root = enemy and enemy.Parent and part(enemy, "HumanoidRootPart", "Torso", "UpperTorso")
	if root then
		return root.Position
	end
	local look = model:GetPivot().LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.001 then
		flat = Vector3.new(0, 0, -1)
	end
	return origin + flat.Unit * (range * 0.65)
end

local function update(state, origin, range, shape, radius, width)
	if not Workspace.CurrentCamera or typeof(origin) ~= "Vector3" or type(range) ~= "number" or range <= 0
		or type(radius) ~= "number" or type(width) ~= "number"
	then
		return
	end
	local visualRadius = shape == "FullAoE" and range or radius
	if state.Shape ~= shape or state.Radius ~= visualRadius or state.Width ~= width or not state.Visual then
		build(state, shape, visualRadius, width)
	end
	local visual = state.Visual
	if not visual then
		return
	end
	if visual.Parent ~= Workspace.CurrentCamera then
		visual.Parent = Workspace.CurrentCamera
	end
	local target = targetPosition(state.Model, origin, range)
	local ground = Vector3.new(origin.X, origin.Y + 0.05, origin.Z)
	if shape == "Circle" or shape == "FullAoE" then
		local center = shape == "FullAoE" and ground or Vector3.new(target.X, ground.Y, target.Z)
		visual.CFrame = CFrame.new(center) * state.Rotation * CFrame.new(-state.Centre.Position)
		local torso = part(state.Model, "Torso", "UpperTorso", "HumanoidRootPart")
		if torso and shape == "Circle" then
			local circlePosition = visual.CFrame:PointToWorldSpace(state.Centre.Position)
			local first, last = state.Arrow.Attachment0, state.Arrow.Attachment1
			if (first == state.Endpoint and last == state.CentreEndpoint)
				or (first == state.CentreEndpoint and last == state.Endpoint)
			then
				local start = first == state.Endpoint and torso.Position or circlePosition
				local finish = last == state.Endpoint and torso.Position or circlePosition
				local delta = Vector3.new(finish.X - start.X, 0, finish.Z - start.Z)
				if delta.Magnitude < 0.001 then
					delta = Vector3.new(0, 0, -1)
				end
				local direction = delta.Unit
				local sideways = direction:Cross(Vector3.yAxis)
				local rise = (direction + Vector3.yAxis).Unit
				local fall = (direction - Vector3.yAxis).Unit
				local curve = math.clamp(delta.Magnitude * 0.5, 2, 12)
				state.Arrow.CurveSize0 = curve
				state.Arrow.CurveSize1 = curve
				first.CFrame = visual.CFrame:ToObjectSpace(CFrame.fromMatrix(start, rise, sideways))
				last.CFrame = visual.CFrame:ToObjectSpace(CFrame.fromMatrix(finish, fall, sideways))
			end
		end
	elseif shape == "Line" then
		local delta = Vector3.new(target.X - origin.X, 0, target.Z - origin.Z)
		if delta.Magnitude < 0.001 then
			delta = Vector3.new(0, 0, -1)
		end
		local direction = delta.Unit
		local midpoint = ground + direction * (range / 2)
		visual.Size = Vector3.new(range, visual.Size.Y, width)
		visual.CFrame = CFrame.fromMatrix(midpoint, direction, Vector3.yAxis, direction:Cross(Vector3.yAxis))
		state.First.Position = Vector3.new(-range / 2, 0, 0)
		state.Last.Position = Vector3.new(range / 2, 0, 0)
	end
end

--// Lifecycle \\--

function AttackIndicators.new()
	local selected
	local controller = {}

	function controller.SetSelected(model)
		if selected and selected.Model ~= model then
			destroy(selected)
			selected = nil
		end
		if model and not selected then
			selected = { Model = model }
		end
	end

	RunService.RenderStepped:Connect(function()
		if not selected then
			return
		end
		local model = selected.Model
		if not model.Parent then
			controller.SetSelected(nil)
			return
		end
		local shape = model:GetAttribute("AttackShape")
		local radius = model:GetAttribute("AttackRadius")
		local width = model:GetAttribute("AttackWidth")
		local range = model:GetAttribute("Range")
		local origin = model:GetAttribute("PlacementPosition")
		local castUntil = model:GetAttribute("GameTowerCastUntil")
		if type(castUntil) == "number" and MatchClock.Now() < castUntil then
			local castShape = model:GetAttribute("GameTowerCastShape")
			local castRadius = model:GetAttribute("GameTowerCastRadius")
			local castWidth = model:GetAttribute("GameTowerCastWidth")
			local castRange = model:GetAttribute("GameTowerCastRange")
			if type(castShape) == "string" and type(castRadius) == "number"
				and type(castWidth) == "number" and type(castRange) == "number"
			then
				shape, radius, width, range = castShape, castRadius, castWidth, castRange
			end
		end
		if type(shape) == "string" then
			update(selected, origin, range, shape, radius, width)
		end
	end)
	return controller
end

return AttackIndicators
