-- Everything around the open portal: smoke, sparks, loops of light, floating rocks and specks being pulled in
local Emit = require(script.Parent.Parent.Emit)
local Rip = require(script.Parent.Parent.Rip)

local numbers, colors, range, ease = Emit.numbers, Emit.colors, NumberRange.new, Emit.ease
local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local VIOLET = rgb(180, 70, 255)
local PURPLE = rgb(105, 20, 205)
local BLUE = rgb(120, 60, 255)

local RIM_COUNT = 14
local LOOP_COUNT = 11
local FLAME_COUNT = 16
local ROCK_COUNT = 6

local LOOP_BEAMS = {
	{ width = 1.4, color = VIOLET, brightness = 1.26, transparency = 0.45, zOffset = -0.5 },
	{ width = 0.24, color = rgb(225, 120, 255), brightness = 3.06, transparency = 0, zOffset = -0.4 },
}

-- beams leave an attachment along its X axis
local function aim(attachment, position, direction)
	attachment.CFrame = CFrame.fromMatrix(position, direction, Vector3.zAxis:Cross(direction))
end

local function rotate(vector, angle)
	return CFrame.Angles(0, 0, angle) * vector
end

local function addRim(stage)
	local parts = {}
	for i = 1, RIM_COUNT do
		local part = Emit.part(stage.folder, "Rim", Vector3.new(0.6, 0.6, 0.2))
		parts[i] = part

		for _, texture in { "smoke", "arcSmoke" } do
			local smoke = Emit.particles(part, texture, {
				Rate = 4,
				Lifetime = range(0.5, 0.85),
				Size = numbers({ 0, 1, 0.25 }, { 0.5, 2.4, 0.5 }, { 1, 3, 0.5 }),
				Speed = range(2, 5),
				Drag = 1.5,
				SpreadAngle = Vector2.new(25, 25),
				EmissionDirection = Enum.NormalId.Top,
				Rotation = range(0, 360),
				RotSpeed = range(-60, 60),
				Color = colors(VIOLET, PURPLE),
				Transparency = numbers({ 0, 1 }, { 0.2, 0.1 }, { 0.5, 0.3 }, { 1, 1 }),
				Brightness = 2.16,
				ZOffset = -2.2,
			})
			stage.emitDuring(Emit.warp(smoke, 0.8, 0.4), stage.OPEN + 1, stage.CLOSE - 16)
		end

		stage.emitDuring(Emit.particles(part, "glow", {
			Rate = 2.2,
			Lifetime = range(0.4, 0.9),
			Size = numbers({ 0, 0 }, { 0.15, 0.12, 0.05 }, { 1, 0 }),
			Color = colors(rgb(255, 200, 255), VIOLET),
			Speed = range(3, 9),
			Drag = 2,
			SpreadAngle = Vector2.new(50, 50),
			EmissionDirection = Enum.NormalId.Top,
			Brightness = 2.7,
			ZOffset = 0.8,
		}), stage.OPEN + 2, stage.CLOSE + 2)
	end

	stage.onUpdate(function()
		for i, part in parts do
			local position, outward = stage.rip:getEdge(math.floor((i - 0.5) / RIM_COUNT * Rip.POINTS) + 1)
			part.CFrame = stage.center * CFrame.lookAlong(position + outward * 0.15 - Vector3.new(0, 0, 0.4), -Vector3.zAxis, outward)
		end
	end)
end

-- thin loops of light that leave the edge, swing around and come back
local function addLoops(stage, part)
	local loops = {}
	for i = 1, LOOP_COUNT do
		local loop = { from = Emit.attachment(part), to = Emit.attachment(part), beams = {} }
		for j, style in LOOP_BEAMS do
			loop.beams[j] = Emit.beam(part, "beamSoft", loop.from, loop.to, {
				Color = colors(style.color),
				Brightness = style.brightness,
				Segments = 24,
				ZOffset = style.zOffset,
				Enabled = false,
			})
		end
		loops[i] = loop
	end

	return function(t, scale, visible)
		for i, loop in loops do
			local clock = t * 1.05 + i * 0.377
			local progress = clock % 1
			local seed = math.floor(clock) * 7 + i * 13

			local start = math.floor((i / LOOP_COUNT + math.noise(seed * 0.71) * 0.1) * Rip.POINTS) % Rip.POINTS + 1
			local finish = (start + 13 + seed % 9) % Rip.POINTS + 1
			if seed % 2 == 0 then
				start, finish = finish, start
			end
			local position0, outward0 = stage.rip:getEdge(start)
			local position1, outward1 = stage.rip:getEdge(finish)
			local gap = position1 - position0
			local side = if gap.Magnitude > 0.01 then gap.Unit else Vector3.xAxis
			aim(loop.from, position0 + outward0 * 0.5, (outward0 * 1.2 - side * 0.5).Unit)
			aim(loop.to, position1 + outward1 * (0.5 + 0.7 * progress), -(outward1 * 1.2 + side * 0.4).Unit)

			-- a bright spot travels along the loop
			local head = progress * 1.5 - 0.25
			local curve = (2.6 + seed % 4 * 0.7) * scale * 1.7
			for j, beam in loop.beams do
				local style = LOOP_BEAMS[j]
				local keypoints = {}
				for k = 0, 10 do
					local x = k / 10
					local light = math.clamp(1 - math.abs(x - head) / 0.45, 0, 1) * math.min(x * 6, (1 - x) * 6, 1)
					keypoints[k + 1] = NumberSequenceKeypoint.new(x, 1 - light * (1 - style.transparency))
				end
				beam.Transparency = NumberSequence.new(keypoints)
				beam.Enabled = visible
				beam.CurveSize0 = curve
				beam.CurveSize1 = curve
				beam.Width0 = style.width * scale
				beam.Width1 = style.width * scale
			end
		end
	end
