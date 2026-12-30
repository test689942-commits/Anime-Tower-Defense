-- The view of space inside the portal, drawn on a SurfaceGui.
-- The picture is cut into rows and each row is clipped to the rip, which is what gives the hole its jagged shape.
-- Roblox doesn't clip rotated images, so nothing inside the rows can be rotated.
local Emit = require(script.Parent.Emit)
local Rip = require(script.Parent.Rip)
local Textures = require(script.Parent.Textures)

local rgb = Color3.fromRGB

local SIZE = 26
local PIXELS_PER_STUD = 60
local ROWS = 72
local ROWS_PER_BLOCK = 8
local BLACK = rgb(1, 0, 9)
local STAR_COUNT = 70
local STAR_DEPTH = 12

local OUTLINE = {
	{ width = 3.6, color = rgb(100, 10, 200), transparency = 0.91, zIndex = -1, step = 2 },
	{ width = 1.05, color = rgb(150, 30, 245), transparency = 0.87, zIndex = 80, step = 1 },
	{ width = 0.62, color = rgb(200, 70, 255), transparency = 0.6, zIndex = 81, step = 1 },
	{ width = 0.33, color = rgb(255, 205, 255), transparency = 0.25, zIndex = 82, step = 1, isCore = true },
}

-- dimmer copies of the outline further back, which look like the walls of the tear
local WALLS = {
	{ width = 1.3, color = rgb(120, 25, 215), transparency = 0.86, zIndex = 29, depth = 2.6 },
	{ width = 1.1, color = rgb(70, 20, 170), transparency = 0.9, zIndex = 28, depth = 5.4 },
}

-- slide: how fast a star layer drifts sideways, nearer layers move faster
local LAYERS = {
	{ texture = "nebulaGrey", color = rgb(110, 145, 235), transparency = 0.3, position = Vector3.new(-2.7, 2.4, 7), size = 10.2, drift = 0.27 },
	{ texture = "nebula", color = rgb(95, 120, 220), transparency = 0.5, position = Vector3.new(-1.62, 3.4, 9), size = 10.8, drift = -0.27 },
	{ texture = "nebulaGrey", color = rgb(85, 125, 255), transparency = 0.05, position = Vector3.new(-2.7, -3.2, 6), size = 6.6, drift = -0.27 },
	{ texture = "nebulaGrey", color = rgb(175, 75, 255), transparency = 0, position = Vector3.new(2.16, -3, 7), size = 7.8, drift = 0.27 },
	{ texture = "nebula", color = rgb(150, 70, 255), transparency = 0.25, position = Vector3.new(3.24, 0.4, 9), size = 7.2, drift = 0.18 },
	{ texture = "darkSmoke", color = rgb(1, 0, 8), transparency = 0.35, position = Vector3.new(0.675, 0.3, 5.5), size = 6, drift = 0.27 },
	{ texture = "starsSmall", color = rgb(190, 185, 230), transparency = 0.25, position = Vector3.new(0, 0, 12), size = 24, slide = 0.12 },
	{ texture = "starsMedium", color = rgb(215, 205, 255), transparency = 0.2, position = Vector3.new(1.35, 0, 6), size = 16.8, slide = 0.35 },
	{ texture = "starsBright", color = rgb(255, 245, 255), transparency = 0.1, position = Vector3.new(0, 0, 3), size = 13.2, slide = 0.7 },
}

local SHOOTING_STARS = {
	{ time = 0.95, x = 2.6, y = 2.7 },
	{ time = 1.45, x = 0.6, y = -0.2 },
	{ time = 2.7, x = 2.9, y = 1.4 },
}
local SHOOTING_STAR_TIME = 0.3

local Space = {}
Space.__index = Space

local function createImage(parent, textureName, color, transparency, zIndex)
	local texture = Textures[textureName]
	local image = Instance.new("ImageLabel")
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.BackgroundTransparency = 1
	image.Image = texture.id
	image.ImageColor3 = color
	image.ImageTransparency = transparency
	image.ZIndex = zIndex
	if texture.grid > 0 then
		local cell = Vector2.one * 1024 / texture.grid
		image.ImageRectSize = cell
		image.ImageRectOffset = cell * math.floor(texture.grid * 0.4)
	end
	image.Parent = parent
	return image
end

-- an empty frame whose corner sits in the middle of the portal, so children can be placed around it
local function createLayer(parent, zIndex)
	local layer = Instance.new("Frame")
	layer.BackgroundTransparency = 1
	layer.Position = UDim2.fromScale(0.5, 0.5)
	layer.Size = UDim2.new()
	layer.ZIndex = zIndex
	layer.Parent = parent
	return layer
end

local function place(image, x, y, width, height)
	image.Position = UDim2.fromOffset(x * PIXELS_PER_STUD, -y * PIXELS_PER_STUD)
	image.Size = UDim2.fromOffset(width * PIXELS_PER_STUD, (height or width) * PIXELS_PER_STUD)
end

