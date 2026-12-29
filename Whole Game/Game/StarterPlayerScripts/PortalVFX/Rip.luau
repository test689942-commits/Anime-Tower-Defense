-- The jagged outline of the portal
local Emit = require(script.Parent.Emit)

-- left and right edge from top to bottom, in studs
local LEFT = { 0.18, -0.16, -0.51, -0.76, -0.86, -0.98, -1.13, -1.26, -1.37, -1.73, -2.17, -2.06, -1.61, -1.60, -1.78, -1.95, -2.12, -2.52, -2.78, -2.93, -2.93, -2.95, -3.00, -3.08, -3.11, -3.10, -3.03, -3.16, -3.39, -3.37, -3.21, -3.11, -3.04, -3.12, -3.28, -3.05, -2.80, -2.65, -2.47, -2.35, -2.53, -2.48, -2.05, -1.85, -1.63, -1.44, -1.28, -1.08, -0.34 }
local RIGHT = { 0.18, 0.62, 0.94, 1.04, 1.14, 1.30, 1.48, 1.96, 2.64, 2.98, 2.91, 2.85, 3.16, 3.46, 3.47, 3.32, 3.22, 3.15, 3.06, 2.98, 2.93, 3.10, 3.18, 3.04, 2.91, 2.76, 2.60, 2.62, 2.74, 2.74, 2.63, 2.71, 2.65, 2.25, 1.95, 1.72, 1.56, 1.46, 1.46, 1.67, 2.01, 1.54, 1.09, 1.02, 0.80, 0.57, 0.18, -0.02, -0.34 }
local HALF_HEIGHT = 5.12
local WIDTH_SCALE = 1.42

local TRACED = #LEFT
local SMOOTHED = 73
local POINTS = 224

local LIGHTNING = {
	{ width = 0.2, offset = 0.12, spread = 0.85, properties = { Color = ColorSequence.new(Color3.fromRGB(215, 110, 255)), Transparency = NumberSequence.new(0.05), Brightness = 2.16, ZOffset = 0.4 } },
	{ width = 0.15, offset = 0.24, spread = 1.2, properties = { Color = ColorSequence.new(Color3.fromRGB(185, 75, 255)), Transparency = NumberSequence.new(0.2), Brightness = 1.8, ZOffset = 0.5 } },
}

local noise = math.noise

local Rip = {}
Rip.__index = Rip
Rip.POINTS = POINTS

