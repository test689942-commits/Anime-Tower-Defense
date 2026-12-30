--!strict
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Themes = require(script.Parent.Parent:WaitForChild("Themes"))

type Theme = Themes.Theme
type AnimStyle = Themes.AnimStyle

export type Options = {
	FontFace: Font?,
	BaseTextSize: number?,
	MinTextSize: number?,
	MaxWidthRatio: number?,
	ShadowOffsetY: number?,
	StrokeThickness: number?,
	LayoutOrder: number?,
	GlowImage: string?,
	ShowGlow: boolean?,
	AnimStyle: AnimStyle?,
}

type CharSlot = {
	Char: string,
	Frame: Frame,
	Shadow: TextLabel,
	ShadowGrad: UIGradient,
	ShadowStrokeGrad: UIGradient,
	Main: TextLabel,
	MainGrad: UIGradient,
	OutlineGrad: UIGradient,
}

type MotionFn = (t: number, i: number, n: number, amp: number, spd: number, phase: number) -> (number, number, number)

local DEFAULT_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Normal)
local DEFAULT_GLOW = "rbxassetid://121518211189771"
local WHITE = Color3.new(1, 1, 1)

local MOTIONS: { [string]: MotionFn } = {
	Wave = function(t, i, _, amp, spd, phase)
		return 0, math.sin(t * spd - (i - 1) * phase) * amp, 0
	end,
	Bounce = function(t, i, _, amp, spd, phase)
		local s = math.sin(t * (spd * 0.9) - (i - 1) * phase)
		return 0, -math.abs(s) * (amp * 1.45) + (amp * 0.45), 0
	end,
	Float = function(t, i, _, amp, spd, phase)
		local p = t * (spd * 0.65) - (i - 1) * (phase * 1.1)
		return 0, math.sin(p) * (amp * 1.1), math.cos(p) * 5.5
	end,
	Pulse = function(t, i, _, amp, spd, phase)
		local r = math.sin(t * (spd * 1.05) - (i - 1) * phase)
		if r > 0 then
			return 0, -(r ^ 3) * (amp * 1.7), math.cos(i * 1.7) * (r ^ 2) * 5
		end
		return 0, 0, 0
	end,
	Wiggle = function(t, i, _, amp, spd, phase)
		local p = t * (spd * 1.35) - (i - 1) * (phase * 1.25)
		return 0, math.cos(p * 2) * (amp * 0.45), math.sin(p) * 9.5
	end,
	Jitter = function(t, i, _, amp, spd)
		local k = t * (spd * 3.2) + i * 13.37
		return math.sin(k * 2.1) * (amp * 0.42), math.cos(k * 2.7 + i) * (amp * 0.55), math.sin(k * 1.9) * 4.0
	end,
	Swing = function(t, i, _, amp, spd, phase)
		local p = t * (spd * 0.9) - (i - 1) * phase
		return math.cos(p) * (amp * 0.6), math.sin(p) * (amp * 0.95), math.cos(p) * 6.0
	end,
	Ripple = function(t, i, n, amp, spd)
		local cycle = (t * (spd / 4.0)) % 2.6
		local start = ((i - 1) / math.max(n, 1)) * 0.75
		local u = (cycle - start) / 0.42
		if u > 0 and u < 1 then
			return 0, -math.sin(u * math.pi) * (amp * 1.65), math.sin(u * math.pi * 2) * 4.5
		end
		return 0, 0, 0
	end,
	None = function()
		return 0, 0, 0
	end,
}

-- Cached glyph measurements avoid repeated TextService calls across rows and resizes
local glyphWidthCache: { [string]: number } = {}
local measureParams = Instance.new("GetTextBoundsParams")
measureParams.Width = 500

local function getCharWidth(char: string, font: Font, size: number): number
	if char == " " then
		return math.max(math.floor(size * 0.34), 3)
	end
	local key = font.Family .. "|" .. tostring(font.Weight.Value) .. "|" .. tostring(size) .. "|" .. char
	local cached = glyphWidthCache[key]
	if cached then
		return cached
	end

	measureParams.Text = char
	measureParams.Font = font
	measureParams.Size = size
	local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, measureParams)
	local width = if ok and bounds.X > 0 then math.ceil(bounds.X) + 1 else math.max(math.ceil(size * 0.65), 6)
	glyphWidthCache[key] = width
	return width
