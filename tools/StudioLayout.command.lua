--// Services \\--

local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

--// Validation \\--

assert(not RunService:IsRunning(), "Stop Play before updating sell interactions")
local frames = assert(StarterGui:FindFirstChild("Frames"), "Missing StarterGui.Frames")
local controller = assert(frames:FindFirstChild("GuiAnimator"), "Missing Frames.GuiAnimator")
local shared = assert(controller:FindFirstChild("Shared"), "Missing GuiAnimator.Shared")
assert(shared:IsA("ModuleScript"), "Shared must be a ModuleScript")
local modules = assert(controller:FindFirstChild("UnitsSystem"), "Missing GuiAnimator.UnitsSystem")
local sellVisual = assert(modules:FindFirstChild("SellVisual"), "Missing SellVisual")
local sellController = assert(modules:FindFirstChild("SellController"), "Missing SellController")
local rewardsController =
	assert(modules:FindFirstChild("RewardsController"), "Missing RewardsController")
assert(sellVisual:IsA("ModuleScript"), "SellVisual must be a ModuleScript")
assert(sellController:IsA("ModuleScript"), "SellController must be a ModuleScript")
assert(rewardsController:IsA("ModuleScript"), "RewardsController must be a ModuleScript")
local assets =
	assert(ReplicatedStorage:FindFirstChild("Assets"), "Missing ReplicatedStorage.Assets")
local library = assert(assets:FindFirstChild("UIGradient"), "Missing Assets.UIGradient")
local sellGradient = assert(library:FindFirstChild("Sell"), "Missing Assets.UIGradient.Sell")
assert(sellGradient:IsA("UIGradient"), "Assets.UIGradient.Sell must be a UIGradient")

--// Sources \\--

local sharedSource = [==[
--// Setup \\--

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = {}

local function visible(node, root)
	while node and node ~= root do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end

		if node:IsA("LayerCollector") and not node.Enabled then
			return false
		end
		node = node.Parent
	end

	if node ~= root then
		return false
	end

	if root:IsA("GuiObject") and not root.Visible then
		return false
	end

	local screen = root:IsA("ScreenGui") and root or root:FindFirstAncestorOfClass("ScreenGui")
	return screen and screen.Enabled
end

function Shared.Attach(root, config)
	local gradients, effects, connections = {}, {}, {}

	local function add(instance)
		if instance:IsA("UIGradient") then
			gradients[instance] = true
			return
		end

		local unitCard = root.Name == "Units"
			and instance:IsA("Frame")
			and (instance.Name == "Unit" or instance:GetAttribute("LobbyUnitSlot") ~= nil)
			and instance.Parent
			and instance.Parent:IsA("ScrollingFrame")
		if not instance:IsA("GuiButton") and not unitCard then
			return
		end

		if effects[instance] then
			return
		end

		if unitCard then
			instance.Active = true
		end

		local scale = instance:FindFirstChild("GuiAnimatorEffectScale")
		if not scale or not scale:IsA("UIScale") then
			return
		end

		local baseRotation = instance.Rotation
		local scaleTween, rotationTween
		local hovering = false

		local function animate(amount, tilt)
			if scaleTween then
				scaleTween:Cancel()
			end

			if rotationTween then
				rotationTween:Cancel()
			end

			local info = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			scaleTween = TweenService:Create(scale, info, { Scale = amount })
			rotationTween = TweenService:Create(instance, info, { Rotation = baseRotation + tilt })
			scaleTween:Play()
			rotationTween:Play()
		end

		local enter = instance.MouseEnter:Connect(function()
			hovering = true
			animate(config.HoverScale, config.Tilt)
		end)
		local leave = instance.MouseLeave:Connect(function()
			hovering = false
			animate(1, 0)
		end)
		local down = instance.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				animate(config.PressScale, -config.Tilt)
			end
		end)
		local up = instance.InputEnded:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				animate(hovering and config.HoverScale or 1, hovering and config.Tilt or 0)
			end
		end)
		effects[instance] = { enter, leave, down, up }
	end

	local function remove(instance)
		gradients[instance] = nil
		if effects[instance] then
			for _, connection in ipairs(effects[instance]) do
				connection:Disconnect()
			end
			effects[instance] = nil
		end
	end

	table.insert(connections, root.DescendantAdded:Connect(add))
	table.insert(connections, root.DescendantRemoving:Connect(remove))
	for _, instance in ipairs(root:GetDescendants()) do
		add(instance)
	end

	local header = root:FindFirstChild("Header")
	local headerScale
	if header and header:IsA("GuiObject") then
		headerScale = header:FindFirstChild("GuiAnimatorHeaderScale")
	end

	if root:IsA("GuiObject") then
		table.insert(
			connections,
			root:GetPropertyChangedSignal("Visible"):Connect(function()
				if root.Visible and headerScale then
					headerScale.Scale = config.HeaderStartScale
					TweenService:Create(
						headerScale,
						TweenInfo.new(
							config.HeaderDuration,
							Enum.EasingStyle.Back,
							Enum.EasingDirection.Out
						),
						{ Scale = 1 }
					):Play()
				end
			end)
		)
	end

	table.insert(
		connections,
		RunService.RenderStepped:Connect(function(dt)
			if not visible(root, root) then
				return
			end

			for gradient in pairs(gradients) do
				if not gradient:GetAttribute("LobbySellAnimated") and visible(gradient, root) then
					local parent, eligible = gradient.Parent, false
					while parent and parent ~= root do
						if parent:IsA("UIStroke") or parent.Name == "Glow" then
							eligible = true
							break
						end
						parent = parent.Parent
					end

					if eligible then
						gradient.Rotation = (
							gradient.Rotation + config.GradientSpeed * math.min(dt, 0.1)
						) % 360
					end
				end
			end
		end)
	)
	table.insert(
		connections,
		root.Destroying:Connect(function()
			for _, connection in ipairs(connections) do
				connection:Disconnect()
			end

			for instance in pairs(effects) do
				remove(instance)
			end
		end)
	)
