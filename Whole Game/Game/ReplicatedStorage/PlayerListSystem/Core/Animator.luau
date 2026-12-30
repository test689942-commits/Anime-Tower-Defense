--!strict
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Parent:WaitForChild("Config"))

local Animator = {}

local HEADER_OPEN_POS = TweenInfo.new(0.36, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
local HEADER_OPEN_FADE = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local HEADER_CLOSE = TweenInfo.new(0.20, Enum.EasingStyle.Cubic, Enum.EasingDirection.In)

local ROW_OPEN_POS = TweenInfo.new(0.42, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
local ROW_OPEN_SCALE = TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local ROW_OPEN_FADE = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local ROW_CLOSE_POS = TweenInfo.new(0.22, Enum.EasingStyle.Cubic, Enum.EasingDirection.In)
local ROW_CLOSE_FADE = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local POPUP_OPEN_POS = TweenInfo.new(0.34, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
local POPUP_OPEN_SCALE = TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local POPUP_OPEN_FADE = TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POPUP_MOVE_POS = TweenInfo.new(0.28, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
local POPUP_MOVE_SCALE = TweenInfo.new(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local POPUP_CLOSE = TweenInfo.new(0.20, Enum.EasingStyle.Cubic, Enum.EasingDirection.In)

local TAP_DOWN = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TAP_UP = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local activeTweens: { [Instance]: { Tween } } = {}
local listToken = 0
local popupToken = 0

local function cancelTweens(target: Instance)
	local bucket = activeTweens[target]
	if not bucket then
		return
	end
	for _, tween in ipairs(bucket) do
		tween:Cancel()
	end
	table.clear(bucket)
end

local function tweenProp(target: Instance, info: TweenInfo, props: { [string]: any }): Tween
	local tween = TweenService:Create(target, info, props)
	local bucket = activeTweens[target]
	if not bucket then
		bucket = {}
		activeTweens[target] = bucket
	end
	table.insert(bucket, tween)
	tween.Completed:Once(function()
		local b = activeTweens[target]
		if b then
			local idx = table.find(b, tween)
			if idx then
				table.remove(b, idx)
			end
		end
	end)
	tween:Play()
	return tween
end

local function getScale(gui: GuiObject): UIScale
	local existing = gui:FindFirstChildOfClass("UIScale")
	if existing then
		return existing
	end
	local scale = Instance.new("UIScale")
	scale.Name = "AnimScale"
	scale.Parent = gui
	return scale
end

local function getRowCanvas(slot: Instance): CanvasGroup?
	local canvas = slot:FindFirstChild("RowCanvas")
	return if canvas and canvas:IsA("CanvasGroup") then canvas else nil
end

local function getVisibleSlots(scroll: ScrollingFrame): { Frame }
	local out: { Frame } = {}
	local top = scroll.AbsolutePosition.Y - 36
	local bottom = scroll.AbsolutePosition.Y + scroll.AbsoluteWindowSize.Y + 36

	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("Frame") and child.Visible and child:FindFirstChild("RowCanvas") then
			local y = child.AbsolutePosition.Y
			if (y + child.AbsoluteSize.Y) >= top and y <= bottom then
				table.insert(out, child)
			end
		end
	end

	table.sort(out, function(a, b)
		return if a.LayoutOrder ~= b.LayoutOrder then a.LayoutOrder < b.LayoutOrder else a.Name < b.Name
	end)
	return out
end

function Animator.ToggleButton(button: ImageButton, isOpen: boolean)
	local scale = getScale(button)
	cancelTweens(scale)
	scale.Scale = 0.85
	tweenProp(scale, TAP_UP, { Scale = 1 })

	local icon = button:FindFirstChild("Icon")
	if icon and icon:IsA("ImageLabel") then
		cancelTweens(icon)
		tweenProp(icon, HEADER_OPEN_POS, {
			ImageTransparency = if isOpen then 0 else 0.35,
			Rotation = if isOpen then 0 else -14,
		})
	end
end

function Animator.OpenList(mainPanel: Frame, header: CanvasGroup, scroll: ScrollingFrame)
	listToken += 1
	local token = listToken
	local stagger = Config.Animation.RowOpenStagger

	mainPanel.Visible = true
	scroll.Visible = true

	local headerScale = getScale(header)
	cancelTweens(header)
	cancelTweens(headerScale)
	header.Position = UDim2.new(0.5, 36, 0, -4)
	header.GroupTransparency = 1
	headerScale.Scale = 0.94
	tweenProp(header, HEADER_OPEN_POS, { Position = UDim2.new(0.5, 0, 0, 0) })
	tweenProp(header, HEADER_OPEN_FADE, { GroupTransparency = 0 })
	tweenProp(headerScale, ROW_OPEN_SCALE, { Scale = 1 })

	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("Frame") then
			local rc = getRowCanvas(child)
			if rc then
				cancelTweens(rc)
				local sc = getScale(rc)
				cancelTweens(sc)
				rc.Position = UDim2.fromScale(0.5, 0.5)
				rc.GroupTransparency = 0
				sc.Scale = 1
			end
		end
	end

	for i, slot in ipairs(getVisibleSlots(scroll)) do
		local rc = getRowCanvas(slot)
		if rc then
			local sc = getScale(rc)
			rc.GroupTransparency = 1
			rc.Position = UDim2.new(0.5, 42, 0.5, 6)
			sc.Scale = 0.90

			task.delay(0.04 + (i - 1) * stagger, function()
				if listToken ~= token or not rc.Parent then
					return
				end
				tweenProp(rc, ROW_OPEN_POS, { Position = UDim2.fromScale(0.5, 0.5) })
				tweenProp(rc, ROW_OPEN_FADE, { GroupTransparency = 0 })
				tweenProp(sc, ROW_OPEN_SCALE, { Scale = 1 })
			end)
		end
	end
end

function Animator.CloseList(mainPanel: Frame, header: CanvasGroup, scroll: ScrollingFrame)
	listToken += 1
	local token = listToken
	local stagger = Config.Animation.RowCloseStagger
	local slots = getVisibleSlots(scroll)
	local total = #slots

	for i, slot in ipairs(slots) do
		local rc = getRowCanvas(slot)
		if rc then
			local sc = getScale(rc)
			task.delay((total - i) * stagger, function()
				if listToken ~= token or not rc.Parent then
					return
				end
				cancelTweens(rc)
				cancelTweens(sc)
				tweenProp(rc, ROW_CLOSE_POS, { Position = UDim2.new(0.5, 34, 0.5, -4) })
				tweenProp(rc, ROW_CLOSE_FADE, { GroupTransparency = 1 })
				tweenProp(sc, ROW_CLOSE_FADE, { Scale = 0.92 })
			end)
		end
	end

	local headerDelay = math.min(total * stagger, 0.22)
	task.delay(headerDelay, function()
		if listToken ~= token then
			return
		end
		local headerScale = getScale(header)
		cancelTweens(header)
		cancelTweens(headerScale)
		tweenProp(header, HEADER_CLOSE, { Position = UDim2.new(0.5, 30, 0, -4), GroupTransparency = 1 })
		tweenProp(headerScale, HEADER_CLOSE, { Scale = 0.94 })
	end)

	task.delay(headerDelay + 0.22, function()
		if listToken ~= token then
			return
		end
		mainPanel.Visible = false
		header.Position = UDim2.new(0.5, 0, 0, 0)
		header.GroupTransparency = 0
		getScale(header).Scale = 1
		for _, child in ipairs(scroll:GetChildren()) do
			if child:IsA("Frame") then
				local rc = getRowCanvas(child)
				if rc then
					rc.Position = UDim2.fromScale(0.5, 0.5)
					rc.GroupTransparency = 0
					getScale(rc).Scale = 1
				end
			end
		end
	end)
end

function Animator.RowEnter(slot: Frame, staggerIndex: number)
	local rc = getRowCanvas(slot)
	if not rc then
		return
	end
	local sc = getScale(rc)
	cancelTweens(rc)
	cancelTweens(sc)

	if staggerIndex > Config.Animation.MaxInitialStaggerRows then
		rc.GroupTransparency = 0
		rc.Position = UDim2.fromScale(0.5, 0.5)
		sc.Scale = 1
		return
	end

	rc.GroupTransparency = 1
	rc.Position = UDim2.new(0.5, 38, 0.5, 4)
	sc.Scale = 0.92

	task.delay(staggerIndex * Config.Animation.RowOpenStagger, function()
		if not rc.Parent then
			return
		end
		tweenProp(rc, ROW_OPEN_POS, { Position = UDim2.fromScale(0.5, 0.5) })
		tweenProp(rc, ROW_OPEN_FADE, { GroupTransparency = 0 })
		tweenProp(sc, ROW_OPEN_SCALE, { Scale = 1 })
	end)
end

function Animator.ComputePopupY(mainPanel: Frame, popup: CanvasGroup, row: GuiObject): number
	local relY = row.AbsolutePosition.Y - mainPanel.AbsolutePosition.Y
	local camera = workspace.CurrentCamera
	local viewportH = if camera then camera.ViewportSize.Y else 720
	local popupH = if popup.AbsoluteSize.Y > 10 then popup.AbsoluteSize.Y else 200
	local mainTop = mainPanel.AbsolutePosition.Y

	local minY = math.max(0, 8 - mainTop)
	local maxY = math.max(minY, (viewportH - popupH - 12) - mainTop)
	return math.clamp(relY, minY, maxY)
end

local function cascadeButtons(popup: CanvasGroup, token: number)
	local content = popup:FindFirstChild("PopupContent")
	local container = content and content:FindFirstChild("ActionButtons")
	if not container then
		return
	end
	local btns: { ImageButton } = {}
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("ImageButton") and child.Visible then
			table.insert(btns, child)
		end
	end
	table.sort(btns, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)

	for i, btn in ipairs(btns) do
		local sc = getScale(btn)
		cancelTweens(sc)
		sc.Scale = 0.90
		task.delay(0.03 + (i - 1) * 0.032, function()
			if popupToken ~= token or not btn.Parent then
				return
			end
			tweenProp(sc, POPUP_MOVE_SCALE, { Scale = 1 })
		end)
	end
end

function Animator.OpenPopup(popup: CanvasGroup, targetY: number)
	popupToken += 1
	local token = popupToken
	local scale = getScale(popup)
	cancelTweens(popup)
	cancelTweens(scale)

	popup.Visible = true
	popup.GroupTransparency = 1
	scale.Scale = 0.86
	popup.Position = UDim2.new(0, 18, 0, targetY + 6)

	tweenProp(popup, POPUP_OPEN_POS, { Position = UDim2.new(0, -8, 0, targetY) })
	tweenProp(popup, POPUP_OPEN_FADE, { GroupTransparency = 0 })
	tweenProp(scale, POPUP_OPEN_SCALE, { Scale = 1 })
	cascadeButtons(popup, token)
end

function Animator.MovePopup(popup: CanvasGroup, targetY: number)
	popupToken += 1
	local token = popupToken
	local scale = getScale(popup)
	cancelTweens(popup)
	cancelTweens(scale)

	popup.Visible = true
	popup.GroupTransparency = 0
	scale.Scale = 0.95

	tweenProp(popup, POPUP_MOVE_POS, { Position = UDim2.new(0, -8, 0, targetY) })
	tweenProp(scale, POPUP_MOVE_SCALE, { Scale = 1 })
	cascadeButtons(popup, token)
end

function Animator.TrackPopupY(popup: CanvasGroup, targetY: number)
	if popup.Visible then
		popup.Position = UDim2.new(0, -8, 0, targetY)
	end
end

function Animator.ClosePopup(popup: CanvasGroup, onHidden: (() -> ())?)
	popupToken += 1
	local token = popupToken
	local scale = getScale(popup)
	cancelTweens(popup)
	cancelTweens(scale)

	if not popup.Visible then
		if onHidden then
			onHidden()
		end
		return
	end

	local y = popup.Position.Y.Offset
	local fade = tweenProp(popup, POPUP_CLOSE, {
		Position = UDim2.new(0, 14, 0, y + 4),
		GroupTransparency = 1,
	})
	tweenProp(scale, POPUP_CLOSE, { Scale = 0.88 })

	fade.Completed:Once(function()
		if popupToken ~= token then
			return
		end
		popup.Visible = false
		popup.GroupTransparency = 0
		scale.Scale = 1
		if onHidden then
			onHidden()
		end
	end)
end

function Animator.BindPressFeedback(button: ImageButton, connections: { RBXScriptConnection })
	local scale = getScale(button)
	table.insert(connections, button.MouseButton1Down:Connect(function()
		cancelTweens(scale)
		tweenProp(scale, TAP_DOWN, { Scale = 0.94 })
	end))
	table.insert(connections, button.MouseButton1Up:Connect(function()
		cancelTweens(scale)
		tweenProp(scale, TAP_UP, { Scale = 1 })
	end))
	table.insert(connections, button.MouseLeave:Connect(function()
		cancelTweens(scale)
		tweenProp(scale, TAP_UP, { Scale = 1 })
	end))
end

return Animator
