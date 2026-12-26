--// Star Trail | @SonarHEXAGON

-- A low-poly star template keeps the pooled trail effect lightweight, especially on mobile.
-- This module creates and manages short-lived stars and the beams that connect them.

--// Services

local runService = game:GetService("RunService")
local workspaceService = game:GetService("Workspace")

--// Variables

local moduleScript = script

local random = Random.new()

--// Constants

local starTemplate = moduleScript.Parent.Parent:WaitForChild("Assets"):FindFirstChild("TrailStar")
assert(starTemplate, "StarFX.Assets is missing TrailStar; rename the trail template to TrailStar.")

-- Distance thresholds and resource limits for all active trails.
local CONFIG = {
	FullDistance = 600, -- Keep full effect detail within this distance.
	ReducedDistance = 900, -- Reduce detail beyond this distance.
	PauseDistance = 2000, -- Pause spawning beyond this distance.
	DistanceHysteresis = 8, -- Prevent rapid detail changes near a threshold.

	ReviewInterval = 0.7, -- Seconds between distance checks.
	MaximumStarsPerTrail = 64, -- Maximum active and pooled stars per trail.
	MaximumAllocatedStars = 384, -- Global cap on allocated stars.
	MaximumSpawnsPerFrame = 12, -- Limit how many stars can be created in one frame.

	PoolTrimDelay = 2, -- Seconds before trimming a paused trail's pool.
	PausedPoolSize = 2, -- Number of stars to keep while paused.

	GradientSteps = 24, -- Number of samples used to approximate a color gradient.
	GradientCacheSize = 96, -- Maximum number of cached gradient colors.

	TeleportDistance = 2000, -- Clear active stars after a larger target movement.
	BendStrength = 0.25, -- Controls the curve of connecting beams.
	SpinSpeed = 0, -- Rotation speed for trail stars.
}

local detailLevels = {
	[1] = {
		UpdateInterval = 1 / 12,
		SpawnMultiplier = 4,
		ColorInterval = math.huge,
		ParticleScale = 0,
		Segments = 1,
	},

	[2] = {
		UpdateInterval = 1 / 30,
		SpawnMultiplier = 2,
		ColorInterval = 1 / 6,
		ParticleScale = 0.35,
		Segments = 2,
	},

	[3] = {
		UpdateInterval = 1 / 60,
		SpawnMultiplier = 1,
		ColorInterval = 1 / 12,
		ParticleScale = 1,
		Segments = 8,
	},
}

local trails = {}

local clock = 0
local allocatedStarCount = 0
local schedulerIndex = 1

local heartbeatConnection: RBXScriptConnection?

--// Types

type OffsetRange = {
	Minimum: number,
	Maximum: number,
}

type EmitterData = {
	Object: ParticleEmitter,
	Enabled: boolean,
	Rate: number,
}

type BeamData = {
	Object: Beam,
	Brightness: number,
	Segments: number,
}

type StarEntry = {
	Part: BasePart,
	Core: Attachment,
	Emitters: { EmitterData },
	Beams: { BeamData },
	BirthTime: number,
	Origin: Vector3,
	Destination: Vector3,
	Bend: Vector3,
	Spin: Vector3,
	Phase: number,
	Previous: StarEntry?,
	Next: StarEntry?,
	BeamActive: boolean,
	ParticlesLive: boolean,
	ColorBucket: number,
	BeamColorKey: number,
}

type TrailState = {
	Target: BasePart | Attachment,
	Size: Vector3,
	BeamWidth: number,
	Color: ColorSequence,
	InitialBeamColor: ColorSequence,
	ColorKeypoints: { ColorSequenceKeypoint },
	ColorPalette: { Color3 },
	HasGradient: boolean,
	Transparency: number,
	Lifetime: number,
	BeamDuration: number,
	FadeDuration: number,
	SpawnInterval: number,
	MinimumOffset: number,
	MaximumOffset: number,
	MaximumStars: number,
	AllocatedCount: number,
	ActiveStars: { StarEntry },
	Pool: { StarEntry },
	PreviousStar: StarEntry?,
	LastCenter: Vector3?,
	Container: Model?,
	ContainerSignal: RBXScriptConnection?,
	DistanceLevel: number?,
	Level: number,
	NextReview: number,
	NextUpdate: number,
	NextSpawn: number,
	NextColor: number,
	PauseTime: number,
	Phase: number,
	Stopping: boolean,
	Cleaned: boolean,
	GradientCache: { [number]: ColorSequence },
	GradientKeys: { number },
	GradientCursor: number,
}

