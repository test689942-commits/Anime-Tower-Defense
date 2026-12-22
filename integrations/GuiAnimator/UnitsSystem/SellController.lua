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
