--!strict
local RunService = game:GetService("RunService")

local Themes = require(script.Parent.Parent:WaitForChild("Themes"))

type Theme = Themes.Theme

type Particle = {
	Image: ImageLabel,
	Grad: UIGradient,
	Age: number,
	Life: number,
	X: number,
	Y: number,
	DriftY: number,
	MaxPx: number,
	BaseRot: number,
	RotSpeed: number,
	Phase: number,
}

local WHITE = Color3.new(1, 1, 1)
local rng = Random.new()

local function isVisibleInTree(gui: GuiObject): boolean
	local node: Instance? = gui
	while node do
		if node:IsA("GuiObject") then
			if not node.Visible then
				return false
			end
		elseif node:IsA("LayerCollector") then
			return node.Enabled
		end
		node = node.Parent
	end
	return false
end

local SparkleEmitter = {}
SparkleEmitter.__index = SparkleEmitter

export type SparkleEmitter = typeof(setmetatable({} :: {
	Container: Frame,
	_theme: Theme,
	_particles: { Particle },
	_destroyed: boolean,
}, SparkleEmitter))

local activeSet: { [SparkleEmitter]: boolean } = {}
local activeCount = 0
local stepConn: RBXScriptConnection? = nil

local function stepAll(dt: number)
	local clamped = math.min(dt, 0.05)
	for emitter in activeSet do
		if not emitter._destroyed and emitter._theme.Sparkles and isVisibleInTree(emitter.Container) then
			emitter:_step(clamped)
		end
	end
end

local function track(emitter: SparkleEmitter)
	if activeSet[emitter] then
		return
	end
	activeSet[emitter] = true
	activeCount += 1
	if not stepConn then
		stepConn = RunService.RenderStepped:Connect(stepAll)
	end
end

local function untrack(emitter: SparkleEmitter)
	if not activeSet[emitter] then
		return
	end
	activeSet[emitter] = nil
	activeCount -= 1
	if activeCount <= 0 and stepConn then
		stepConn:Disconnect()
		stepConn = nil
		activeCount = 0
	end
end

function SparkleEmitter.new(parent: GuiObject, assetsFolder: Folder, theme: Theme, count: number?): SparkleEmitter
	local templates: { ImageLabel } = {}
	for _, child in ipairs(assetsFolder:GetChildren()) do
		if child:IsA("ImageLabel") then
			table.insert(templates, child)
		end
	end

	local container = Instance.new("Frame")
	container.Name = "SparkleLayer"
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Size = UDim2.fromScale(1, 1)
	container.ZIndex = 4
	container.Parent = parent

	local self = setmetatable({
		Container = container,
		_theme = theme,
		_particles = {} :: { Particle },
		_destroyed = false,
	}, SparkleEmitter)

	local total = count or 5
	if #templates > 0 then
		for i = 1, total do
			local img = templates[((i - 1) % #templates) + 1]:Clone()
			img.Name = "Sparkle_" .. tostring(i)
			img.AnchorPoint = Vector2.new(0.5, 0.5)
			img.ScaleType = Enum.ScaleType.Fit
			img.ImageColor3 = WHITE
			img.ImageTransparency = 1
			img.Visible = theme.Sparkles

			local grad = img:FindFirstChildOfClass("UIGradient")
			if not grad then
				grad = Instance.new("UIGradient")
				grad.Name = "SparkleGradient"
				grad.Parent = img
			end
			img.Parent = container

			local p: Particle = {
				Image = img,
				Grad = grad :: UIGradient,
				Age = 0,
				Life = 1.5,
				X = 0.5,
				Y = 0.5,
				DriftY = -0.25,
				MaxPx = 10,
				BaseRot = 0,
				RotSpeed = 40,
				Phase = 0,
			}
			self:_respawn(p, (i - 1) / total)
			table.insert(self._particles, p)
		end
	end

	track(self)
	return self
end

function SparkleEmitter._applyGradient(self: SparkleEmitter, p: Particle)
	local colors = self._theme.Colors
	local c0 = Themes.Brighten(Themes.Sample(colors, p.Phase), 0.30)
	local c1 = Themes.Brighten(Themes.Sample(colors, p.Phase + 0.35), 0.12)
	p.Grad.Color = ColorSequence.new(c0, c1)
	p.Grad.Rotation = rng:NextNumber(0, 360)
end

function SparkleEmitter._respawn(self: SparkleEmitter, p: Particle, initialAlpha: number?)
	local life = rng:NextNumber(1.1, 2.2)
	p.Life = life
	p.Age = if initialAlpha then initialAlpha * life else 0
	p.X = rng:NextNumber(0.02, 0.98)
	p.Y = rng:NextNumber(0.18, 0.86)
	p.DriftY = -rng:NextNumber(0.18, 0.34)
	p.MaxPx = rng:NextNumber(7, 12)
	p.BaseRot = rng:NextNumber(0, 360)
	p.RotSpeed = rng:NextNumber(-55, 55)
	p.Phase = rng:NextNumber(0, 1)
	self:_applyGradient(p)
end

function SparkleEmitter._step(self: SparkleEmitter, dt: number)
	for _, p in ipairs(self._particles) do
		p.Age += dt
		if p.Age >= p.Life then
			self:_respawn(p, 0)
		end
		local alpha = math.clamp(p.Age / p.Life, 0, 1)
		local pulse = math.sin(alpha * math.pi)
		local px = math.max(2, math.floor(p.MaxPx * (0.35 + 0.65 * pulse)))

		p.Image.Size = UDim2.fromOffset(px, px)
		p.Image.Position = UDim2.fromScale(p.X, p.Y + p.DriftY * alpha)
		p.Image.Rotation = p.BaseRot + p.RotSpeed * p.Age
		p.Grad.Rotation = (p.Grad.Rotation + 90 * dt) % 360
		p.Image.ImageTransparency = 1 - (pulse * 0.94)
	end
end

function SparkleEmitter.SetTheme(self: SparkleEmitter, theme: Theme)
	if self._destroyed then
		return
	end
	self._theme = theme
	for _, p in ipairs(self._particles) do
		p.Image.Visible = theme.Sparkles
		self:_applyGradient(p)
	end
end

function SparkleEmitter.Destroy(self: SparkleEmitter)
	if self._destroyed then
		return
	end
	self._destroyed = true
	untrack(self)
	table.clear(self._particles)
	self.Container:Destroy()
end

return SparkleEmitter