end

return Shared
]==]

local sellVisualSource = [==[
--// Setup \\--

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SellVisual = {}
local animated = {}
local animationConnection

local function startAnimation()
	if animationConnection then
		return
	end

	animationConnection = RunService.RenderStepped:Connect(function(deltaTime)
		for gradient, overlay in pairs(animated) do
			if gradient.Parent and gradient.Enabled and overlay.Parent and overlay.Visible then
				gradient.Rotation = (gradient.Rotation + 35 * math.min(deltaTime, 0.1)) % 360
			end
		end
	end)
end

local function stopAnimationIfEmpty()
	if not next(animated) and animationConnection then
		animationConnection:Disconnect()
		animationConnection = nil
	end
end

--// Functions \\--

function SellVisual.Finish(state)
	if not state then
		return
	end

	if state.iconTween then
		state.iconTween:Cancel()
		state.iconTween = nil
	end

	if state.iconScale and state.iconScale.Parent then
		state.iconScale.Scale = 1
	end
end

function SellVisual.Pop(state)
	if not state or not state.iconScale or not state.iconScale.Parent then
		return
	end

	if state.iconTween then
		state.iconTween:Cancel()
	end

	state.iconScale.Scale = 0.3
	state.iconTween = TweenService:Create(
		state.iconScale,
		TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	)
	state.iconTween:Play()
end

function SellVisual.Clear(styled, card)
	local state = styled[card]
	if not state then
		return
	end

	SellVisual.Finish(state)
	if state.overlay then
		state.overlay.Visible = false
	end

	for _, item in ipairs(state.originals) do
		local gradient = item.gradient
		if item.animated then
			animated[gradient] = nil
		end
		if gradient.Parent then
			if item.animated then
				gradient:SetAttribute("LobbySellAnimated", item.originalAnimationAttribute)
			end
			gradient.Color = item.color
			gradient.Transparency = item.transparency
			gradient.Offset = item.offset
			gradient.Rotation = item.rotation
			gradient.Enabled = item.enabled
		end
	end
	styled[card] = nil
	stopAnimationIfEmpty()
end

function SellVisual.Apply(styled, card, pop)
	if styled[card] then
		return styled[card]
	end

	local overlay = card:FindFirstChild("SellOverlay")
	local icon = overlay and overlay:FindFirstChild("SelectedIcon")
	local scale = icon and icon:FindFirstChild("SellIconScale")
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild("UIGradient")
	local sell = library and library:FindFirstChild("Sell")
	if
		not (
			overlay
			and overlay:IsA("GuiObject")
			and scale
			and scale:IsA("UIScale")
			and sell
			and sell:IsA("UIGradient")
		)
	then
		warn(
			"Missing SellOverlay, SellIconScale or Assets.UIGradient.Sell on " .. card:GetFullName()
		)
		return nil
	end

	local state = { overlay = overlay, iconScale = scale, originals = {} }
	styled[card] = state
	local targets = {}
	local stroke, glow = card:FindFirstChildOfClass("UIStroke"), card:FindFirstChild("Glow")
	if stroke then
		table.insert(targets, stroke)
	end
	if glow then
		table.insert(targets, glow)
	end

	for _, target in ipairs(targets) do
		local applied = false
		for _, gradient in ipairs(target:GetChildren()) do
			if gradient:IsA("UIGradient") then
				local original = {
					gradient = gradient,
					color = gradient.Color,
					transparency = gradient.Transparency,
					offset = gradient.Offset,
					rotation = gradient.Rotation,
					enabled = gradient.Enabled,
				}
				table.insert(state.originals, original)
				if not applied and gradient.Enabled then
					gradient.Color = sell.Color
					gradient.Transparency = sell.Transparency
					gradient.Offset = sell.Offset
					gradient.Rotation = sell.Rotation
					original.animated = true
					original.originalAnimationAttribute = gradient:GetAttribute("LobbySellAnimated")
					gradient:SetAttribute("LobbySellAnimated", true)
					animated[gradient] = overlay
					applied = true
				else
					gradient.Enabled = false
				end
			end
		end
	end

	overlay.Visible = true
	if next(animated) then
		startAnimation()
	end
	if pop then
		SellVisual.Pop(state)
	end

	return state
end

return SellVisual
]==]