end

-- soft smoke that stays attached to the edge and sways
local function addFlames(stage, part)
	local flames = {}
	for i = 1, FLAME_COUNT do
		local from, to = Emit.attachment(part), Emit.attachment(part)
		local beam = Emit.beam(part, "beamSmoke", from, to, {
			Color = colors(rgb(200, 80, 255), PURPLE),
			Brightness = 2.52,
			Transparency = numbers({ 0, 0.05 }, { 0.4, 0.3 }, { 1, 1 }),
			TextureLength = 1.3,
			TextureSpeed = 0.7,
			Segments = 14,
			ZOffset = -2,
			Enabled = false,
		})
		beam:SetTextureOffset(i * 0.37 % 1)
		flames[i] = { from = from, to = to, beam = beam }
	end

	return function(t, scale, visible)
		for i, flame in flames do
			local point = math.floor((i / FLAME_COUNT + 0.03 * math.sin(i * 5)) * Rip.POINTS) % Rip.POINTS + 1
			local position, outward = stage.rip:getEdge(point)
			local direction = (outward + Vector3.new(0, 0.45, 0)).Unit
			local sway = math.noise(i * 3.3, t * 1.1) * 1.6 + (if i % 2 == 0 then 0.5 else -0.5)
			local length = (4.6 + 3 * math.noise(i * 1.7, t * 0.9, 5) + i % 3 * 0.6) * scale
			aim(flame.from, position - direction * 0.1, direction)
			aim(flame.to, position + rotate(direction, sway * 0.5) * length, rotate(direction, sway * 1.5))

			local beam = flame.beam
			beam.Enabled = visible
			beam.CurveSize0 = length * 0.45
			beam.CurveSize1 = length * 0.45
			beam.Width0 = 1.3 * scale
			beam.Width1 = 2.8 * scale
		end
	end
end

local function addRocks(stage)
	local rocks = {}
	for i = 1, ROCK_COUNT do
		local rock = Emit.part(stage.folder, "Rock")
		stage.emitDuring(Emit.particles(rock, "rock", {
			Rate = 12,
			Lifetime = range(0.25),
			Size = numbers((0.9 + i * 7 % 5 * 0.22) * 0.75),
			Rotation = range(i * 67 % 360),
			LockedToPart = true,
			FlipbookMode = Enum.ParticleFlipbookMode.PingPong,
			FlipbookFramerate = range(0),
			Color = colors(rgb(185, 85, 255)),
			LightEmission = 0,
			Transparency = numbers(0),
			Brightness = 1.98,
		}), stage.OPEN + 8, stage.CLOSE + 4)
		rocks[i] = rock
	end

	stage.onUpdate(function(frame, t)
		local scale = ease(stage.OPEN + 4, stage.OPEN + 22, frame) * (1 - ease(stage.CLOSE, stage.BURST - 5, frame))
		for i, rock in rocks do
			local angle = i / ROCK_COUNT * math.pi * 2 + t * (0.55 + i % 3 * 0.12)
			local radius = (1.18 + 0.12 * (i % 4) + 0.03 * math.sin(t * 2 + i)) * scale
			rock.CFrame = stage.center * CFrame.new(
				math.cos(angle) * 5.81 * radius,
				math.sin(angle) * 5.94 * radius + 0.3 * math.sin(t * 1.7 + i * 2),
				3.6 * math.sin(angle + i * 1.3)
			)
		end
	end)
end

