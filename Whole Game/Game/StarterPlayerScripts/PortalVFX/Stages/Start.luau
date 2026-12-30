-- Beams from the sky and the ground meet in a star
local Emit = require(script.Parent.Parent.Emit)

local numbers, colors, range, ease = Emit.numbers, Emit.colors, NumberRange.new, Emit.ease
local WHITE = Color3.fromRGB(255, 255, 255)
local PALE_BLUE = Color3.fromRGB(205, 215, 255)
local PURPLE = Color3.fromRGB(105, 20, 205)

local BEAMS = {
	{ texture = "beamSoft", width = 3.4, color = PURPLE, transparency = 0.35, brightness = 1.44 },
	{ texture = "beamSoft", width = 1.9, color = PALE_BLUE, transparency = 0.1, brightness = 2.7 },
	{ texture = "beamSolid", width = 0.55, color = WHITE, transparency = 0, brightness = 4.5 },
}

return function(stage)
	local center = stage.addPart("Center", CFrame.identity)

	local function createStream(height, sourceCFrame, lifetime)
		local far = Emit.attachment(center, CFrame.new(0, height, 0))
		local near = Emit.attachment(center, CFrame.new(0, height, 0))
		local beams = {}
		for i, style in BEAMS do
			beams[i] = Emit.beam(center, style.texture, far, near, {
				Color = colors(style.color),
				Brightness = style.brightness,
				Transparency = numbers({ 0, 1 }, { 0.12, style.transparency }, { 0.85, style.transparency }, { 1, 0.75 }),
				TextureLength = 1,
				TextureSpeed = 3,
				Segments = 1,
				ZOffset = i * 0.1,
				Enabled = false,
			})
		end

		local source = stage.addPart("Stream", sourceCFrame, Vector3.new(1.6, 0.2, 1.6))
		stage.emitDuring(Emit.particles(source, "glow", {
			Rate = 110,
			Lifetime = lifetime,
			Size = numbers(0.8, 1.3, 0.6),
			Squash = numbers(2.9),
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Rotation = range(90),
			Speed = range(95, 120),
			Color = colors(WHITE, PALE_BLUE),
			Transparency = numbers(0.6, 0, 0.2),
			Brightness = 2.7,
		}), 0, 13)

		stage.onUpdate(function(frame)
			local reach = ease(0, 5, frame)
			local thickness = 1 - ease(12, 19, frame)
			near.Position = Vector3.new(0, height * (1 - reach), 0)
			for i, beam in beams do
				local width = BEAMS[i].width * thickness
				beam.Enabled = frame < 19
				beam.Width0 = width * (0.9 + 0.1 * math.sin(frame * 3))
				beam.Width1 = width * (1 + 1.5 * ease(4, 11, frame))
			end
		end)
	end
	createStream(60, CFrame.new(0, 26, 0) * CFrame.Angles(math.pi, 0, 0), range(0.2, 0.26))
	createStream(-6.3, CFrame.new(0, -6.2, 0), range(0.07, 0.1))

	stage.emitDuring(Emit.particles(center, "glow", {
		Rate = 60,
		Lifetime = range(0.08, 0.12),
		Size = numbers(1.5, 2.1, 1.5),
		Color = colors(PALE_BLUE),
		Transparency = numbers(0.3, 0.1, 1),
		LockedToPart = true,
		Brightness = 2.7,
		ZOffset = 1,
	}), 4, 20)

	stage.emitAt(Emit.particles(center, "star", {
		Lifetime = range(0.4),
		Size = numbers({ 0, 0.5 }, { 0.35, 3.25 }, { 0.7, 4.5 }, { 0.85, 6.5 }, { 1, 0 }),
		Color = colors(WHITE),
		Transparency = numbers({ 0, 0 }, { 0.8, 0 }, { 1, 0.6 }),
		LockedToPart = true,
		Brightness = 4.5,
		ZOffset = 3,
	}), 5, 2)

	stage.emitAt(Emit.particles(center, "flare", {
		Lifetime = range(0.26),
		Size = numbers({ 0, 2 }, { 0.4, 12 }, { 1, 0 }),
		Color = colors(PALE_BLUE),
		LockedToPart = true,
		Brightness = 3.6,
		ZOffset = 3.2,
	}), 14, 1)

	local gather = stage.addPart("Gather", CFrame.identity, Vector3.new(13, 13, 3))
	stage.emitDuring(Emit.particles(gather, "glow", {
		Rate = 70,
		Lifetime = range(0.22, 0.3),
		Size = numbers({ 0, 0 }, { 0.3, 0.75, 0.2 }, { 1, 0.15 }),
		Squash = numbers(2.2),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rotation = range(90),
		Speed = range(22, 28),
		Color = colors(PALE_BLUE, WHITE),
		Transparency = numbers({ 0, 1 }, { 0.3, 0 }, { 1, 0.2 }),
		Brightness = 2.7,
		ZOffset = 1,
	}), 2, 13)
end
