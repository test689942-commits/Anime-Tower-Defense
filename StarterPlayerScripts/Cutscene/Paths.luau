--// Variables \\--

local random = Random.new()

--// Functions \\--

local LEVEL_AT = 0.6

local function formation(path, index, count, spreadAt)
	if index == 1 then
		return path
	end

	local angle = (index - 2) / (count - 1) * math.pi * 2
	local radius = 6 + (index % 3) * 4

	return function(alpha)
		local offset =
			Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius * 0.6, ((index % 4) - 1.5) * 5)

		return path(alpha) + offset * spreadAt(alpha)
	end
end

local function diveSpread(alpha)
	return math.sin(math.clamp(alpha / 0.2, 0, 1) * math.pi / 2)
		* (1 - 0.85 * math.clamp((alpha - 0.75) / 0.22, 0, 1))
end

local function diveCurve(alpha)
	local fadeIn = math.sin(math.clamp(alpha / 0.2, 0, 1) * math.pi / 2)
	local fadeOut = 1 - math.clamp((alpha - 0.55) / 0.2, 0, 1)

	return fadeIn * fadeOut
end

local MERGE_AT = 0.4
local PASS_AT = 0.52
local OPENING_DURATION = 5.5

local function openingPath(eye, center)
	local far = eye + Vector3.new(450, 40, -8)
	local merge = eye + Vector3.new(180, 6, -8)
	local pass = eye + Vector3.new(-140, 6, -8)
	local swing = pass + Vector3.new(-180, 20, 0)
	local climb = Vector3.new(center.X - 150, center.Y * 0.3, center.Z)

	return function(alpha)
		if alpha < MERGE_AT then
			return far:Lerp(merge, alpha / MERGE_AT)
		end

		if alpha < PASS_AT then
			return merge:Lerp(pass, (alpha - MERGE_AT) / (PASS_AT - MERGE_AT))
		end

		local progress = (alpha - PASS_AT) / (1 - PASS_AT)
		local first = pass:Lerp(swing, progress)
		local second = swing:Lerp(climb, progress)
		local third = climb:Lerp(center, progress)

		return first:Lerp(second, progress):Lerp(second:Lerp(third, progress), progress)
	end
end

local function weave(path, isLeader)
	local lag = if isLeader then 0 else random:NextNumber(0.006, 0.018)
	local place = if isLeader
		then Vector3.zero
		else Vector3.new(0, random:NextNumber(-5, 5), random:NextNumber(-7, 7))
	local radius = random:NextNumber(18, 32)
	local speedUp = random:NextNumber(14, 28)
	local speedSide = random:NextNumber(14, 28)
	local phaseUp = random:NextNumber(0, math.pi * 2)
	local phaseSide = random:NextNumber(0, math.pi * 2)

	return function(alpha)
		local strength = radius * math.clamp((MERGE_AT - alpha) / 0.22, 0, 1)
		local offset = Vector3.new(
			0,
			math.sin(alpha * speedUp + phaseUp),
			math.sin(alpha * speedSide + phaseSide) * 1.6
		)

		local catchUp = 1 - math.clamp((alpha - 0.75) / 0.25, 0, 1)
		local behind = math.max(alpha - lag * catchUp, 0)
		local settled = math.clamp((alpha - MERGE_AT + 0.15) / 0.15, 0, 1)

		return path(behind) + offset * strength + place * settled * catchUp
	end
end

local function divePath(center)
	local low = Vector3.new(center.X, 25, center.Z)
	local levelStart = low + Vector3.new(0, 0, -300)
	local finish = levelStart + Vector3.new(0, 0, -520)

	return function(alpha)
		if alpha < LEVEL_AT then
			local progress = (alpha / LEVEL_AT) ^ 1.4

			return center:Lerp(low, progress):Lerp(low:Lerp(levelStart, progress), progress)
		end

		return levelStart:Lerp(finish, (alpha - LEVEL_AT) / (1 - LEVEL_AT))
	end
end

return {
	MERGE_AT = MERGE_AT,
	PASS_AT = PASS_AT,
	OPENING_DURATION = OPENING_DURATION,
	formation = formation,
	diveSpread = diveSpread,
	diveCurve = diveCurve,
	opening = openingPath,
	weave = weave,
	dive = divePath,
}
