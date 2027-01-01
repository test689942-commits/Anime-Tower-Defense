--// Setup \\--

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local models = require(script.Parent:WaitForChild("ModelUtil"))
local Followers = {}
local records = {}
local visualFolder
local started = false

local function animationId(template, key)
	for _, object in ipairs(template:GetDescendants()) do
		if object:IsA("Animation") and object.AnimationId ~= "" then
			local node = object
			while node and node ~= template do
				if string.find(string.lower(node.Name), key, 1, true) then
					return object.AnimationId
				end
				node = node.Parent
			end
		end
	end
end

local function makeFollower(template)
	local idleId, walkId = animationId(template, "idle"), animationId(template, "walk")
	local clone = template:Clone()
	if not clone then
		return nil
	end

	local humanoid = clone:FindFirstChildOfClass("Humanoid")
	local r6 = humanoid and humanoid.RigType == Enum.HumanoidRigType.R6

	idleId = idleId or (r6 and "rbxassetid://180435571" or "rbxassetid://507766666")
	walkId = walkId or (r6 and "rbxassetid://180426354" or "rbxassetid://507777826")
	local root = clone:FindFirstChild("HumanoidRootPart", true)
		or clone.PrimaryPart
		or clone:FindFirstChildWhichIsA("BasePart", true)
	if not root or not root:IsA("BasePart") then
		clone:Destroy()
		warn("Unit model needs a BasePart to follow")
		return nil
	end

	for _, object in ipairs(clone:GetDescendants()) do
		if object:IsA("BaseScript") or object:IsA("ModuleScript") then
			object:Destroy()
		elseif object:IsA("BasePart") then
			object.Anchored = object == root
			object.CanCollide = false
			object.CanTouch = false
			object.CanQuery = false
			object.Massless = true
		end
	end

	clone.PrimaryPart = root
	if humanoid then
		humanoid.AutoRotate = false
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end

	local controller = humanoid or clone:FindFirstChildOfClass("AnimationController")
	if not controller then
		controller = Instance.new("AnimationController")
		controller.Parent = clone
	end

	local animator = controller:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = controller
	end

	clone.Parent = visualFolder

	local function load(id, priority)
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		animation.Parent = animator
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if not ok then
			warn("Follower animation could not load: " .. tostring(id))
			return nil
		end

		track.Looped = true
		track.Priority = priority
		return track
	end

	local idle = load(idleId, Enum.AnimationPriority.Idle)
	local walk = load(walkId, Enum.AnimationPriority.Movement)
	if idle then
		idle:Play(0.2)
	end

	local box, size = clone:GetBoundingBox()
	local boxInPivot = clone:GetPivot():ToObjectSpace(box)
	return {
		Model = clone,
		Idle = idle,
		Walk = walk,
		Moving = false,
		Transform = nil,
		BoxInPivot = boxInPivot,
		BoxSize = size,
	}
end

local function destroyFollowers(record)
	for _, follower in ipairs(record.followers) do
		follower.Model:Destroy()
	end

	table.clear(record.followers)
end

local function watchPlayer(player)
	if records[player] then
		return
	end

	local record = {
		followers = {},
		connections = {},
		folderConnections = {},
		folder = nil,
		queued = false,
		dead = false,
	}
	records[player] = record

	local function schedule()
		if record.queued then
			return
		end

		record.queued = true
		task.defer(function()
			record.queued = false
			if record.dead then
				return
			end

			destroyFollowers(record)
			local folder = record.folder
			if not folder or not folder.Parent then
				return
			end

			local slots = folder:GetChildren()
			table.sort(slots, function(first, second)
				return first.Name < second.Name
			end)
			for _, slot in ipairs(slots) do
				if slot:IsA("StringValue") and string.match(slot.Name, "^Slot%d+$") then
					local unitId = slot:GetAttribute("UnitId")
					local template = models.Find(unitId)
					local follower = template and makeFollower(template)
					if follower then
						table.insert(record.followers, follower)
					else
						warn("Follower model missing for " .. tostring(unitId))
					end
				end
			end
		end)
	end

	local function bindFolder(folder)
		for _, connection in ipairs(record.folderConnections) do
			connection:Disconnect()
		end

		table.clear(record.folderConnections)
		record.folder = folder
		if folder then
			table.insert(record.folderConnections, folder.ChildAdded:Connect(schedule))
			table.insert(record.folderConnections, folder.ChildRemoved:Connect(schedule))
		end

		schedule()
	end

	table.insert(
		record.connections,
		player.ChildAdded:Connect(function(child)
			if child.Name == "LobbyEquippedUnits" and child:IsA("Folder") then
				bindFolder(child)
			end
		end)
	)
	table.insert(
		record.connections,
		player.ChildRemoved:Connect(function(child)
			if child == record.folder then
				bindFolder(nil)
			end
		end)
	)
	table.insert(record.connections, player.CharacterAdded:Connect(function()
		schedule()
		record.smoothPosition = nil
		record.smoothVelocity = nil
		record.facing = nil
		record.lastPosition = nil
		record.moving = false
	end))
	table.insert(
		record.connections,
		player.CharacterRemoving:Connect(function()
			destroyFollowers(record)
			record.facing = nil
			record.lastPosition = nil
			record.smoothPosition = nil
			record.smoothVelocity = nil
			record.moving = false
		end)
	)
	local existing = player:FindFirstChild("LobbyEquippedUnits")
	if existing and existing:IsA("Folder") then
		bindFolder(existing)
	end
