--// Geometry \\--

local Workspace = game:GetService("Workspace")
local PhysicsService = game:GetService("PhysicsService")
local PlacementGeometry = {}
local probe

local function projectedHalfSize(frame, size)
	return
		(math.abs(frame.RightVector.X) * size.X + math.abs(frame.UpVector.X) * size.Y + math.abs(frame.LookVector.X) * size.Z) / 2,
		(math.abs(frame.RightVector.Z) * size.X + math.abs(frame.UpVector.Z) * size.Y + math.abs(frame.LookVector.Z) * size.Z) / 2
end

local function overlapsRectangle(x, z, halfX, halfZ, radius)
	local dx = math.max(math.abs(x) - halfX, 0)
	local dz = math.max(math.abs(z) - halfZ, 0)
	return dx * dx + dz * dz <= radius * radius
end

local function overlapsPart(part, point, radius)
	local frame, size = part.CFrame, part.Size
	if frame.RightVector.Y == 0 and frame.LookVector.Y == 0 then
		local relative = frame:PointToObjectSpace(point)
		return overlapsRectangle(relative.X, relative.Z, size.X / 2, size.Z / 2, radius)
	end
	local halfX, halfZ = projectedHalfSize(frame, size)
	return overlapsRectangle(point.X - part.Position.X, point.Z - part.Position.Z, halfX, halfZ, radius)
end

--// Ground \\--

function PlacementGeometry.FindBaseplate(world)
	local found
	for _, item in ipairs(world:GetDescendants()) do
		if item:IsA("BasePart") and item.Name == "Baseplate" then
			if found then
				return nil
			end
			found = item
		end
	end
	return found
end

function PlacementGeometry.InsideGround(ground, point, radius)
	local localPoint = ground.CFrame:PointToObjectSpace(point)
	return math.abs(localPoint.X) + radius <= ground.Size.X / 2
		and math.abs(localPoint.Z) + radius <= ground.Size.Z / 2
end

local function getProbe()
	if probe and probe.Parent == Workspace then
		return probe
	end
	probe = Instance.new("Part")
	probe.Name = "TowerPlacementProbe"
	probe.Anchored = true
	probe.Transparency = 1
	probe.CanCollide = false
	probe.CanTouch = false
	probe.CanQuery = false
	probe.CastShadow = false
	probe.Parent = Workspace
	return probe
end

local function queryable(part)
	if not part.CanQuery then
		return false
	end
	local ok, collidable = pcall(PhysicsService.CollisionGroupsAreCollidable, PhysicsService, "Default", part.CollisionGroup)
	return ok and collidable
end

local function verticalExtent(part)
	local frame, size = part.CFrame, part.Size
	return (math.abs(frame.RightVector.Y) * size.X
		+ math.abs(frame.UpVector.Y) * size.Y
		+ math.abs(frame.LookVector.Y) * size.Z) / 2
end

function PlacementGeometry.PathBlocked(path, point, radius)
	local parts = path:GetDescendants()
	if path:IsA("BasePart") then
		table.insert(parts, path)
	end
	local count, candidates = 0, {}
	local lowest, highest = point.Y, point.Y
	for _, part in ipairs(parts) do
		if part:IsA("BasePart") then
			count += 1
			if overlapsPart(part, point, radius) then
				if not queryable(part) then
					return true, part
				end
				table.insert(candidates, part)
				local halfY = verticalExtent(part)
				lowest = math.min(lowest, part.Position.Y - halfY)
				highest = math.max(highest, part.Position.Y + halfY)
			end
		end
	end
	if count == 0 then
		return true, nil
	end
	if #candidates == 0 then
		return false, nil
	end
	local height = math.max(highest - lowest + 0.2, 0.2)
	if height > 2048 then
		return true, candidates[1]
	end
	local success, hits = pcall(function()
		local part = getProbe()
		part.Size = Vector3.new(math.max(radius * 2, 0.1), height, math.max(radius * 2, 0.1))
		part.CFrame = CFrame.new(point.X, (lowest + highest) / 2, point.Z)
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = candidates
		params.CollisionGroup = "Default"
		params.RespectCanCollide = false
		params.MaxParts = 1
		return Workspace:GetPartsInPart(part, params)
	end)
	if not success then
		return true, candidates[1]
	end
	return #hits > 0, hits[1]
end

--// Model Footprint \\--

local function footBottom(part)
	local frame, size = part.CFrame, part.Size
	local halfHeight = (math.abs(frame.RightVector.Y) * size.X
		+ math.abs(frame.UpVector.Y) * size.Y
		+ math.abs(frame.LookVector.Y) * size.Z) / 2
	return part.Position.Y - halfHeight
end

function PlacementGeometry.ModelFootprint(model)
	local bounds, size = model:GetBoundingBox()
	local left = model:FindFirstChild("LeftFoot", true) or model:FindFirstChild("Left Leg", true)
	local right = model:FindFirstChild("RightFoot", true) or model:FindFirstChild("Right Leg", true)
	if left and not left:IsA("BasePart") then left = nil end
	if right and not right:IsA("BasePart") then right = nil end
	local x, y, z
	if left and right then
		x = (left.Position.X + right.Position.X) / 2
		y = math.min(footBottom(left), footBottom(right))
		z = (left.Position.Z + right.Position.Z) / 2
	elseif left or right then
		local foot = left or right
		x, y, z = foot.Position.X, footBottom(foot), foot.Position.Z
	else
		local halfY = (math.abs(bounds.RightVector.Y) * size.X
			+ math.abs(bounds.UpVector.Y) * size.Y
			+ math.abs(bounds.LookVector.Y) * size.Z) / 2
		x, y, z = bounds.Position.X, bounds.Position.Y - halfY, bounds.Position.Z
	end
	local halfX, halfZ = projectedHalfSize(bounds, size)
	local dx, dz = bounds.Position.X - x, bounds.Position.Z - z
	local radius = math.sqrt(halfX * halfX + halfZ * halfZ) + math.sqrt(dx * dx + dz * dz)
	return Vector3.new(x, y, z), radius
end

return PlacementGeometry
