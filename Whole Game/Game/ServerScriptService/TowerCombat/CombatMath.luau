--// Geometry \\--

local CombatMath = {}

local function distanceSquared(first, second)
	local x = first.X - second.X
	local z = first.Z - second.Z
	return x * x + z * z
end

function CombatMath.InRange(origin, point, range)
	return distanceSquared(origin, point) <= range * range
end

function CombatMath.Contains(shape, origin, target, point, range, width, radius, coneCosine)
	if shape == "Circle" then
		return distanceSquared(target, point) <= radius * radius
	end
	if shape == "FullAoE" then
		return CombatMath.InRange(origin, point, range)
	end
	if shape ~= "Line" and shape ~= "Cone" then
		return false
	end
	local tx, tz = target.X - origin.X, target.Z - origin.Z
	local length = math.sqrt(tx * tx + tz * tz)
	if length < 0.001 then
		return distanceSquared(origin, point) <= width * width / 4
	end
	local dx, dz = tx / length, tz / length
	local px, pz = point.X - origin.X, point.Z - origin.Z
	local forward = px * dx + pz * dz
	if forward < 0 or forward > range then
		return false
	end
	if shape == "Line" then
		local across = math.abs(px * dz - pz * dx)
		return across <= width / 2
	end
	if shape == "Cone" then
		local distance = math.sqrt(px * px + pz * pz)
		return distance <= range and (distance < 0.001 or forward / distance >= coneCosine)
	end
	return false
end

function CombatMath.SweptHit(startPoint, endPoint, enemyStart, enemyEnd, radius)
	local x = startPoint.X - enemyStart.X
	local z = startPoint.Z - enemyStart.Z
	local dx = (endPoint.X - startPoint.X) - (enemyEnd.X - enemyStart.X)
	local dz = (endPoint.Z - startPoint.Z) - (enemyEnd.Z - enemyStart.Z)
	local lengthSquared = dx * dx + dz * dz
	local time = 0
	if lengthSquared > 0 then
		time = math.clamp(-(x * dx + z * dz) / lengthSquared, 0, 1)
	end
	local closestX = x + dx * time
	local closestZ = z + dz * time
	return closestX * closestX + closestZ * closestZ <= radius * radius
end

return CombatMath