end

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

local function attachGradientStroke(label: TextLabel, thickness: number): UIGradient
	local stroke = Instance.new("UIStroke")
	stroke.Name = "TextOutline"
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Color = WHITE
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Thickness = thickness

	local grad = Instance.new("UIGradient")
	grad.Name = "OutlineGradient"
	grad.Parent = stroke
	stroke.Parent = label
	return grad
end

local WaveText = {}
WaveText.__index = WaveText

export type WaveText = typeof(setmetatable({} :: {
	Container: Frame,
	_parent: GuiObject,
	_charsHolder: Frame,
	_glowImage: ImageLabel?,
	_glowGrad: UIGradient?,
	_text: string,
	_theme: Theme,
	_animOverride: AnimStyle?,
	_font: Font,
	_baseSize: number,
	_minSize: number,
	_maxWidthRatio: number,
	_shadowOffset: number,
	_strokeThick: number,
	_slots: { CharSlot },
	_sizeConn: RBXScriptConnection?,
	_destroyed: boolean,
}, WaveText))

local activeSet: { [WaveText]: boolean } = {}
local activeCount = 0
local stepConn: RBXScriptConnection? = nil
local originTime = os.clock()

local function updateAll()
	local elapsed = os.clock() - originTime
	for instance in activeSet do
		if not instance._destroyed and isVisibleInTree(instance.Container) then
			instance:_step(elapsed)
		end
	end
end

local function track(instance: WaveText)
	if activeSet[instance] then
		return
	end
	activeSet[instance] = true
	activeCount += 1
	if not stepConn then
		stepConn = RunService.RenderStepped:Connect(updateAll)
	end
end

local function untrack(instance: WaveText)
	if not activeSet[instance] then
		return
	end
	activeSet[instance] = nil
	activeCount -= 1
	if activeCount <= 0 and stepConn then
		stepConn:Disconnect()
		stepConn = nil
		activeCount = 0
	end
end

function WaveText.new(parent: GuiObject, text: string, theme: Theme, options: Options?): WaveText
	local opts = options or {}

	local container = Instance.new("Frame")
	container.Name = "WaveTextContainer"
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Size = UDim2.new(0, 60, 1, 0)
	container.LayoutOrder = opts.LayoutOrder or 1

	local glowImg: ImageLabel? = nil
	local glowGrad: UIGradient? = nil
	if opts.ShowGlow ~= false then
		local glowClip = Instance.new("Frame")
		glowClip.Name = "GlowClip"
		glowClip.BackgroundTransparency = 1
		glowClip.BorderSizePixel = 0
		glowClip.AnchorPoint = Vector2.new(0.5, 0.5)
		glowClip.Position = UDim2.fromScale(0.5, 0.5)
		glowClip.Size = UDim2.new(1, 10, 0.92, 0)
		glowClip.ClipsDescendants = true
		glowClip.ZIndex = 1
		glowClip.Parent = container

		local img = Instance.new("ImageLabel")
		img.Name = "NameGlow"
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.Size = UDim2.fromScale(1, 1)
		img.Image = opts.GlowImage or DEFAULT_GLOW
		img.ImageColor3 = WHITE
		img.ImageTransparency = if theme.Sparkles then 0.18 else 0.55
		img.ScaleType = Enum.ScaleType.Stretch

		local grad = Instance.new("UIGradient")
		grad.Name = "GlowGradient"
		grad.Color = Themes.ToColorSequence(theme.Colors)
		grad.Parent = img
		img.Parent = glowClip

		glowImg = img
		glowGrad = grad
	end

	local charsHolder = Instance.new("Frame")
	charsHolder.Name = "CharsHolder"
	charsHolder.BackgroundTransparency = 1
	charsHolder.BorderSizePixel = 0
	charsHolder.Size = UDim2.fromScale(1, 1)
	charsHolder.ZIndex = 2

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = charsHolder

	charsHolder.Parent = container
	container.Parent = parent

	local self = setmetatable({
		Container = container,
		_parent = parent,
		_charsHolder = charsHolder,
		_glowImage = glowImg,
		_glowGrad = glowGrad,
		_text = text,
		_theme = theme,
		_animOverride = opts.AnimStyle,
		_font = opts.FontFace or DEFAULT_FONT,
		_baseSize = opts.BaseTextSize or 15,
		_minSize = opts.MinTextSize or 9,
		_maxWidthRatio = opts.MaxWidthRatio or 0.84,
		_shadowOffset = opts.ShadowOffsetY or 1.6,
		_strokeThick = opts.StrokeThickness or 1.7,
		_slots = {},
		_sizeConn = nil :: RBXScriptConnection?,
		_destroyed = false,
	}, WaveText)

	self:_rebuild()
	self:_step(os.clock() - originTime)

	self._sizeConn = parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if not self._destroyed then
			self:_fit()
		end
	end)

	track(self)
	return self
