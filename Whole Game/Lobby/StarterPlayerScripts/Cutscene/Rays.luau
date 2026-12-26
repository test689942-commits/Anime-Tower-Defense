--// Services \\--

local RunService = game:GetService("RunService")

--// Variables \\--

local FADE_DURATION = 1
local SOURCE_NAMES = { "Sunrays", "LightBeams" }

local Rays = {}

--// Functions \\--

local function getRotationToDown(direction)
	local down = -Vector3.yAxis
	local axis = direction:Cross(down)

	if axis.Magnitude < 0.001 then
		return CFrame.identity
	end

	return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(direction:Dot(down), -1, 1)))
end

local function fadeSequence(sequence, alpha)
	local keypoints = {}

	for i, keypoint in sequence.Keypoints do
		keypoints[i] = NumberSequenceKeypoint.new(keypoint.Time, 1 - (1 - keypoint.Value) * alpha)
	end

	return NumberSequence.new(keypoints)
end

local function copyRays(source, origin, created, beams)
	local sourceBeams = {}
	local startSum = Vector3.zero
	local endSum = Vector3.zero

	for _, item in source:GetDescendants() do
		if item:IsA("Beam") and item.Attachment0 and item.Attachment1 then
			table.insert(sourceBeams, item)
			startSum += item.Attachment0.WorldPosition
			endSum += item.Attachment1.WorldPosition
		end
	end

	if #sourceBeams == 0 then
		return
	end

	local startCenter = startSum / #sourceBeams
	local rotation = getRotationToDown((endSum / #sourceBeams - startCenter).Unit)
	local copies = {}

	local function copyAttachment(original)
		if not copies[original] then
			local attachment = Instance.new("Attachment")
			attachment.Name = "RayAttachment"
			attachment.Parent = workspace.Terrain
			attachment.WorldCFrame = CFrame.new(origin)
				* rotation
				* CFrame.new(-startCenter)
				* original.WorldCFrame
			copies[original] = attachment
			table.insert(created, attachment)
		end

		return copies[original]
	end

	for _, original in sourceBeams do
		local beam = original:Clone()
		beam.Attachment0 = copyAttachment(original.Attachment0)
		beam.Attachment1 = copyAttachment(original.Attachment1)
		beam.Transparency = NumberSequence.new(1)
		beam.Enabled = true
		beam.Parent = beam.Attachment0
		table.insert(beams, { object = beam, transparency = original.Transparency })
	end
end

function Rays.show(origin)
	local created = {}
	local beams = {}

	for _, name in SOURCE_NAMES do
		local source = workspace:FindFirstChild(name, true)

		if source then
			copyRays(source, origin, created, beams)
		end
	end

	local elapsed = 0
	local connection

	connection = RunService.RenderStepped:Connect(function(deltaTime)
		elapsed += deltaTime

		local alpha = math.min(elapsed / FADE_DURATION, 1)

		for _, data in beams do
			data.object.Transparency = fadeSequence(data.transparency, alpha)
		end

		if alpha >= 1 then
			connection:Disconnect()
		end
	end)

	return function()
		connection:Disconnect()

		for _, attachment in created do
			attachment:Destroy()
		end
	end
end

return Rays
