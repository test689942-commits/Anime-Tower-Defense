--// Setup \\--

local Workspace = game:GetService("Workspace")
local UnitSelection = {}

local function label(container, name)
	local item = container:FindFirstChild(name)
	if item and (item:IsA("TextLabel") or item:IsA("TextButton")) then
		return item
	end
end

local function format(value)
	if type(value) ~= "number" then
		return "—"
	end
	return tostring(math.floor(value * 100 + 0.5) / 100)
end

local function findMarkerRow(panel)
	local row
	for _, container in ipairs(panel:GetChildren()) do
		if container:IsA("Frame") then
			local counts = {}
			for _, item in ipairs(container:GetChildren()) do
				local index = tonumber(item.Name:match("^Level([1-6])$"))
				if index and item:IsA("GuiObject") then
					counts[index] = (counts[index] or 0) + 1
				end
			end
			local complete = true
			for index = 1, 6 do
				if counts[index] ~= 1 then
					complete = false
					break
				end
			end
			if complete then
				if row then
					warn("Unit panel has multiple complete upgrade marker rows")
					return nil
				end
				row = container
			end
		end
	end
	return row
end

function UnitSelection.new(player, panel, onRangeChanged)
	local selected
	local connections = {}
	local controller = {}
	local function control(name)
		local outer = panel:FindFirstChild(name)
		if not outer then
			return nil, nil
		end
		local content = outer:FindFirstChild(name) or outer
		local button = outer:IsA("GuiButton") and outer or content:IsA("GuiButton") and content
		if not button and name == "Upgrade" then
			button = outer:FindFirstChild("Sell")
		end
		return button, content
	end

	local upgradeButton, upgradeContent = control("Upgrade")
	local sellButton, sellContent = control("Sell")
	local targetButton, targetContent = control("Target")
	local upgradeValue = upgradeContent and label(upgradeContent, "Value")
	local upgradeTitle = upgradeContent and label(upgradeContent, "Title")
	local sellValue = sellContent and label(sellContent, "Value")
	local targetValue = targetContent and label(targetContent, "Value")
	local markerRow = findMarkerRow(panel)
	panel.Visible = false

	local function disconnect()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		table.clear(connections)
	end

	local function render(model)
		local fields = {
			UnitName = model.Name,
			Damage = format(model:GetAttribute("Damage")),
			Range = format(model:GetAttribute("Range")),
			SPA = format(model:GetAttribute("SPA")) .. "s",
		}
		for name, value in pairs(fields) do
			local target = label(panel, name)
			if target then
				target.Text = value
			end
		end
		local rarity = panel:FindFirstChild("Rarity")
		local rarityLabel = rarity and (rarity:IsA("TextLabel") and rarity or rarity:FindFirstChildWhichIsA("TextLabel", true))
		if rarityLabel then
			rarityLabel.Text = tostring(model:GetAttribute("Rarity") or "")
		end
		local level = model:GetAttribute("UpgradeLevel") or 0
		local maximum = model:GetAttribute("MaxUpgradeLevel") or 0
		local moveMask = model:GetAttribute("UpgradeMoveMask") or 0
		for index = 1, maximum do
			local marker = markerRow and markerRow:FindFirstChild("Level" .. index)
			if marker and marker:IsA("GuiObject") then
				local move = bit32.band(moveMask, bit32.lshift(1, index - 1)) ~= 0
				local active = index <= level
				if move then
					marker.BackgroundColor3 = active and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(80, 64, 24)
				else
					marker.BackgroundColor3 = active and Color3.fromRGB(95, 245, 90) or Color3.fromRGB(34, 72, 34)
				end
			end
		end
		if upgradeTitle then
			upgradeTitle.Text = "Upgrade " .. tostring(level) .. "/" .. tostring(maximum)
		end
		if upgradeValue then
			local cost = model:GetAttribute("NextUpgradeCost")
			upgradeValue.Text = type(cost) == "number" and ("$" .. format(cost)) or "MAX"
		end
		if sellValue then
			local refund = model:GetAttribute("SellValue")
			sellValue.Text = type(refund) == "number" and ("$" .. format(refund)) or "—"
		end
		if targetValue then
			targetValue.Text = tostring(model:GetAttribute("TargetMode") or "First")
		end
	end

	local function bind(button, callback)
		if button and button:IsA("GuiButton") then
			button.Activated:Connect(function()
				if selected and selected.Parent then
					callback(selected)
				end
			end)
		end
	end

	function controller.BindUpgrade(callback)
		bind(upgradeButton, callback)
	end

	function controller.BindSell(callback)
		bind(sellButton, callback)
	end

	function controller.BindTarget(callback)
		bind(targetButton, callback)
	end

	function controller.Hide()
		disconnect()
		selected = nil
		panel.Visible = false
	end

	function controller.Get()
		if selected and not selected.Parent then
			controller.Hide()
		end
		return selected
	end

	function controller.Show(model)
		if not model or model:GetAttribute("OwnerUserId") ~= player.UserId then
			controller.Hide()
			return false
		end
		disconnect()
		selected = model
		render(model)
		for _, name in ipairs({ "Damage", "Range", "SPA", "NextUpgradeCost", "UpgradeLevel", "MaxUpgradeLevel", "UpgradeMoveMask", "SellValue", "TargetMode" }) do
			table.insert(connections, model:GetAttributeChangedSignal(name):Connect(function()
				if selected ~= model then
					return
				end
				render(model)
				if name == "Range" and onRangeChanged then
					onRangeChanged(model)
				end
			end))
		end
		panel.Visible = true
		return true
	end

	function controller.HoverAt(input, excluded)
		local camera = Workspace.CurrentCamera
		local towers = Workspace:FindFirstChild("PlacedTowers")
		if not camera or not towers then
			return nil
		end
		local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
		local params = RaycastParams.new()
		params.CollisionGroup = "TD_UnitSelectRay"
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = excluded
		local result = Workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
		local item = result and result.Instance
		while item and item.Parent ~= towers do
			item = item.Parent
		end
		if item and item:IsA("Model") then
			return item
		end
	end

	function controller.At(input, excluded)
		local item = controller.HoverAt(input, excluded)
		if item and item:GetAttribute("OwnerUserId") == player.UserId then
			return item
		end
	end

	return controller
end

return UnitSelection