end

function WaveText._clear(self: WaveText)
	for _, slot in ipairs(self._slots) do
		slot.Frame:Destroy()
	end
	table.clear(self._slots)
end

function WaveText._fit(self: WaveText)
	local slots = self._slots
	if #slots == 0 then
		self.Container.Size = UDim2.new(0, 0, 1, 0)
		return
	end

	local parentSize = self._parent.AbsoluteSize
	local size = self._baseSize
	if parentSize.Y > 4 then
		size = math.clamp(math.floor(parentSize.Y * 0.54), self._minSize, self._baseSize)
	end

	local function apply(px: number): number
		local width = 0
		for _, slot in ipairs(slots) do
			local w = getCharWidth(slot.Char, self._font, px)
			slot.Frame.Size = UDim2.new(0, w, 1, 0)
			slot.Shadow.TextSize = px
			slot.Main.TextSize = px
			width += w
		end
		return width
	end

	local totalWidth = apply(size)
	if parentSize.X > 16 then
		local budget = math.max(parentSize.X * self._maxWidthRatio, 36)
		if totalWidth > budget and size > self._minSize then
			local shrunk = math.clamp(math.floor(size * (budget / totalWidth)), self._minSize, size)
			if shrunk < size then
				totalWidth = apply(shrunk)
			end
		end
	end

	self.Container.Size = UDim2.new(0, totalWidth, 1, 0)
end

function WaveText._rebuild(self: WaveText)
	self:_clear()

	local idx = 0
	for first, last in utf8.graphemes(self._text) do
		idx += 1
		local char = string.sub(self._text, first, last)

		local slotFrame = Instance.new("Frame")
		slotFrame.Name = string.format("Char_%02d", idx)
		slotFrame.LayoutOrder = idx
		slotFrame.BackgroundTransparency = 1
		slotFrame.BorderSizePixel = 0
		slotFrame.Size = UDim2.new(0, 10, 1, 0)

		local shadow = Instance.new("TextLabel")
		shadow.Name = "Shadow"
		shadow.BackgroundTransparency = 1
		shadow.BorderSizePixel = 0
		shadow.AnchorPoint = Vector2.new(0.5, 0.5)
		shadow.Position = UDim2.new(0.5, 0, 0.5, self._shadowOffset)
		shadow.Size = UDim2.fromScale(1, 1)
		shadow.ZIndex = 1
		shadow.FontFace = self._font
		shadow.Text = char
		shadow.TextSize = self._baseSize
		shadow.TextColor3 = WHITE

		local shadowGrad = Instance.new("UIGradient")
		shadowGrad.Parent = shadow
		local shadowStrokeGrad = attachGradientStroke(shadow, self._strokeThick)
		shadow.Parent = slotFrame

		local main = Instance.new("TextLabel")
		main.Name = "Main"
		main.BackgroundTransparency = 1
		main.BorderSizePixel = 0
		main.AnchorPoint = Vector2.new(0.5, 0.5)
		main.Position = UDim2.fromScale(0.5, 0.5)
		main.Size = UDim2.fromScale(1, 1)
		main.ZIndex = 2
		main.FontFace = self._font
		main.Text = char
		main.TextSize = self._baseSize
		main.TextColor3 = WHITE

		local mainGrad = Instance.new("UIGradient")
		mainGrad.Parent = main
		local outlineGrad = attachGradientStroke(main, self._strokeThick)
		main.Parent = slotFrame

		slotFrame.Parent = self._charsHolder

		table.insert(self._slots, {
			Char = char,
			Frame = slotFrame,
			Shadow = shadow,
			ShadowGrad = shadowGrad,
			ShadowStrokeGrad = shadowStrokeGrad,
			Main = main,
			MainGrad = mainGrad,
			OutlineGrad = outlineGrad,
		})
	end

	self:_fit()