local sellControllerSource = [==[
--// Setup \\--

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local SellVisual = require(script.Parent:WaitForChild("SellVisual"))
local SellController = {}

function SellController.new(units, scroll, onSell)
	local buttons = units:WaitForChild("Buttons")
	local sell = buttons:WaitForChild("SellBtn")
	local label = sell:FindFirstChild("TextLabel")
	local defaultText = label and label:IsA("TextLabel") and label.Text or "Sell"
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local selected, styled = {}, {}
	local active, confirming, pending = false, false, false
	local drag, hiddenState = nil, {}
	local controller = {}

	local function countSelected()
		local count = 0
		for _ in pairs(selected) do
			count += 1
		end

		return count
	end

	local function setLabel(value)
		if label and label:IsA("TextLabel") then
			label.Text = value
		end
	end

	local function updateLabel()
		if not active then
			setLabel(defaultText)
			return
		end

		local count = countSelected()
		if pending then
			setLabel("Selling...")
		elseif count == 0 then
			setLabel("Cancel")
		elseif confirming then
			setLabel("Confirm " .. count .. "?")
		else
			setLabel("Sell " .. count)
		end
	end

	local function clearStyle(card)
		SellVisual.Clear(styled, card)
	end

	local function applyStyle(card, pop)
		SellVisual.Apply(styled, card, pop)
	end

	local function refreshStyles()
		for _, card in ipairs(scroll:GetChildren()) do
			if card:IsA("Frame") and card:GetAttribute("LobbyGeneratedUnit") then
				local id = card:GetAttribute("UnitInstanceId")
				if active and selected[id] then
					applyStyle(card, true)
				else
					clearStyle(card)
				end
			end
		end
	end

	function controller.ReapplyStyles()
		refreshStyles()
	end

	local function exitMode()
		active, confirming, drag = false, false, nil
		table.clear(selected)
		for object, visible in pairs(hiddenState) do
			if object.Parent then
				object.Visible = visible
			end
		end

		table.clear(hiddenState)
		local cardsToClear = {}
		for card in pairs(styled) do
			table.insert(cardsToClear, card)
		end

		for _, card in ipairs(cardsToClear) do
			clearStyle(card)
		end

		updateLabel()
	end

	local function enterMode()
		active, confirming = true, false
		table.clear(selected)
		for _, object in ipairs(buttons:GetChildren()) do
			if object ~= sell and object:IsA("GuiObject") then
				hiddenState[object] = object.Visible
				object.Visible = false
			end
		end

		updateLabel()
	end

	local function setSelected(id, value)
		if not active or pending or type(id) ~= "string" then
			return
		end
		selected[id] = value and true or nil
		confirming = false
		refreshStyles()
		updateLabel()
	end

	local function visit(card)
		if not drag or not active or pending then
			return
		end

		local id = card:GetAttribute("UnitInstanceId")
		if type(id) == "string" and not drag.visited[id] then
			drag.visited[id] = true
			setSelected(id, drag.selecting)
		end
	end

	function controller.ResetCardStyles()
		local cardsToClear = {}
		for card in pairs(styled) do
			table.insert(cardsToClear, card)
		end

		for _, card in ipairs(cardsToClear) do
			clearStyle(card)
		end
	end

	function controller.BindCard(card, onNormalClick)
		card.Active = true
		card.InputBegan:Connect(function(input)
			local id = card:GetAttribute("UnitInstanceId")
			if type(id) ~= "string" or not card.Visible then
				return
			end

			local isMouse = input.UserInputType == Enum.UserInputType.MouseButton1
			local isTouch = input.UserInputType == Enum.UserInputType.Touch
			if not isMouse and not isTouch then
				return
			end

			if not active then
				onNormalClick(id)
				return
			end

			if pending or drag then
				return
			end
			local selecting = not selected[id]
			drag = {
				touch = isTouch and input or nil,
				selecting = selecting,
				visited = { [id] = true },
			}
			setSelected(id, selecting)
		end)
		card.MouseEnter:Connect(function()
			if drag and not drag.touch then
				visit(card)
			end
		end)
		card.Destroying:Connect(function()
			clearStyle(card)
		end)
	end

	UserInputService.InputChanged:Connect(function(input)
		if not drag or not active then
			return
		end

		if drag.touch then
			if input ~= drag.touch then
				return
			end
		elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end

		local inputX, inputY = input.Position.X, input.Position.Y
		local pos, size = scroll.AbsolutePosition, scroll.AbsoluteWindowSize
		if
			inputX < pos.X
			or inputX > pos.X + size.X
			or inputY < pos.Y
			or inputY > pos.Y + size.Y
		then
			return
		end

		for _, object in ipairs(playerGui:GetGuiObjectsAtPosition(inputX, inputY)) do
			local node = object
			while node and node.Parent ~= scroll do
				node = node.Parent
			end

			if node and node:IsA("Frame") and node:GetAttribute("LobbyGeneratedUnit") then
				visit(node)
				break
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if
			drag
			and (
				(drag.touch and input == drag.touch)
				or (not drag.touch and input.UserInputType == Enum.UserInputType.MouseButton1)
			)
		then
			drag = nil
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		drag = nil
	end)
	units:GetPropertyChangedSignal("Visible"):Connect(function()
		if not units.Visible and active and not pending then
			exitMode()
		end
	end)

	local function clickSell()
		if pending then
			return
		end

		if not active then
			enterMode()
			return
		end

		if countSelected() == 0 then
			exitMode()
			return
		end

		if not confirming then
			confirming = true
			updateLabel()
			return
		end

		local ids = {}
		for id in pairs(selected) do
			table.insert(ids, id)
		end

		table.sort(ids)
		pending = true
		drag = nil
		updateLabel()
		local called, ok, response = pcall(onSell, ids)
		pending = false
		if not called then
			warn("Sell request failed: " .. tostring(ok))
			ok, response = false, { Error = "Sale failed" }
		end

		if ok then
			exitMode()
			local message = "Sold +" .. tostring(response.Refund or 0) .. " Gems"
			setLabel(message)
			task.delay(2, function()
				if not active and label and label.Parent and label.Text == message then
					updateLabel()
				end
			end)
		elseif not units.Visible then
			exitMode()
		else
			confirming = false
			local message = response and response.Error or "Sale failed"
			setLabel(message)
			task.delay(2, function()
				if active and not pending and label and label.Parent and label.Text == message then
					updateLabel()
				end
			end)
		end
	end

	if sell:IsA("GuiButton") then
		sell.Activated:Connect(clickSell)
	elseif sell:IsA("GuiObject") then
		sell.Active = true
		sell.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				clickSell()
			end
		end)
	end

	return controller
end

return SellController
]==]

