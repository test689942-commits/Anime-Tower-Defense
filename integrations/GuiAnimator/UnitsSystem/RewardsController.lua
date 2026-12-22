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