function Space.new(parent, rip)
	local self = setmetatable({}, Space)
	self.part = Emit.part(parent, "Portal", Vector3.new(SIZE, SIZE, 0.05))

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.one * SIZE * PIXELS_PER_STUD
	gui.Brightness = 1.9
	gui.LightInfluence = 0
	gui.ClipsDescendants = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = self.part
	self.gui = gui

	self:createRows()
	self:createOutline()
	self:createStars()
	self:preload(rip)
	return self
end

function Space:createRows()
	self.rows = {}
	for i = 1, ROWS do
		local backing = Instance.new("Frame")
		backing.BackgroundColor3 = BLACK
		backing.BorderSizePixel = 0
		backing.ZIndex = 0
		backing.Parent = self.gui

		local frame = Instance.new("Frame")
		frame.BackgroundTransparency = 1
		frame.ClipsDescendants = true
		frame.ZIndex = 1
		frame.Parent = self.gui
		self.rows[i] = { frame = frame, content = createLayer(frame, 1), backing = backing, images = {} }
	end

	-- larger pieces over the middle hide the seams between rows
	self.blocks = {}
	for first = 1, ROWS, ROWS_PER_BLOCK do
		local frame = Instance.new("CanvasGroup")
		frame.BackgroundColor3 = BLACK
		frame.BorderSizePixel = 0
		frame.ZIndex = 2
		frame.Parent = self.gui
		table.insert(self.blocks, { frame = frame, content = createLayer(frame, 1), first = first, last = first + ROWS_PER_BLOCK - 1, images = {} })
	end
end

function Space:createOutline()
	local function createDabs(style, step)
		local dabs = {}
		local layer = createLayer(self.gui, style.zIndex)
		for i = 1, Rip.POINTS, step do
			table.insert(dabs, { image = createImage(layer, "glow", style.color, style.transparency, 1), point = i, style = style })
		end
		return dabs
	end

	self.outline, self.walls = {}, {}
	for i, style in OUTLINE do
		self.outline[i] = createDabs(style, style.step)
	end
	for i, style in WALLS do
		self.walls[i] = createDabs(style, 3)
	end
end

function Space:createStars()
	local layer = createLayer(self.gui, 3)
	local random = Random.new(7)

	self.stars = {}
	for i = 1, STAR_COUNT do
		local color = if random:NextInteger(1, 4) == 1 then rgb(190, 205, 255) else rgb(255, 255, 255)
		self.stars[i] = {
			image = createImage(layer, "glow", color, 0, 40),
			x = random:NextNumber(-8, 8),
			y = random:NextNumber(-8, 8),
			depth = random:NextNumber(0, STAR_DEPTH),
			size = random:NextNumber(0.08, 0.2),
			phase = random:NextNumber(0, 6),
		}
	end

	self.shootingStars = {}
	for i in SHOOTING_STARS do
		local image = createImage(layer, "glow", rgb(225, 235, 255), 1, 50)
		image.Rotation = -28
		self.shootingStars[i] = image
	end
end

-- Images load the first time they are drawn, so draw everything once at a tiny size before the portal opens
function Space:preload(rip)
	rip:update(Vector2.one, 0)
	self:update(rip, 0, Vector3.new(0, 0, -40), 0, 0, 0)
	rip:update(Vector2.zero, 0)
	self.part.Size = Vector3.one * 0.05
	self.opened = false
end

local function setBounds(slice, left, right, y, height, overlap)
	-- whole pixels only, otherwise thin lines show between the rows
	local x = math.round(left * PIXELS_PER_STUD)
	local width = math.max(math.round(right * PIXELS_PER_STUD) - x, 0)
	local top = math.round((-y - height / 2) * PIXELS_PER_STUD)
	local bottom = math.round((-y + height / 2) * PIXELS_PER_STUD)

	slice.y = y
	slice.reach = height / 2
	slice.frame.Position = UDim2.new(0.5, x, 0.5, top)
	slice.frame.Size = UDim2.fromOffset(width, bottom - top + overlap)
	slice.content.Position = UDim2.fromOffset(-x, -top)
	if slice.backing then
		slice.backing.Position = slice.frame.Position
		slice.backing.Size = UDim2.fromOffset(width, bottom - top + 2)
	end
end

function Space:updateRows(rip)
	local rowHeight = rip.halfHeight * 2 / ROWS
	for i, row in self.rows do
		local y = rip.halfHeight - (i - 0.5) * rowHeight
		row.left, row.right = rip:getSpan(y)
		setBounds(row, row.left, row.right, y, rowHeight, 1)
	end
	for _, block in self.blocks do
		local left, right = -math.huge, math.huge
		for i = block.first, block.last do
			left = math.max(left, self.rows[i].left)
			right = math.min(right, self.rows[i].right)
		end
		local y = rip.halfHeight - (block.first + block.last - 1) / 2 * rowHeight
		setBounds(block, left, math.max(left, right), y, ROWS_PER_BLOCK * rowHeight, 0)
	end
end

