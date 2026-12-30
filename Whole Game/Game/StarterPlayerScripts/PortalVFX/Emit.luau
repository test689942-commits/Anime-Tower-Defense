local Textures = require(script.Parent.Textures)

local FLIPBOOKS = {
	[2] = Enum.ParticleFlipbookLayout.Grid2x2,
	[4] = Enum.ParticleFlipbookLayout.Grid4x4,
	[8] = Enum.ParticleFlipbookLayout.Grid8x8,
}

local Emit = {}

-- numbers(1, 0) spaces the values evenly, numbers({ time, value, envelope }, ...) places them exactly
function Emit.numbers(...)
	local values = { ... }
	if #values == 1 then
		return NumberSequence.new(values[1])
	end
	local keypoints = {}
	for i, v in values do
		if type(v) == "table" then
			keypoints[i] = NumberSequenceKeypoint.new(v[1], v[2], v[3] or 0)
		else
			keypoints[i] = NumberSequenceKeypoint.new((i - 1) / (#values - 1), v)
		end
	end
	return NumberSequence.new(keypoints)
end

function Emit.colors(...)
	local values = { ... }
	if #values == 1 then
		return ColorSequence.new(values[1])
	end
	local keypoints = {}
	for i, color in values do
		keypoints[i] = ColorSequenceKeypoint.new((i - 1) / (#values - 1), color)
	end
	return ColorSequence.new(keypoints)
end

function Emit.part(parent, name, size)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size or Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

function Emit.attachment(part, cframe)
	local attachment = Instance.new("Attachment")
	attachment.CFrame = cframe or CFrame.identity
	attachment.Parent = part
	return attachment
end

function Emit.particles(parent, textureName, properties)
	local texture = Textures[textureName]
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture.id
	emitter.Enabled = false
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Speed = NumberRange.new(0.01)
	if texture.grid > 0 then
		emitter.FlipbookLayout = FLIPBOOKS[texture.grid]
		emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	for name, value in properties do
		emitter[name] = value
	end
	emitter.Parent = parent
	return emitter
end

function Emit.beam(parent, textureName, attachment0, attachment1, properties)
	local beam = Instance.new("Beam")
	beam.Texture = Textures[textureName].id
	beam.Attachment0 = attachment0
	beam.Attachment1 = attachment1
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	for name, value in properties do
		beam[name] = value
	end
	beam.Parent = parent
	return beam
end

-- bends the texture as it moves, so smoke curls instead of just fading
function Emit.warp(emitter, strength, size)
	emitter.WarpEnabled = true
	emitter.WarpContent = Content.fromUri(Textures.warpNoise.id)
	emitter.WarpRotation = NumberRange.new(-90)
	emitter.WarpScrollSpeedX = NumberSequence.new(1.6)
	emitter.WarpSize = NumberSequence.new(size)
	emitter.BaseWarpStrength = NumberSequence.new(strength)
	return emitter
end

function Emit.ease(from, to, x)
	local t = math.clamp((x - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

return Emit
