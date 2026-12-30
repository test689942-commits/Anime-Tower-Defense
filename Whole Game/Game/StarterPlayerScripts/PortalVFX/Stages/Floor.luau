-- Light on the ground and ripples running outward
local Emit = require(script.Parent.Parent.Emit)

local numbers, colors, range = Emit.numbers, Emit.colors, NumberRange.new
local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local PALE_BLUE = rgb(205, 215, 255)
local VIOLET = rgb(180, 70, 255)
local PURPLE = rgb(105, 20, 205)

return function(stage)
	local floor = stage.addPart("Floor", CFrame.new(0, -6.3, 1.5))

	local function createFlat(texture, properties)
		local emitter = Emit.particles(floor, texture, properties)
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		emitter.Rotation = range(0, 360)
		emitter.Speed = range(0.02)
		emitter.LockedToPart = true
		return emitter
	end

	stage.emitDuring(createFlat("glow", {
		Rate = 30,
		Lifetime = range(0.12, 0.18),
		Size = numbers(3.5, 4.5, 3.5),
		Color = colors(PALE_BLUE),
		Transparency = numbers(1, 0.4, 1),
		Brightness = 1.44,
	}), 2, stage.OPEN)

	stage.emitAt(createFlat("shockwave", {
		Lifetime = range(0.4),
		Size = numbers({ 0, 2 }, { 1, 14 }),
		Color = colors(WHITE, VIOLET),
		Transparency = numbers(0.1, 0.3, 1),
		Brightness = 1.8,
	}), stage.OPEN, 1)

	stage.emitDuring(createFlat("glow", {
		Rate = 20,
		Lifetime = range(0.3, 0.4),
		Size = numbers(7.5, 9, 7.5),
		Color = colors(rgb(85, 14, 190)),
		Transparency = numbers(1, 0.88, 1),
		Brightness = 0.9,
	}), stage.OPEN, stage.CLOSE)

	local ripple = createFlat("ripple", {
		Rate = 2.6,
		Lifetime = range(1.1),
		Size = numbers({ 0, 2.5 }, { 1, 13.5 }),
		Color = colors(VIOLET, PURPLE),
		Transparency = numbers({ 0, 1 }, { 0.15, 0.35 }, { 0.6, 0.6 }, { 1, 1 }),
		Brightness = 1.62,
	})
	stage.emitDuring(Emit.warp(ripple, 0.5, 0.5), stage.OPEN, stage.CLOSE - 14)

	local windRing = createFlat("windRing", {
		Rate = 2,
		Lifetime = range(1),
		Size = numbers({ 0, 3 }, { 1, 15, 1.5 }),
		RotSpeed = range(-25, 25),
		Color = colors(rgb(215, 130, 255), PURPLE),
		Transparency = numbers({ 0, 1 }, { 0.2, 0.55 }, { 1, 1 }),
		Brightness = 1.44,
	})
	stage.emitDuring(Emit.warp(windRing, 0.8, 0.4), stage.OPEN, stage.CLOSE - 14)

	stage.emitAt(createFlat("glow", {
		Lifetime = range(0.4),
		Size = numbers({ 0, 5 }, { 0.3, 12 }, { 1, 14 }),
		Color = colors(PALE_BLUE, PURPLE),
		Transparency = numbers({ 0, 0.4 }, { 0.3, 0.6 }, { 1, 1 }),
		Brightness = 1.17,
	}), stage.BURST, 1)
end