end

local function unwatchPlayer(player)
	local record = records[player]
	if not record then
		return
	end

	record.dead = true
	for _, connection in ipairs(record.connections) do
		connection:Disconnect()
	end

	for _, connection in ipairs(record.folderConnections) do
		connection:Disconnect()
	end

	destroyFollowers(record)
	records[player] = nil
end

function Followers.Start()
	if started then
		return
	end
	started = true
	visualFolder = Instance.new("Folder")
	visualFolder.Name = "LocalLobbyFollowers"
	visualFolder.Parent = workspace
	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(unwatchPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		watchPlayer(player)
	end

	local HARD_TELEPORT_DISTANCE = 50

	-- Driven by Heartbeat (fixed ~60Hz simulation rate) instead of
	-- BindToRenderStep (which fires once per rendered frame -- at very high
	-- client frame rates like 240fps, dt becomes tiny, so each per-frame
	-- lerp step becomes a sub-float-precision nudge against large world
	-- coordinates, causing visible shimmer/jitter that scales with FPS).
	-- Heartbeat keeps the step size consistent regardless of render rate.
	RunService.Heartbeat:Connect(function(dt)
		local step = math.min(dt, 0.1)
		local alpha = 1 - math.exp(-step * 12)
		local facingAlpha = 1 - math.exp(-step * 10)
		local posAlpha = 1 - math.exp(-step * 5)
		local ignore = { visualFolder }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end

		local raycastParams = RaycastParams.new()
		raycastParams.FilterType = Enum.RaycastFilterType.Exclude
		raycastParams.FilterDescendantsInstances = ignore
		raycastParams.RespectCanCollide = true
		for player, record in pairs(records) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local count = #record.followers
				local rootFrame = root:GetRenderCFrame()
				local rawPosition = rootFrame.Position

				if not record.smoothPosition then
					record.smoothPosition = rawPosition
				else
					record.smoothPosition = record.smoothPosition:Lerp(rawPosition, posAlpha)
				end
				local position = record.smoothPosition

				local look = Vector3.new(rootFrame.LookVector.X, 0, rootFrame.LookVector.Z)
				if look.Magnitude < 0.001 then
					look = Vector3.new(0, 0, -1)
				else
					look = look.Unit
				end

				local facing = CFrame.lookAt(Vector3.zero, look)
				local teleported = record.lastPosition == nil
				if not record.facing or teleported then
					record.facing = facing
				else
					record.facing = record.facing:Lerp(facing, facingAlpha)
				end

				local filteredVelocity = Vector3.zero
				if record.lastPosition and step > 0 then
					local delta = (position - record.lastPosition) / step
					local rawSpeed = Vector3.new(delta.X, 0, delta.Z)
					if record.smoothVelocity then
						filteredVelocity = record.smoothVelocity:Lerp(rawSpeed, posAlpha)
					else
						filteredVelocity = rawSpeed
					end
				end
				record.smoothVelocity = filteredVelocity
				record.lastPosition = position

				local horizontal = Vector3.new(filteredVelocity.X, 0, filteredVelocity.Z)
				if record.moving then
					record.moving = horizontal.Magnitude > 0.6
				else
					record.moving = horizontal.Magnitude > 1.6
				end
				local moving = record.moving
				for index, follower in ipairs(record.followers) do
					local maxAngle = math.rad(math.min(70, 20 + (count - 1) * 12.5))
					local theta = count > 1
							and (-maxAngle + (index - 1) * 2 * maxAngle / (count - 1))
						or 0
					local radius = 3.7
					local offsetX = math.sin(theta) * radius
					local offsetZ = math.cos(theta) * radius

					local slot = CFrame.new(position)
						* record.facing
						* CFrame.new(offsetX, 0, offsetZ)
					local hit = workspace:Raycast(
						slot.Position + Vector3.new(0, 4, 0),
						Vector3.new(0, -100, 0),
						raycastParams
					)
					local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
					local groundY = hit and hit.Position.Y
						or (position.Y - root.Size.Y / 2 - (humanoid and humanoid.HipHeight or 2))
					local rotation = slot - slot.Position
					local box = rotation * follower.BoxInPivot
					local size = follower.BoxSize
					local halfHeight = (
						math.abs(box.RightVector.Y) * size.X
						+ math.abs(box.UpVector.Y) * size.Y
						+ math.abs(box.LookVector.Y) * size.Z
					) / 2
					local pivotHeight = halfHeight - box.Position.Y
					local target = CFrame.new(
						slot.Position.X,
						groundY + pivotHeight + 0.03,
						slot.Position.Z
					) * rotation
					local current = follower.Transform
					if
						not current
						or teleported
					then
						follower.Transform = target
					else
						follower.Transform = current:Lerp(target, alpha)
					end
					follower.Model:PivotTo(follower.Transform)

					if follower.Moving ~= moving then
						follower.Moving = moving
						if moving then
							if follower.Idle then
								follower.Idle:Stop(0.2)
							end

							if follower.Walk then
								follower.Walk:Play(0.2)
							end
						else
							if follower.Walk then
								follower.Walk:Stop(0.2)
							end

							if follower.Idle then
								follower.Idle:Play(0.2)
							end
						end
					end
				end
			end
		end
	end)
end

return Followers
