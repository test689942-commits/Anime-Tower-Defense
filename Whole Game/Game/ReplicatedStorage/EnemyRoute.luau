
--// Variables \\--

local PATH_HEIGHT = 0.33

local SAMPLE_SPACING = 0.25

local SMOOTH_RADIUS = 4
local SMOOTH_PASSES = 2

local LOOK_DISTANCE = 2

local EnemyRoute = {}

--// Get Corners \\--

local CURVE_STEPS = 16

local function flatten(vector)
	return Vector3.new(vector.X, 0, vector.Z)
end

local function crossFlat(first, second)
	return first.X * second.Z - first.Z * second.X
end

local function getHandles(start, startDirection, finish, finishDirection)
	local offset = finish - start
	local turn = crossFlat(startDirection, finishDirection)

	if math.abs(turn) > 0.05 then
		local startReach = crossFlat(offset, finishDirection) / turn
		local finishReach = -crossFlat(offset, startDirection) / turn

		if startReach > 0 and finishReach > 0 then
			return
				start + startDirection * startReach * 0.6,
				finish - finishDirection * finishReach * 0.6
		end
	end

	local reach = offset.Magnitude * 0.4

	return
		start + startDirection * reach,
		finish - finishDirection * reach
end

local function readWaypoint(waypoints, index, takeOtherSide)
	local part = waypoints[tostring(index)]

	if takeOtherSide then
		part = waypoints:FindFirstChild(index .. "b") or part
	end

	local position = Vector3.new(part.Position.X, PATH_HEIGHT, part.Position.Z)
	local direction = flatten(part.CFrame.LookVector).Unit

	return position, direction
end

local function addCurve(corners, startDirection, finish, finishDirection)
	local start = corners[#corners]
	local chord = (finish - start).Unit

	if startDirection:Dot(chord) > 0.999 and finishDirection:Dot(chord) > 0.999 then
		table.insert(corners, finish)
		return
	end

	local startHandle, finishHandle = getHandles(start, startDirection, finish, finishDirection)

	for step = 1, CURVE_STEPS do
		local alpha = step / CURVE_STEPS
		local first = start:Lerp(startHandle, alpha)
		local middle = startHandle:Lerp(finishHandle, alpha)
		local last = finishHandle:Lerp(finish, alpha)

		table.insert(
			corners,
			first:Lerp(middle, alpha):Lerp(middle:Lerp(last, alpha), alpha)
		)
	end
end

local function findJoinIndex(mainWaypoints, position)
	local joinIndex = 2
	local closest = math.huge
	local index = 2

	while mainWaypoints:FindFirstChild(tostring(index)) do
		local start = readWaypoint(mainWaypoints, index - 1)
		local finish = readWaypoint(mainWaypoints, index)
		local segment = finish - start
		local alpha = math.clamp((position - start):Dot(segment) / segment:Dot(segment), 0, 1)
		local distance = (position - start:Lerp(finish, alpha)).Magnitude

		if distance < closest then
			closest = distance
			joinIndex = index
		end

		index += 1
	end

	return joinIndex
end

local function followWaypoints(corners, startDirection, waypoints, firstIndex, takeOtherSide)
	local index = firstIndex

	while waypoints:FindFirstChild(tostring(index)) do
		local finish, finishDirection = readWaypoint(waypoints, index, takeOtherSide)

		addCurve(corners, startDirection, finish, finishDirection)

		startDirection = finishDirection
		index += 1
	end

	return startDirection
end

function EnemyRoute.GetCorners(waypoints, takeOtherSide, mainWaypoints)
	local start, startDirection = readWaypoint(waypoints, 1, takeOtherSide)
	local corners = { start }

	local direction = followWaypoints(corners, startDirection, waypoints, 2, takeOtherSide)

	if mainWaypoints then
		local joinIndex = findJoinIndex(mainWaypoints, corners[#corners])

		followWaypoints(corners, direction, mainWaypoints, joinIndex)
	end

	return corners
end

--// Resample Route \\--

local function resample(corners)
	local samples = { corners[1] }

	for index = 1, #corners - 1 do
		local start = corners[index]
		local finish = corners[index + 1]

		local distance = (finish - start).Magnitude

		local count = math.max(
			1,
			math.ceil(distance / SAMPLE_SPACING)
		)

		for step = 1, count do
			table.insert(
				samples,
				start:Lerp(finish, step / count)
			)
		end
	end

	return samples
end

--// Smooth Route \\--

local function smooth(samples)
	local smoothed = {}

	for index = 1, #samples do
		local radius = math.min(
			SMOOTH_RADIUS,
			index - 1,
			#samples - index
		)

		local total = Vector3.zero

		for neighbor = index - radius, index + radius do
			total += samples[neighbor]
		end

		smoothed[index] = total / (radius * 2 + 1)
	end

	return smoothed
end

--// Get Position \\--

local function getPosition(route, distance)
	local clamped = math.clamp(
		distance,
		0,
		route.Length
	)

	local low = 1
	local high = #route.Points

	while high - low > 1 do
		local middle = (low + high) // 2

		if route.Distances[middle] <= clamped then
			low = middle
		else
			high = middle
		end
	end

	local span =
		route.Distances[high] - route.Distances[low]

	local alpha = 0

	if span > 0 then
		alpha = (
			clamped - route.Distances[low]
		) / span
	end

	return route.Points[low]:Lerp(
		route.Points[high],
		alpha
	)
end

--// Build Route \\--

function EnemyRoute.Build(corners)
	assert(
		#corners >= 2,
		"EnemyRoute needs at least two route corners"
	)

	local points = resample(corners)

	for _ = 1, SMOOTH_PASSES do
		points = smooth(points)
	end

	local distances = { 0 }

	for index = 2, #points do
		distances[index] =
			distances[index - 1]
			+ (points[index] - points[index - 1]).Magnitude
	end

	return {
		Points = points,
		Distances = distances,
		Length = distances[#distances],
	}
end

--// Get CFrame \\--

function EnemyRoute.GetCFrame(route, distance, rootHeight)
	local clampedDistance = math.clamp(
		distance,
		0,
		route.Length
	)

	local position = getPosition(
		route,
		clampedDistance
	)

	local behind = getPosition(
		route,
		math.max(0, clampedDistance - LOOK_DISTANCE)
	)

	local ahead = getPosition(
		route,
		math.min(route.Length, clampedDistance + LOOK_DISTANCE)
	)

	local direction = ahead - behind

	if direction.Magnitude < 0.001 then
		direction = Vector3.zAxis
	end

	local height = Vector3.yAxis * rootHeight

	local finalPosition = position + height

	return CFrame.lookAt(
		finalPosition,
		finalPosition + direction.Unit
	)
end

--// Get Offset CFrame \\--

function EnemyRoute.GetOffsetCFrame(
	route,
	distance,
	rootHeight,
	lateralOffset
)
	local cframe = EnemyRoute.GetCFrame(
		route,
		distance,
		rootHeight
	)

	if lateralOffset and lateralOffset ~= 0 then
		cframe += cframe.RightVector * lateralOffset
	end

	return cframe
end

return EnemyRoute
