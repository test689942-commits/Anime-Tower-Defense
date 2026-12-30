-- The portal shuts to a white ball, which bursts into short lines
local Emit = require(script.Parent.Parent.Emit)

local numbers, colors, range = Emit.numbers, Emit.colors, NumberRange.new
local WHITE = Color3.fromRGB(255, 255, 255)
local VIOLET = Color3.fromRGB(180, 70, 255)
local PURPLE = Color3.fromRGB(105, 20, 205)

local RAY_COUNT = 9

return function(stage)
	local center = stage.addPart("Ball", CFrame.identity)

	local pull = stage.addPart("Pull", CFrame.identity, Vector3.new(14, 14, 5))
	stage.emitDuring(Emit.particles(pull, "glow", {
		Rate = 160,
		Lifetime = range(0.16, 0.26),
		Size = numbers({ 0, 0.15 }, { 0.4, 0.8, 0.3 }, { 1, 0.15 }),
		Squash = numbers(2.9),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rotation = range(90),
		Speed = range(24, 34),
		Color = colors(VIOLET, WHITE),
		Transparency = numbers({ 0, 1 }, { 0.4, 0.1 }, { 1, 0.1 }),
		Brightness = 2.7,
		ZOffset = 1.5,
	}), stage.CLOSE + 2, stage.BURST - 3)

	stage.emitAt(Emit.particles(center, "glow", {
		Lifetime = range(0.4),
		Size = numbers({ 0, 0.5 }, { 0.2, 1.3 }, { 0.6, 1.05 }, { 1, 0 }),
		Color = colors(WHITE),
		Transparency = numbers(0),
		LockedToPart = true,
		Brightness = 4.5,
		ZOffset = 3,
	}), stage.BURST - 2, 3)

	stage.emitAt(Emit.particles(center, "glow", {
		Lifetime = range(0.3),
		Size = numbers({ 0, 2 }, { 0.3, 4 }, { 1, 2.5 }),
		Color = colors(VIOLET, PURPLE),
		Transparency = numbers(0.6, 0.75, 1),
		LockedToPart = true,
		Brightness = 1.8,
		ZOffset = 2,
	}), stage.BURST - 1, 2)

	for i = 1, RAY_COUNT do
		local angle = (i + i % 3 * 0.17) / RAY_COUNT * math.pi * 2
		local length = 0.775 + i * 7 % 4 * 0.175
		local attachment = Emit.attachment(center, CFrame.Angles(0, 0, angle) * CFrame.new(0, 1.9, 0))
		stage.emitAt(Emit.particles(attachment, "glow", {
			Lifetime = range(0.34, 0.42),
			Size = numbers({ 0, length * 0.5 }, { 0.25, length }, { 0.6, length * 0.8 }, { 1, 0.1 }),
			Squash = numbers(2.4),
			EmissionDirection = Enum.NormalId.Top,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Rotation = range(90),
			Speed = range(17 + i % 3 * 3),
			Drag = 6,
			Color = colors(WHITE),
			Transparency = numbers({ 0, 0 }, { 0.65, 0 }, { 1, 1 }),
			Brightness = 3.6,
			ZOffset = 2,
		}), stage.BURST, 2)
	end

	local dust = stage.addPart("Dust", CFrame.identity)
	stage.emitAt(Emit.particles(dust, "glow", {
		Lifetime = range(0.3, 0.5),
		Size = numbers({ 0, 0.25, 0.1 }, { 1, 0 }),
		Speed = range(8, 30),
		Drag = 4,
		SpreadAngle = Vector2.new(180, 180),
		Color = colors(WHITE, VIOLET),
		Brightness = 2.7,
		ZOffset = 1,
	}), stage.BURST, 40)
end