end

function WaveText._step(self: WaveText, elapsed: number)
	local slots = self._slots
	local count = #slots
	if count == 0 then
		return
	end

	local theme = self._theme
	local amp = theme.Amplitude
	local spd = theme.WaveSpeed
	local phase = theme.PhaseStep
	local gSpd = theme.GradientSpeed
	local colors = theme.Colors
	local outlineDark = theme.OutlineDarkness
	local shadowDark = math.min(outlineDark + 0.14, 0.90)
	local shadowOff = self._shadowOffset
	local inv = 1 / count

	local style: string = self._animOverride or theme.AnimStyle
	local motionFn = MOTIONS[style] or MOTIONS.Wave

	for i = 1, count do
		local slot = slots[i]
		local ox, oy, rot = 0, 0, 0
		if amp > 0 and style ~= "None" then
			ox, oy, rot = motionFn(elapsed, i, count, amp, spd, phase)
		end

		slot.Main.Position = UDim2.new(0.5, ox, 0.5, oy)
		slot.Main.Rotation = rot
		slot.Shadow.Position = UDim2.new(0.5, ox, 0.5, oy + shadowOff)
		slot.Shadow.Rotation = rot

		local c0 = Themes.Sample(colors, (i - 1) * inv - elapsed * gSpd)
		local c1 = Themes.Sample(colors, i * inv - elapsed * gSpd)
		slot.MainGrad.Color = ColorSequence.new(c0, c1)
		slot.OutlineGrad.Color = ColorSequence.new(Themes.Darken(c0, outlineDark), Themes.Darken(c1, outlineDark))

		local deepSeq = ColorSequence.new(Themes.Darken(c0, shadowDark), Themes.Darken(c1, shadowDark))
		slot.ShadowGrad.Color = deepSeq
		slot.ShadowStrokeGrad.Color = deepSeq
	end

	if self._glowGrad then
		local t = -elapsed * gSpd
		self._glowGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Themes.Sample(colors, t)),
			ColorSequenceKeypoint.new(0.5, Themes.Sample(colors, 0.5 + t)),
			ColorSequenceKeypoint.new(1, Themes.Sample(colors, 1.0 + t)),
		})
	end
end

function WaveText.SetText(self: WaveText, text: string)
	if self._destroyed or self._text == text then
		return
	end
	self._text = text
	self:_rebuild()
	self:_step(os.clock() - originTime)
end

function WaveText.SetTheme(self: WaveText, theme: Theme)
	if self._destroyed then
		return
	end
	self._theme = theme
	if self._glowImage then
		self._glowImage.ImageTransparency = if theme.Sparkles then 0.18 else 0.55
	end
	self:_step(os.clock() - originTime)
end

function WaveText.SetAnimStyle(self: WaveText, style: AnimStyle?)
	if self._destroyed then
		return
	end
	self._animOverride = style
	self:_step(os.clock() - originTime)
end

function WaveText.Destroy(self: WaveText)
	if self._destroyed then
		return
	end
	self._destroyed = true
	untrack(self)
	if self._sizeConn then
		self._sizeConn:Disconnect()
		self._sizeConn = nil
	end
	self:_clear()
	self.Container:Destroy()
end

return WaveText