--// Functions

local function isPositiveNumber(value: any): boolean
	return typeof(value) == "number" and value == value and value > 0 and value < math.huge
end

local function scaleNumberSequence(sequence: NumberSequence, factor: number): NumberSequence
	local keypoints = table.create(#sequence.Keypoints)

	for index, keypoint in sequence.Keypoints do
		keypoints[index] =
			NumberSequenceKeypoint.new(keypoint.Time, keypoint.Value * factor, keypoint.Envelope * factor)
	end
	return NumberSequence.new(keypoints)
end

local function sampleColor(keypoints: { ColorSequenceKeypoint }, alpha: number): Color3
	if alpha <= 0 then
		return keypoints[1].Value
	end
	for index = 2, #keypoints do
		local previous = keypoints[index - 1]
		local current = keypoints[index]

		if alpha <= current.Time then
			return previous.Value:Lerp(
				current.Value,
				(alpha - previous.Time) / (current.Time - previous.Time)
			)
		end
	end
	return keypoints[#keypoints].Value
end

local function getTargetPosition(target: BasePart | Attachment): Vector3
	return target:IsA("Attachment") and target.WorldPosition or target.Position
end

local function getDistanceLevel(distanceSquared: number, previous: number?): number
	local level

	if distanceSquared <= CONFIG.FullDistance ^ 2 then
		level = 3
	elseif distanceSquared <= CONFIG.ReducedDistance ^ 2 then
		level = 2
	elseif distanceSquared <= CONFIG.PauseDistance ^ 2 then
		level = 1
	else
		level = 0
	end

	if previous == nil or level == previous then
		return level
	end

	local boundaryLevel = math.max(level, previous)
	local boundary

	if boundaryLevel == 3 then
		boundary = CONFIG.FullDistance
	elseif boundaryLevel == 2 then
		boundary = CONFIG.ReducedDistance
	else
		boundary = CONFIG.PauseDistance
	end

	if level > previous and distanceSquared > (boundary - CONFIG.DistanceHysteresis) ^ 2 then
		return previous
	end
	if level < previous and distanceSquared < (boundary + CONFIG.DistanceHysteresis) ^ 2 then
		return previous
	end

	return level
end

local function disableBeams(entry: StarEntry): ()
	entry.BeamActive = false

	for _, data in entry.Beams do
		data.Object.Enabled = false
		data.Object.Attachment1 = nil
	end
end

local function releaseStar(state: TrailState, entry: StarEntry, recycle: boolean): ()
	local previous = entry.Previous
	local nextStar = entry.Next
	if nextStar and nextStar.Previous == entry then
		nextStar.Previous = nil
		disableBeams(nextStar)
	end

	if previous and previous.Next == entry then
		previous.Next = nil
	end
	if state.PreviousStar == entry then
		state.PreviousStar = nil
	end

	entry.Previous = nil
	entry.Next = nil
	entry.ParticlesLive = false
	disableBeams(entry)
	for _, data in entry.Emitters do
		data.Object.Enabled = false
		data.Object:Clear()
	end

	if recycle then
		entry.Part.Transparency = 1
		entry.Part.Parent = nil
		table.insert(state.Pool, entry)
	else
		entry.Part:Destroy()
		state.AllocatedCount -= 1
		allocatedStarCount -= 1
	end
end

local function clearActiveStars(state: TrailState): ()
	for _, entry in state.ActiveStars do
		releaseStar(state, entry, true)
	end

	table.clear(state.ActiveStars)
	state.PreviousStar = nil
end

local function cleanUpTrail(state: TrailState, destroyContainer: boolean?): ()
	if state.Cleaned then
		return
	end

	state.Cleaned = true
	state.Stopping = true
	if state.ContainerSignal then
		state.ContainerSignal:Disconnect()
		state.ContainerSignal = nil
	end
	for _, entry in state.ActiveStars do
		entry.Part:Destroy()
	end
	for _, entry in state.Pool do
		entry.Part:Destroy()
	end
	allocatedStarCount -= state.AllocatedCount
	state.AllocatedCount = 0
	state.PreviousStar = nil
	table.clear(state.ActiveStars)
	table.clear(state.Pool)
	table.clear(state.GradientCache)
	table.clear(state.GradientKeys)

	if destroyContainer ~= false and state.Container then
		state.Container:Destroy()
	end
	state.Container = nil
end

local function applyDetailLevel(state: TrailState, entry: StarEntry): ()
	local detail = detailLevels[state.Level]
	for _, data in entry.Emitters do
		data.Object.Rate = data.Rate * detail.ParticleScale
		data.Object.Enabled = data.Enabled and entry.ParticlesLive and detail.ParticleScale > 0

		if detail.ParticleScale == 0 then
			data.Object:Clear()
		end
	end

	for _, data in entry.Beams do
		data.Object.Segments = math.max(
			1,
			math.min(data.Segments, detail.Segments),
			state.Level == 3 and #state.ColorKeypoints - 1 or 1
		)

		if state.Level == 1 then
			data.Object.Color = state.InitialBeamColor
		end
	end
	entry.BeamColorKey = -1
end

local function reviewTrail(state: TrailState, cameraPosition: Vector3?): ()
	state.NextReview = clock + CONFIG.ReviewInterval

	if not state.Target:IsDescendantOf(workspaceService) then
		state.Stopping = true
		state.Level = math.max(0, state.Level)
		return
	end
	local center = getTargetPosition(state.Target)
	local offset = cameraPosition and center - cameraPosition
	local level = offset and getDistanceLevel(offset:Dot(offset), state.DistanceLevel) or 0

	state.DistanceLevel = level
	if state.LastCenter and (center - state.LastCenter).Magnitude > CONFIG.TeleportDistance then
		clearActiveStars(state)
	end

	state.LastCenter = center

	if level == state.Level then
		return
	end
	state.Level = level
	state.NextSpawn = clock
	state.NextUpdate = clock
	state.NextColor = clock
	if level == 0 then
		clearActiveStars(state)
		state.PauseTime = clock
	else
		for _, entry in state.ActiveStars do
			applyDetailLevel(state, entry)
		end
	end
end

local function createStarEntry(state: TrailState): StarEntry
	local starPart = starTemplate:Clone()
	starPart.Anchored = true
	starPart.CanCollide = false
	starPart.CanTouch = false
	starPart.CanQuery = false
	starPart.CastShadow = false
	starPart.Size = state.Size

	local coreAttachment: Attachment = starPart:FindFirstChild("Core")
		or starPart:FindFirstChild("Core_1")

	if not coreAttachment or not coreAttachment:IsA("Attachment") then
		coreAttachment = Instance.new("Attachment")
		coreAttachment.Name = "Core_1"
		coreAttachment.Parent = starPart
	end

	local emitters, beams = {}, {}
	for _, emitter in starPart:QueryDescendants("ParticleEmitter") do
		table.insert(emitters, { Object = emitter, Enabled = emitter.Enabled, Rate = emitter.Rate })

		if emitter.Name ~= "Glare" then
			local factor = state.Size.X
			emitter.Color = state.Color
			emitter.Size = scaleNumberSequence(emitter.Size, factor)
			emitter.Speed = NumberRange.new(emitter.Speed.Min * factor, emitter.Speed.Max * factor)
			emitter.Acceleration *= factor
		end

		emitter.Enabled = false
		emitter:Clear()
	end

	for _, beam in starPart:QueryDescendants("Beam") do
		table.insert(
			beams,
			{ Object = beam, Brightness = beam.Brightness * 0.5, Segments = beam.Segments }
		)

		beam.Enabled = false
		beam.Attachment0 = coreAttachment
		beam.Attachment1 = nil
		beam.Color = state.InitialBeamColor
	end
	state.AllocatedCount += 1
	allocatedStarCount += 1

	return {
		Part = starPart,
		Core = coreAttachment,
		Emitters = emitters,
		Beams = beams,
		BirthTime = 0,
		Origin = Vector3.new(),
		Destination = Vector3.new(),
		Bend = Vector3.new(),
		Spin = Vector3.new(),
		Phase = 0,
		Previous = nil,
		Next = nil,
		BeamActive = false,
		ParticlesLive = false,
		ColorBucket = -1,
		BeamColorKey = -1,
	}
end

local function acquireStar(state: TrailState): boolean
	local entry = table.remove(state.Pool)

	if not entry then
		if
			state.AllocatedCount >= state.MaximumStars
			or allocatedStarCount >= CONFIG.MaximumAllocatedStars
		then
			return false
		end
		entry = createStarEntry(state)
	end

	if not state.Container then
		local container = Instance.new("Model")
		container.Name = "Constellation_Container"
		container.Parent = workspaceService:FindFirstChild("VFX") or workspaceService
		state.Container = container
		state.ContainerSignal = container.Destroying:Connect(function()
			cleanUpTrail(state, false)
		end)
	end
	local center = getTargetPosition(state.Target)
	local radius = random:NextNumber(state.MinimumOffset, state.MaximumOffset)

	state.Phase += random:NextNumber(0.8, 1.6)

	local direction = (Vector3.new(
		math.cos(state.Phase),
		math.sin(state.Phase * 0.7) * 0.6,
		math.sin(state.Phase)
	) + random:NextUnitVector() * 0.4).Unit
	entry.BirthTime = clock
	entry.Origin = center
	entry.Destination = center + direction * radius
	entry.Bend = random:NextUnitVector() * radius * CONFIG.BendStrength
	entry.Spin = random:NextUnitVector() * CONFIG.SpinSpeed
	entry.Phase = state.Phase
	entry.ParticlesLive = true
	entry.ColorBucket = 0
	entry.BeamColorKey = -1
	entry.Previous = nil
	entry.Next = nil

	entry.Part.CFrame = CFrame.new(center)
	entry.Part.Size = state.Size
	entry.Part.Transparency = state.Transparency
	entry.Part.Color = state.ColorPalette[1]
	for _, data in entry.Beams do
		data.Object.Attachment0 = entry.Core
		data.Object.Attachment1 = nil
		data.Object.Enabled = false
		data.Object.Width0 = state.BeamWidth
		data.Object.Width1 = state.BeamWidth
		data.Object.Brightness = data.Brightness
		data.Object.Color = state.InitialBeamColor
	end
	entry.Part.Parent = state.Container
	local previous = state.PreviousStar

	if
		previous
		and previous.Part.Parent == state.Container
		and (previous.Origin - center).Magnitude <= math.max(40, state.MaximumOffset * 4)
	then
		entry.Previous = previous
		previous.Next = entry
		entry.BeamActive = true

		for _, data in entry.Beams do
			data.Object.Attachment1 = previous.Core
			data.Object.Enabled = true
		end
	end
	applyDetailLevel(state, entry)
	table.insert(state.ActiveStars, entry)
	state.PreviousStar = entry

	return true
end

local function buildBeamColor(
	state: TrailState,
	startBucket: number,
	endBucket: number
): (ColorSequence, number)
	local bucketCount = CONFIG.GradientSteps + 1
	local cacheKey = state.Level * bucketCount ^ 2 + startBucket * bucketCount + endBucket
	local cached = state.GradientCache[cacheKey]
	if cached then
		return cached, cacheKey
	end
	local startAlpha = startBucket / CONFIG.GradientSteps
	local endAlpha = endBucket / CONFIG.GradientSteps
	local keypoints = { ColorSequenceKeypoint.new(0, state.ColorPalette[startBucket + 1]) }

	if state.Level == 3 and endAlpha > startAlpha then
		for _, keypoint in state.ColorKeypoints do
			if keypoint.Time > startAlpha and keypoint.Time < endAlpha then
				table.insert(
					keypoints,
					ColorSequenceKeypoint.new(
						(keypoint.Time - startAlpha) / (endAlpha - startAlpha),
						keypoint.Value
					)
				)
			end
		end
	end

	table.insert(keypoints, ColorSequenceKeypoint.new(1, state.ColorPalette[endBucket + 1]))
	local color = ColorSequence.new(keypoints)
	local previousKey = state.GradientKeys[state.GradientCursor]

	if previousKey then
		state.GradientCache[previousKey] = nil
	end
	state.GradientKeys[state.GradientCursor] = cacheKey
	state.GradientCursor = state.GradientCursor % CONFIG.GradientCacheSize + 1
	state.GradientCache[cacheKey] = color
	return color, cacheKey
end

local function updateStar(state: TrailState, entry: StarEntry, refreshColor: boolean): ()
	local age = clock - entry.BirthTime
	local alpha = math.clamp(age / state.Lifetime, 0, 1)

	local expansion = 1 - (1 - alpha) ^ 3
	local sway = math.sin(math.pi * alpha)
	local position = entry.Origin:Lerp(entry.Destination, expansion)
		+ entry.Bend * sway
		+ Vector3.new(0, math.sin(entry.Phase + age * 3) * state.MaximumOffset * 0.1 * sway, 0)
	local rotation = entry.Spin * age
	entry.Part.CFrame = CFrame.new(position) * CFrame.Angles(rotation.X, rotation.Y, rotation.Z)
	if refreshColor and state.HasGradient then
		local bucket = math.floor(alpha * CONFIG.GradientSteps)
		if entry.ColorBucket ~= bucket then
			entry.ColorBucket = bucket
			entry.Part.Color = state.ColorPalette[bucket + 1]
		end
	end
	if entry.ParticlesLive and age >= state.Lifetime * 0.5 then
		entry.ParticlesLive = false

		for _, data in entry.Emitters do
			data.Object.Enabled = false
		end
	end

	if age >= state.Lifetime - state.FadeDuration then
		local fade = math.clamp((age - state.Lifetime + state.FadeDuration) / state.FadeDuration, 0, 1)
		fade = fade * fade * (3 - 2 * fade)
		entry.Part.Size = state.Size * math.max(1 - fade, 0.01)
		entry.Part.Transparency = state.Transparency + (1 - state.Transparency) * fade
	end

	if entry.BeamActive then
		local beamAlpha = math.clamp(age / state.BeamDuration, 0, 1)
		local strength = 1 - beamAlpha * beamAlpha * (3 - 2 * beamAlpha)

		for _, data in entry.Beams do
			data.Object.Brightness = data.Brightness * strength
			data.Object.Width0 = state.BeamWidth * strength
			data.Object.Width1 = state.BeamWidth * strength
		end

		if beamAlpha >= 1 then
			disableBeams(entry)
		end
	end
end

local function updateTrail(state: TrailState): ()
	local detail = detailLevels[state.Level]
	local refreshColor = clock >= state.NextColor
	state.NextUpdate = math.max(state.NextUpdate + detail.UpdateInterval, clock)
	if refreshColor then
		state.NextColor = math.max(state.NextColor + detail.ColorInterval, clock)
	end

	for index = #state.ActiveStars, 1, -1 do
		local entry = state.ActiveStars[index]

		if clock - entry.BirthTime >= state.Lifetime or entry.Part.Parent ~= state.Container then
			releaseStar(state, entry, entry.Part.Parent == state.Container)
			local lastIndex = #state.ActiveStars
			state.ActiveStars[index] = state.ActiveStars[lastIndex]
			state.ActiveStars[lastIndex] = nil
		else
			updateStar(state, entry, refreshColor)
		end
	end
	if refreshColor and state.HasGradient and state.Level > 1 then
		for _, entry in state.ActiveStars do
			local previous = entry.Previous
			if entry.BeamActive and previous then
				local color, cacheKey = buildBeamColor(state, entry.ColorBucket, previous.ColorBucket)
				if cacheKey ~= entry.BeamColorKey then
					entry.BeamColorKey = cacheKey
					for _, data in entry.Beams do
						data.Object.Color = color
					end
				end
			end
		end
	end

	if state.Stopping and #state.ActiveStars == 0 then
		cleanUpTrail(state)
	end
end

local function stepTrails(deltaTime: number): ()
	clock += deltaTime
	local camera = workspaceService.CurrentCamera
	local cameraPosition = camera and camera.CFrame.Position
	local spawnBudget = CONFIG.MaximumSpawnsPerFrame
	local trailCount = #trails
	for offset = 0, trailCount - 1 do
		local state = trails[(schedulerIndex + offset - 1) % trailCount + 1]
		if state.Cleaned then
			continue
		end
		if clock >= state.NextReview then
			reviewTrail(state, cameraPosition)
		end
		if state.Level == 0 then
			if state.Stopping then
				cleanUpTrail(state)
			elseif clock - state.PauseTime >= CONFIG.PoolTrimDelay and clock >= state.NextUpdate then
				state.NextUpdate = clock + CONFIG.ReviewInterval

				for index = 1, math.min(4, #state.Pool - CONFIG.PausedPoolSize) do
					table.remove(state.Pool).Part:Destroy()

					state.AllocatedCount -= 1
					allocatedStarCount -= 1
				end
			end
			continue
		end
		if clock + 1e-6 >= state.NextUpdate then
			updateTrail(state)
		end
		if state.Cleaned or state.Stopping or clock < state.NextSpawn then
			continue
		end

		if spawnBudget > 0 then
			local interval = state.SpawnInterval * detailLevels[state.Level].SpawnMultiplier
			state.NextSpawn = clock + interval - (clock - state.NextSpawn) % interval

			if acquireStar(state) then
				spawnBudget -= 1
			end
		end
	end
	for index = #trails, 1, -1 do
		if trails[index].Cleaned then
			trails[index] = trails[#trails]
			trails[#trails] = nil
		end
	end

	if #trails == 0 and heartbeatConnection then
		heartbeatConnection:Disconnect()
		heartbeatConnection = nil
	else
		schedulerIndex = schedulerIndex % math.max(1, #trails) + 1
	end
end

--// Module cleanup

assert(
	starTemplate:IsA("BasePart") and starTemplate.Archivable,
	"TrailStar template must be an archivable BasePart."
)
assert(
	#starTemplate:QueryDescendants("Beam") > 0,
	"TrailStar template must contain at least one Beam."
)

moduleScript.Destroying:Connect(function(): ()
	for _, state in trails do
		cleanUpTrail(state)
	end

	table.clear(trails)

	if heartbeatConnection then
		heartbeatConnection:Disconnect()
		heartbeatConnection = nil
	end
end)

--// Public API

-- Creates a trail that follows a part or attachment and returns a stop callback.
return function(
	followTarget: BasePart | Attachment,
	size: number?,
	beamWidth: number?,
	color: Color3 | ColorSequence,
	offset: number | OffsetRange,
	despawnTime: number?,
	spawnInterval: number
): () -> ()
	assert(
		typeof(followTarget) == "Instance"
			and (followTarget:IsA("BasePart") or followTarget:IsA("Attachment")),
		"Trail target must be a BasePart or Attachment."
	)

	size = isPositiveNumber(size) and size or 0.25
	beamWidth = isPositiveNumber(beamWidth) and beamWidth or 0.075
	despawnTime = isPositiveNumber(despawnTime) and despawnTime or 3
	spawnInterval = isPositiveNumber(spawnInterval) and spawnInterval or 0.085
	color = (typeof(color) == "Color3" or typeof(color) == "ColorSequence") and color
		or Color3.new(1, 1, 1)
	local minimumOffset, maximumOffset = 2.5, 2.5

	if typeof(offset) == "number" and offset == offset and math.abs(offset) < math.huge then
		minimumOffset, maximumOffset = math.abs(offset), math.abs(offset)
	elseif
		typeof(offset) == "table"
		and typeof(offset.Minimum) == "number"
		and typeof(offset.Maximum) == "number"
		and offset.Minimum >= 0
		and offset.Maximum >= offset.Minimum
		and offset.Maximum < math.huge
	then
		minimumOffset, maximumOffset = offset.Minimum, offset.Maximum
	end
	local baseColor = typeof(color) == "ColorSequence" and color or ColorSequence.new(color)
	local keypoints = baseColor.Keypoints
	local hasGradient = typeof(color) == "ColorSequence"
	local palette = table.create(CONFIG.GradientSteps + 1)

	for index = 0, CONFIG.GradientSteps do
		palette[index + 1] = sampleColor(keypoints, index / CONFIG.GradientSteps)
	end
	local state: TrailState = {
		Target = followTarget,
		Size = Vector3.new(size, size, size),
		BeamWidth = beamWidth,

		Color = baseColor,
		InitialBeamColor = ColorSequence.new(keypoints[1].Value),
		ColorKeypoints = keypoints,
		ColorPalette = palette,

		HasGradient = hasGradient,
		Transparency = starTemplate.Transparency,
		Lifetime = despawnTime,
		BeamDuration = hasGradient and despawnTime or math.min(despawnTime, 1),
		FadeDuration = math.min(despawnTime * 0.5, 1),
		SpawnInterval = spawnInterval,

		MinimumOffset = minimumOffset,
		MaximumOffset = maximumOffset,

		MaximumStars = math.clamp(
			math.ceil(despawnTime / spawnInterval) + 2,
			2,
			CONFIG.MaximumStarsPerTrail
		),
		AllocatedCount = 0,
		ActiveStars = {},
		Pool = {},

		PreviousStar = nil,
		LastCenter = nil,
		Container = nil,
		ContainerSignal = nil,
		DistanceLevel = nil,

		Level = -1,
		NextReview = clock,
		NextUpdate = clock,
		NextSpawn = clock,
		NextColor = clock,
		PauseTime = clock,

		Phase = random:NextNumber(0, math.pi * 2),
		Stopping = false,
		Cleaned = false,

		GradientCache = {},
		GradientKeys = {},
		GradientCursor = 1,
	}

	table.insert(trails, state)

	if not heartbeatConnection then
		heartbeatConnection = runService.Heartbeat:Connect(stepTrails)
	end
	return function(): ()
		--// Calling will terminate the Trail

		if state.Cleaned or state.Stopping then
			return
		end
		state.Stopping = true
		if #state.ActiveStars == 0 then
			cleanUpTrail(state)
		end
	end
end