local rewardsSource = [==[
--// Setup \\--

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local RarityStyles = require(script.Parent:WaitForChild("RarityStyles"))
local SellVisual = require(script.Parent:WaitForChild("SellVisual"))
local RewardCards = require(script.Parent:WaitForChild("RewardCards"))
local RewardsController = {}
local statusBaselines = setmetatable({}, { __mode = "k" })
local active = false

local function tween(object, duration, goal, style)
	local animation = TweenService:Create(
		object,
		TweenInfo.new(duration, style or Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
		goal
	)
	animation:Play()
	return animation
end

local function setText(object, value)
	if object and (object:IsA("TextLabel") or object:IsA("TextButton")) then
		object.Text = value
	end
end

function RewardsController.Play(_summon, results, unitTemplate, preview, _banner)
	if active or type(results) ~= "table" or #results == 0 then
		return
	end

	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("Rewards")
	local holder = gui and gui:FindFirstChild("Holder")
	local ui = holder and holder:FindFirstChild("UI")
	local received = ui and ui:FindFirstChild("Units obtained")
	local receivedList = received and received:FindFirstChild("RewardsList")
	local receivedTop = received and received:FindFirstChild("Top")
	local button = holder
		and (holder:FindFirstChild("ClickAnywhere") or (ui and ui:FindFirstChild("ClickAnywhere")))
	local gradient = holder and holder:FindFirstChildOfClass("UIGradient")
	if
		not (
			gui
			and gui:IsA("ScreenGui")
			and holder
			and holder:IsA("GuiObject")
			and ui
			and ui:IsA("GuiObject")
			and receivedList
			and receivedTop
			and button
			and button:IsA("GuiButton")
		)
	then
		warn("Rewards GUI is missing one of its expected sections or ClickAnywhere button")
		return
	end

	if not unitTemplate or not unitTemplate:IsA("Frame") or not unitTemplate.Archivable then
		warn("Rewards GUI needs the archivable UnitTemp template")
		return
	end

	active = true
	local receivedCards = RewardCards.new(unitTemplate, receivedList)
	local saved, usedCards, animations, cardAnimations, soldStyles = {}, {}, {}, {}, {}
	local closed = Instance.new("BindableEvent")
	local closeConnection, destroyConnection, effectConnection
	local alive, signaled, revealSkipped = true, false, false

	local function remember(object, property)
		if not object then
			return
		end
		saved[object] = saved[object] or {}
		if saved[object][property] == nil then
			saved[object][property] = object[property]
		end
	end

	local function change(object, property, value)
		if not object then
			return
		end

		remember(object, property)
		object[property] = value
	end

	local function animate(object, duration, goal, style)
		if not object then
			return
		end

		for property in pairs(goal) do
			remember(object, property)
		end

		table.insert(animations, tween(object, duration, goal, style))
	end

	local function signal()
		if not signaled then
			signaled = true
			closed:Fire()
		end
	end

	local function cleanup()
		alive = false
		if closeConnection then
			closeConnection:Disconnect()
		end

		if destroyConnection then
			destroyConnection:Disconnect()
		end

		if effectConnection then
			effectConnection:Disconnect()
		end

		for _, animation in ipairs(animations) do
			animation:Cancel()
		end

		for _, animation in ipairs(cardAnimations) do
			animation:Cancel()
		end

		for _, card in ipairs(usedCards) do
			SellVisual.Clear(soldStyles, card)
			if card.Parent then
				card.Visible = false
			end
		end

		receivedCards.Clear()

		if gui.Parent then
			gui.Enabled = false
		end

		for object, properties in pairs(saved) do
			for property, value in pairs(properties) do
				pcall(function()
					object[property] = value
				end)
			end
		end

		closed:Destroy()
		active = false
	end

	local ok, err = xpcall(function()
		remember(gui, "DisplayOrder")
		gui.DisplayOrder = math.max(gui.DisplayOrder, 500)
		change(holder, "Visible", true)
		change(ui, "Visible", true)
		change(ui, "Rotation", -9)
		change(button, "Visible", false)
		change(button, "ZIndex", math.max(button.ZIndex, 100))

		for _, child in ipairs(receivedList:GetChildren()) do
			if
				child:IsA("GuiObject")
				and (
					string.match(child.Name, "^RecievedReward%d+$")
					or string.match(child.Name, "^ReceivedReward%d+$")
				)
			then
				change(child, "Visible", false)
			end
		end

		local receivedShadow = received:FindFirstChild("Shadow")
		local receivedText = receivedTop:FindFirstChild("NEW REWARDS!")
		local continueText = ui:FindFirstChild("Click Anywhere To Continue!")
		local lines = {
			receivedTop:FindFirstChild("Line1"),
			receivedTop:FindFirstChild("Line2"),
		}
		for _, line in ipairs(lines) do
			if line and line:IsA("GuiObject") then
				change(line, "Size", UDim2.new())
			end
		end

		for _, label in ipairs({ receivedText, continueText }) do
			if label and label:IsA("TextLabel") then
				change(label, "TextTransparency", 1)
			end
		end

		if receivedShadow and receivedShadow:IsA("GuiObject") then
			change(receivedShadow, "Position", UDim2.new(-1.5, 0, 0.646370232, 0))
			change(receivedShadow, "BackgroundTransparency", 0)
		end

		if gradient then
			change(gradient, "Offset", Vector2.new(0, -1))
		end

		gui.Enabled = true
		RunService.Heartbeat:Wait()

		local shimmer, cardScales, soldStates = {}, {}, {}

		local function makeCards(values)
			local layout = receivedList:FindFirstChildOfClass("UIListLayout")
			local gap = layout
					and (layout.Padding.Scale + layout.Padding.Offset / math.max(
						receivedList.AbsoluteSize.X,
						1
					))
				or 0
			local width =
				math.clamp((1 - math.max(0, #values - 1) * gap) / math.max(#values, 1), 0.04, 0.24)
			for index, unit in ipairs(values) do
				local card = receivedCards.Create(index)

				table.insert(usedCards, card)
				card.LayoutOrder = index
				card.Size = UDim2.new(width, 0, 1, 0)
				card.Active = false
				card.Visible = true
				for _, name in ipairs({
					"Equipped",
					"LobbyEquippedBadge",
					"TraitIcon",
					"TraitIconGradient",
				}) do
					local item = card:FindFirstChild(name)
					if item and item:IsA("GuiObject") then
						item.Visible = false
					end
				end
				setText(card:FindFirstChild("Name"), unit.Name or "Unit")
				setText(card:FindFirstChild("Lvl"), unit.Level and ("Lv. " .. unit.Level) or "")
				RarityStyles.Apply(card:FindFirstChildOfClass("UIStroke"), unit.Rarity, "Stroke")
				RarityStyles.Apply(card:FindFirstChild("Glow"), unit.Rarity, "Glow")
				local soldState
				if unit.AutoSold then
					soldState = SellVisual.Apply(soldStyles, card, false)
					if soldState then
						table.insert(soldStates, soldState)
					end
				end

				local previewOk, previewError = pcall(preview, card:FindFirstChild("ViewportFrame"))
				if not previewOk then
					warn("Rewards preview: " .. tostring(previewError))
				end

				local scale = card:FindFirstChild("RewardsRevealScale")
				if not scale or not scale:IsA("UIScale") then
					error("Missing prepared reward scale")
				end

				scale.Scale = 0.01
				table.insert(cardScales, scale)
				for _, descendant in ipairs(card:GetDescendants()) do
					if descendant:IsA("UIGradient") then
						local ancestor = descendant.Parent
						while ancestor and ancestor ~= card do
							if ancestor:IsA("UIStroke") or ancestor.Name == "Glow" then
								table.insert(shimmer, descendant)
								break
							end
							ancestor = ancestor.Parent
						end
					end
				end

				task.delay((index - 1) * 0.06, function()
					if alive and not revealSkipped and card.Parent then
						if soldState then
							SellVisual.Pop(soldState)
						end

						table.insert(
							cardAnimations,
							tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
						)
					end
				end)
			end
		end

		makeCards(results)
		effectConnection = RunService.RenderStepped:Connect(function(dt)
			for _, effect in ipairs(shimmer) do
				if effect.Parent and not effect:GetAttribute("LobbySellAnimated") then
					effect.Rotation = (effect.Rotation + 35 * math.min(dt, 0.1)) % 360
				end
			end
		end)
		closeConnection = button.Activated:Connect(function()
			if revealSkipped then
				signal()
				return
			end

			revealSkipped = true
			for _, animation in ipairs(animations) do
				animation:Cancel()
			end

			for _, animation in ipairs(cardAnimations) do
				animation:Cancel()
			end

			for _, state in ipairs(soldStates) do
				SellVisual.Finish(state)
			end

			for _, scale in ipairs(cardScales) do
				if scale.Parent then
					scale.Scale = 1
				end
			end

			if gradient then
				gradient.Offset = Vector2.new(0, 1)
			end

			ui.Rotation = 0
			for _, line in ipairs(lines) do
				if line and line:IsA("GuiObject") then
					line.Size = UDim2.new(0.321, 0, 0.083, 0)
				end
			end

			for _, label in ipairs({ receivedText, continueText }) do
				if label and label:IsA("TextLabel") then
					label.TextTransparency = 0
				end
			end

			if receivedShadow and receivedShadow:IsA("GuiObject") then
				receivedShadow.Position = UDim2.new(0.499724358, 0, 0.646370232, 0)
			end
		end)
		destroyConnection = gui.Destroying:Connect(signal)
		if gradient then
			animate(gradient, 0.5, { Offset = Vector2.new(0, 1) }, Enum.EasingStyle.Sine)
		end

		animate(ui, 1, { Rotation = 0 }, Enum.EasingStyle.Back)
		for _, line in ipairs(lines) do
			if line and line:IsA("GuiObject") then
				animate(line, 1, { Size = UDim2.new(0.321, 0, 0.083, 0) })
			end
		end

		for _, label in ipairs({ receivedText, continueText }) do
			if label and label:IsA("TextLabel") then
				animate(label, 1, { TextTransparency = 0 })
			end
		end

		if receivedShadow and receivedShadow:IsA("GuiObject") then
			animate(receivedShadow, 0.4, { Position = UDim2.new(0.499724358, 0, 0.646370232, 0) })
		end

		button.Visible = true
		if not signaled then
			closed.Event:Wait()
		end

		button.Visible = false
		alive = false
		for _, animation in ipairs(animations) do
			animation:Cancel()
		end

		for _, animation in ipairs(cardAnimations) do
			animation:Cancel()
		end

		for _, scale in ipairs(cardScales) do
			if scale.Parent then
				tween(scale, 0.25, { Scale = 0.01 })
			end
		end

		if gradient then
			tween(gradient, 0.35, { Offset = Vector2.new(0, -1) }, Enum.EasingStyle.Sine)
		end

		task.wait(0.35)
	end, debug.traceback)
	cleanup()
	if not ok then
		warn("Rewards animation failed: " .. tostring(err))
	end
end

function RewardsController.ShowError(summon, message)
	local status = summon:FindFirstChild("BannerNumber")
	if not status or not status:IsA("TextLabel") then
		return
	end

	local previous = statusBaselines[status] or status.Text
	statusBaselines[status] = previous
	local shown = "Summon failed: " .. tostring(message)
	status.Text = shown
	task.delay(2, function()
		if status.Parent and status.Text == shown then
			status.Text = previous
			statusBaselines[status] = nil
		end
	end)
end

return RewardsController
]==]

--// Installation \\--

ChangeHistoryService:SetWaypoint("Before sell interaction update")
shared.Source = sharedSource
sellVisual.Source = sellVisualSource
sellController.Source = sellControllerSource
rewardsController.Source = rewardsSource
ChangeHistoryService:SetWaypoint("After sell interaction update")