function Rip.new(parent)
	local self = setmetatable({}, Rip)
	self.part = Emit.part(parent, "Edge")
	self.points = table.create(POINTS, Vector3.zero)
	self.thickness = table.create(POINTS, 0)
	self.pulse = table.create(POINTS, 0)
	self.left = table.create(SMOOTHED, 0)
	self.right = table.create(SMOOTHED, 0)
	self.halfHeight = 0
	self.visible = false

	self.lightning = {}
	for i, style in LIGHTNING do
		local attachments, beams = {}, {}
		for j = 1, POINTS / 2 do
			attachments[j] = Emit.attachment(self.part)
		end
		for j, attachment in attachments do
			local beam = Emit.beam(self.part, "beamSoft", attachment, attachments[j % #attachments + 1], style.properties)
			beam.Segments = 1
			beam.TextureSpeed = 0
			beams[j] = beam
		end
		self.lightning[i] = { style = style, attachments = attachments, beams = beams }
	end
	return self
end

-- B-spline through the traced points
local function smooth(from, to)
	for i = 1, SMOOTHED do
		local u = (i - 1) / (SMOOTHED - 1) * (TRACED - 1) + 1
		local k = math.min(math.floor(u), TRACED - 1)
		local f = u - k
		local a, b, c, d = from[math.max(k - 1, 1)], from[k], from[k + 1], from[math.min(k + 2, TRACED)]
		to[i] = (a * (1 - f) ^ 3 + b * (3 * f ^ 3 - 6 * f ^ 2 + 4) + c * (-3 * f ^ 3 + 3 * f ^ 2 + 3 * f + 1) + d * f ^ 3) / 6
	end
end

function Rip:updateSides(open, t)
	local function wobble(s, seed)
		return 0.7 * noise(s * 3.1, t * 2.4, seed)
			+ 0.4 * noise(s * 7, t * 4, seed + 5)
			+ 0.45 * noise(s * 15, t * 3, seed + 9)
			+ 0.08 * math.sin(s * 20 - t * 13 + seed)
	end

	local left, right = {}, {}
	for i = 1, TRACED do
		local s = (i - 1) / (TRACED - 1) * 2 - 1
		local sway = 0.35 * noise(s * 1.4, t * 1.3, 3) * (1 - s * s)
		local loose = math.min((1 - math.abs(s)) * 5, 1) -- keeps the two tips closed
		left[i] = (LEFT[i] * WIDTH_SCALE + sway + loose * wobble(s, 11)) * open.X
		right[i] = (RIGHT[i] * WIDTH_SCALE + sway + loose * wobble(s, 23)) * open.X
	end
	smooth(left, self.left)
	smooth(right, self.right)
	for _, i in { 1, SMOOTHED } do
		local tip = (self.left[i] + self.right[i]) / 2
		self.left[i], self.right[i] = tip, tip
	end
end

-- spreads the points evenly around the outline: down the right side, back up the left
function Rip:updatePoints()
	local outline, distances = {}, { 0 }
	for i = 1, 2 * SMOOTHED - 1 do
		local onRight = i <= SMOOTHED
		local k = if onRight then i else 2 * SMOOTHED - i
		local x = if onRight then self.right[k] else self.left[k]
		outline[i] = Vector3.new(x, (1 - (k - 1) / (SMOOTHED - 1) * 2) * self.halfHeight, 0.05)
		if i > 1 then
			distances[i] = distances[i - 1] + (outline[i] - outline[i - 1]).Magnitude
		end
	end

	local k = 1
	for i = 1, POINTS do
		local distance = (i - 1) / POINTS * distances[#distances]
		while k < #outline - 1 and distances[k + 1] < distance do
			k += 1
		end
		local alpha = (distance - distances[k]) / math.max(distances[k + 1] - distances[k], 1e-6)
		self.points[i] = outline[k]:Lerp(outline[k + 1], math.clamp(alpha, 0, 1))
	end
end

function Rip:updateLightning(t)
	for i, bolt in self.lightning do
		local style = bolt.style
		for j, attachment in bolt.attachments do
			local point, outward = self:getEdge(j * 2)
			local angle = j / #bolt.attachments * math.pi * 2
			local offset = style.offset + style.spread * noise(math.cos(angle) * 7, math.sin(angle) * 7, t * 3 + i * 9)
			attachment.Position = point + outward * self.size * offset

			local beam = bolt.beams[j]
			beam.Enabled = self.visible
			beam.Width0 = style.width * self.thickness[j * 2]
			beam.Width1 = style.width * self.thickness[j * 2 % POINTS + 2]
		end
	end
end

-- open: how far the portal is open, from 0 to 1 on each axis
function Rip:update(open, t)
	self.visible = open.X > 0.004 and open.Y > 0.03
	self.halfHeight = HALF_HEIGHT * open.Y
	self.size = math.min(open.Y, 0.35 + open.X * 0.65)
	self:updateSides(open, t)
	self:updatePoints()

	for i = 1, POINTS do
		local angle = i / POINTS * math.pi * 2
		self.thickness[i] = self.size * (1 + 0.8 * noise(math.cos(angle) * 5, math.sin(angle) * 5, t * 2.2))

		-- two bright pulses chasing each other around the edge
		local distance = math.abs((i / POINTS * 2 - t * 0.9) % 1 - 0.5) * 2
		self.pulse[i] = self.size * math.max(0, 1 - (1 - distance) * 7) ^ 1.5
	end
	if not self.skipLightning then
		self:updateLightning(t)
	end
end

-- a point on the edge and the direction pointing away from the portal
function Rip:getEdge(i)
	local tangent = self.points[i % POINTS + 1] - self.points[(i - 2) % POINTS + 1]
	local outward = if tangent.Magnitude > 1e-4 then Vector3.new(-tangent.Y, tangent.X, 0).Unit else Vector3.yAxis
	return self.points[i], outward
end

-- left and right edge at a height, or nil outside the portal
function Rip:getSpan(y)
	local u = (1 - y / self.halfHeight) / 2 * (SMOOTHED - 1) + 1
	if u < 1 or u > SMOOTHED then
		return nil
	end
	local i = math.min(math.floor(u), SMOOTHED - 1)
	local f = u - i
	return self.left[i] + (self.left[i + 1] - self.left[i]) * f, self.right[i] + (self.right[i + 1] - self.right[i]) * f
end

return Rip