local function addOpeningBurst(stage, back)
	stage.emitAt(Emit.particles(back, "shockwave", {
		Lifetime = range(0.35),
		Size = numbers({ 0, 2 }, { 0.5, 10 }, { 1, 12.5 }),
		Color = colors(WHITE, VIOLET),
		Transparency = numbers({ 0, 0 }, { 0.5, 0.2 }, { 1, 1 }),
		Brightness = 2.7,
		Rotation = range(0, 360),
		Speed = range(0.02),
		EmissionDirection = Enum.NormalId.Front,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		LockedToPart = true,
	}), stage.OPEN + 1, 2)

	stage.emitAt(Emit.particles(back, "windRing", {
		Lifetime = range(0.3, 0.45),
		Size = numbers({ 0, 2 }, { 1, 15, 2 }),
		Color = colors(WHITE, BLUE),
		Transparency = numbers({ 0, 0 }, { 0.5, 0.2 }, { 1, 1 }),
		Brightness = 2.7,
		Rotation = range(0, 360),
		RotSpeed = range(-200, 200),
		Speed = range(0.02),
		EmissionDirection = Enum.NormalId.Front,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		LockedToPart = true,
	}), stage.OPEN + 2, 3)

	local tear = stage.addPart("Tear", CFrame.identity, Vector3.new(1, 6, 1))
	stage.emitAt(Emit.particles(tear, "glow", {
		Lifetime = range(0.25, 0.55),
		Size = numbers({ 0, 0.4 }, { 0.2, 0.85, 0.35 }, { 1, 0.1 }),
		Squash = numbers(2.9),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rotation = range(90),
		Speed = range(32, 60),
		Drag = 4,
		SpreadAngle = Vector2.new(180, 180),
		Color = colors(WHITE, VIOLET, BLUE),
		Transparency = numbers({ 0, 0 }, { 0.6, 0.1 }, { 1, 1 }),
		Brightness = 2.7,
		ZOffset = 1,
	}), stage.OPEN, 30)
end

local function addPulledSpecks(stage)
	local shared = {
		Lifetime = range(0.6, 0.8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Speed = range(4, 6),
		Drag = -1.2,
		Color = colors(rgb(255, 205, 255), VIOLET),
		Transparency = numbers({ 0, 1 }, { 0.3, 0.1 }, { 0.7, 0.2 }, { 1, 1 }),
		Brightness = 2.7,
		ZOffset = 1,
	}
	local area = stage.addPart("Specks", CFrame.identity, Vector3.new(19, 18, 9))

	local dots = Emit.particles(area, "glow", shared)
	dots.Rate = 120
	dots.Size = numbers({ 0, 0 }, { 0.3, 0.13, 0.06 }, { 1, 0.025 })
	stage.emitDuring(dots, stage.OPEN + 4, stage.CLOSE + 2)

	local streaks = Emit.particles(area, "glow", shared)
	streaks.Rate = 40
	streaks.Size = numbers({ 0, 0 }, { 0.5, 0.2, 0.075 }, { 1, 0.3, 0.075 })
	streaks.Squash = numbers({ 0, 0 }, { 0.4, 1.3 }, { 1, 2.6 })
	streaks.Orientation = Enum.ParticleOrientation.VelocityParallel
	streaks.Rotation = range(90)
	stage.emitDuring(streaks, stage.OPEN + 4, stage.CLOSE + 2)
end

return function(stage)
	local back = stage.addTiltedPart("Back", CFrame.new(0, 0, -0.8) * CFrame.Angles(0, math.pi, 0))
	stage.emitDuring(Emit.particles(back, "glow", {
		Rate = 20,
		Lifetime = range(0.3, 0.4),
		Size = numbers(9.5, 11, 9.5),
		Color = colors(rgb(60, 6, 140)),
		Transparency = numbers(1, 0.86, 1),
		Brightness = 0.9,
		Rotation = range(0, 360),
		Speed = range(0.02),
		EmissionDirection = Enum.NormalId.Front,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		LockedToPart = true,
	}), stage.OPEN, stage.CLOSE - 1)

	addRim(stage)
	addRocks(stage)
	addOpeningBurst(stage, back)
	addPulledSpecks(stage)

	local edge = stage.addTiltedPart("Loops", CFrame.new(0, 0, -0.3))
	local updateLoops = addLoops(stage, edge)
	local updateFlames = addFlames(stage, edge)
	stage.onUpdate(function(frame, t)
		local scale = math.min(stage.opening.X, stage.opening.Y, 1.1)
		local visible = frame > stage.OPEN and frame < stage.BURST - 2 and scale > 0.1
		updateLoops(t, scale, visible)
		updateFlames(t, scale, visible)
	end)
end