function Space:updateOutline(rip)
	for _, dabs in self.outline do
		for _, dab in dabs do
			local point = rip.points[dab.point]
			local thickness, pulse = rip.thickness[dab.point], rip.pulse[dab.point]
			if dab.style.isCore then
				thickness = math.max(thickness, rip.size) + pulse * 1.1
			else
				thickness += pulse * 0.5
			end
			place(dab.image, point.X, point.Y, thickness * dab.style.width)
		end
	end
end

function Space:updateWalls(rip, eyeDistance, shiftX, shiftY)
	for _, dabs in self.walls do
		for _, dab in dabs do
			local point, depth = rip.points[dab.point], dab.style.depth
			local scale = eyeDistance / (eyeDistance + depth)
			local limit = (1 - scale) * 4
			local x = point.X * scale + math.clamp(shiftX * depth, -limit, limit)
			local y = point.Y * scale + math.clamp(shiftY * depth, -limit, limit)
			place(dab.image, x, y, rip.thickness[dab.point] * dab.style.width)
		end
	end
end

function Space:updateLayers(t, project, shiftX, shiftY)
	for i, layer in LAYERS do
		local position = layer.position
		local drift = layer.drift or 0
		local x, y, size = project(
			position.X + shiftX * position.Z + (layer.slide or 0) * (if t < 4 then 1.6 - t else -2.4 - math.sin((t - 4) * 0.4) * 2.5) + math.sin(t * 1.1 + i) * drift,
			position.Y + shiftY * position.Z + math.cos(t * 0.9 + i * 2) * drift,
			position.Z,
			layer.size
		)
		for _, slices in { self.rows, self.blocks } do
			for _, slice in slices do
				local image = slice.images[i]
				local isTouching = math.abs(slice.y - y) < size / 2 + slice.reach + 0.15
				if isTouching then
					if not image then
						image = createImage(slice.content, layer.texture, layer.color, layer.transparency, i)
						slice.images[i] = image
					end
					place(image, x, y, size)
				end
				if image then
					image.Visible = isTouching
				end
			end
		end
	end
end

function Space:updateStars(rip, t, project, turn, shiftY)
	for _, star in self.stars do
		local depth = (star.depth - t * 1.5) % STAR_DEPTH
		local x, y, size = project((star.x + turn * 0.38 * depth + 8) % 16 - 8, star.y + shiftY * depth, depth, star.size)
		local left, right = rip:getSpan(y)
		local margin = 0.12 + size * 0.3
		local isInside = left ~= nil and x > left + margin and x < right - margin and math.abs(y) < rip.halfHeight - margin
		star.image.Visible = isInside
		if isInside then
			local fade = math.clamp((STAR_DEPTH - depth) / 3, 0, 1) * math.clamp(depth / 1.2, 0, 1)
			local twinkle = 0.75 + 0.25 * math.sin(t * 9 + star.phase)
			star.image.ImageTransparency = 1 - fade * twinkle
			place(star.image, x, y, size)
		end
	end
end

function Space:updateShootingStars(rip, t, pull)
	for i, star in SHOOTING_STARS do
		local image = self.shootingStars[i]
		local progress = (t - star.time) / SHOOTING_STAR_TIME
		local x, y = star.x - progress * 4.2, star.y - progress * 2.2
		local left, right = rip:getSpan(y)
		image.Visible = progress > 0 and progress < 1 and pull == 0 and left ~= nil and x > left + 1.1 and x < right - 1.1
		if image.Visible then
			local strength = math.sin(progress * math.pi)
			image.ImageTransparency = 1 - strength
			place(image, x, y, 2.1 * strength, 0.2)
		end
	end
end

-- eye: camera position relative to the part
-- pull: 0 to 1, sucks everything into the middle
-- turn, lean: how far the portal has rotated since it opened, which slides the layers for depth
function Space:update(rip, t, eye, pull, turn, lean)
	if not rip.visible then
		if self.opened then
			self.gui.Enabled = false
		end
		return
	end
	self.gui.Enabled = true
	if not self.opened then
		self.opened = true
		self.part.Size = Vector3.new(SIZE, SIZE, 0.05)
	end

	local eyeX, eyeY, eyeDistance = -eye.X, eye.Y, math.max(-eye.Z, 1)
	local function project(x, y, depth, size)
		local scale = eyeDistance / (eyeDistance + depth)
		return (eyeX + (x - eyeX) * scale) * (1 - pull), (eyeY + (y - eyeY) * scale) * (1 - pull), size * scale * (1 - pull * 0.7)
	end
	local shiftX, shiftY = math.sin(turn) * 0.38, math.sin(lean) * 0.3

	self:updateRows(rip)
	self:updateOutline(rip)
	self:updateWalls(rip, eyeDistance, shiftX, shiftY)
	self:updateStars(rip, t, project, turn, shiftY)
	self:updateShootingStars(rip, t, pull)

	-- the clouds move slowly, so every other frame is enough
	self.skipLayers = not self.skipLayers
	if self.skipLayers or pull > 0 then
		self:updateLayers(t, project, shiftX, shiftY)
	end
end

return Space
