--// Setup \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local models = require(script.Parent:WaitForChild("ModelUtil"))
local BannerPresenter = require(script.Parent:WaitForChild("BannerPresenter"))
local RarityStyles = require(script.Parent:WaitForChild("RarityStyles"))
local RewardsController = require(script.Parent:WaitForChild("RewardsController"))
local StatTierColors = require(script.Parent:WaitForChild("StatTierColors"))
local SellController = require(script.Parent:WaitForChild("SellController"))
local SummonSettingsController = require(script.Parent:WaitForChild("SummonSettingsController"))
local Notifications = require(script.Parent.Parent:WaitForChild("Notifications"))
local TraitsController = require(script.Parent:WaitForChild("TraitsController"))
local UnitIndicators = require(script.Parent:WaitForChild("UnitIndicators"))
local TraitUnitSelection = require(script.Parent:WaitForChild("TraitUnitSelection"))
local TraitIcons = require(script.Parent:WaitForChild("TraitIcons"))
local InventoryCards = require(script.Parent:WaitForChild("InventoryCards"))
local InventoryController = {}

local function onClick(object, callback)
	if object:IsA("GuiButton") then
		object.Activated:Connect(callback)
	elseif object:IsA("GuiObject") then
		object.Active = true
		object.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				callback()
			end
		end)
	end
end

local function text(object, value)
	if object and (object:IsA("TextLabel") or object:IsA("TextButton")) then
		object.Text = value
	end
end

local function preview(viewport)
	if not viewport or not viewport:IsA("ViewportFrame") then
		return
	end

	local world = viewport:FindFirstChildOfClass("WorldModel")
	if not world then
		world = Instance.new("WorldModel")
		world.Parent = viewport
	end

	world:ClearAllChildren()
	local template = models.Find()
	if not template then
		return
	end

	local clone = template:Clone()
	if not clone then
		return
	end

	models.Clean(clone)
	clone.Parent = world
	clone:PivotTo(CFrame.new())
	local bounds, size = clone:GetBoundingBox()
	local camera = viewport:FindFirstChildOfClass("Camera")
	if not camera then
		camera = Instance.new("Camera")
		camera.Name = "UnitPreviewCamera"
		camera.Parent = viewport
	end

	local distance = math.max(size.X, size.Y, size.Z, 2) * 1.8
	camera.CFrame =
		CFrame.lookAt(bounds.Position + Vector3.new(0, size.Y * 0.1, distance), bounds.Position)
	viewport.CurrentCamera = camera
	return true
end

function InventoryController.Start(frames, navigation)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local remote = ReplicatedStorage:WaitForChild("LobbyUnitsRequest", 15)
	if not remote or not remote:IsA("RemoteFunction") then
		warn("Unit service unavailable")
		return
	end

	local units = frames:WaitForChild("Units")
	local scroll = units:WaitForChild("Holder"):WaitForChild("ScrollingFrame")
	local info = units:WaitForChild("Info")
	local traitList = frames:WaitForChild("Traits"):WaitForChild("TraitChangeFrame")
	local equipButton = units:WaitForChild("Buttons"):WaitForChild("EquipBtn")
	local summon = frames:WaitForChild("Summon")
	local summonButtons = summon:WaitForChild("Buttons")
	local banner = BannerPresenter.new(summon, preview)
	local hud = playerGui:WaitForChild("Hud", 15)
	if not hud then
		warn("Hud GUI missing")
		return
	end

	local hotbar = hud:WaitForChild("Towers"):WaitForChild("Main")
	local assets = ReplicatedStorage:WaitForChild("Assets", 15)
	local templates = assets and assets:FindFirstChild("UITemp")
	local template = templates and templates:FindFirstChild("UnitTemp")
	if not template or not template:IsA("Frame") or not template.Archivable then
		warn("Missing archivable ReplicatedStorage.Assets.UITemp.UnitTemp")
		return
	end

	local storageButton = units:FindFirstChild("Expand")
	local storageLabel = storageButton and storageButton:FindFirstChild("TextLabel")
	local layout = scroll:FindFirstChildOfClass("UIListLayout")
		or scroll:FindFirstChildOfClass("UIGridLayout")
	local authoredSize = template.Size
	if layout and layout:IsA("UIListLayout") then
		layout.FillDirection = Enum.FillDirection.Horizontal
		local ok = pcall(function()
			layout.Wraps = true
		end)
		if not ok then
			warn("Inventory UIListLayout does not support Wraps; use an up-to-date Studio version")
		end
	end

	scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollingEnabled = true
	local pendingCanvas = false

	local function updateCanvas()
		if pendingCanvas or not layout then
			return
		end
		pendingCanvas = true
		task.defer(function()
			pendingCanvas = false
			if not scroll.Parent or not layout.Parent then
				return
			end

			local padding = scroll:FindFirstChildOfClass("UIPadding")
			local height = layout.AbsoluteContentSize.Y
			if padding then
				local viewportHeight = scroll.AbsoluteWindowSize.Y
				height += padding.PaddingTop.Offset + padding.PaddingBottom.Offset + (padding.PaddingTop.Scale + padding.PaddingBottom.Scale) * viewportHeight
			end

			scroll.CanvasSize =
				UDim2.fromOffset(0, math.ceil(math.max(scroll.AbsoluteWindowSize.Y, height)))
		end)
	end

	local function resizeCards()
		if not layout or not layout:IsA("UIListLayout") then
			updateCanvas()
			return
		end

		local window = scroll.AbsoluteWindowSize
		if window.X < 1 or window.Y < 1 then
			return
		end

		local width =
			math.max(1, math.floor(authoredSize.X.Scale * window.X + authoredSize.X.Offset + 0.5))
		local height =
			math.max(1, math.floor(authoredSize.Y.Scale * window.Y + authoredSize.Y.Offset + 0.5))
		local size = UDim2.fromOffset(width, height)
		for _, child in ipairs(scroll:GetChildren()) do
			if
				child:IsA("GuiObject")
				and child:GetAttribute("LobbyGeneratedUnit")
				and child.Size ~= size
			then
				child.Size = size
			end
		end

		updateCanvas()
	end

	if layout then
		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
	else
		warn("Units inventory ScrollingFrame has no list or grid layout")
	end

	scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(resizeCards)
	units:GetPropertyChangedSignal("Visible"):Connect(function()
		if units.Visible then
			task.defer(resizeCards)
		end
	end)
	local data = { Inventory = {}, Equipped = {}, Capacity = 100 }
	local selected, busy = nil, false
	local sellController, summonSettings, traitsController, inventoryCards
	local traitSelection = TraitUnitSelection.new(navigation, function(unitId)
		if traitsController then
			traitsController.SelectUnit(unitId)
		end
	end)

	units:GetPropertyChangedSignal("Visible"):Connect(function()
		if not units.Visible then
			traitSelection.Cancel()
		end
	end)

	local function getUnit(id)
		for _, unit in ipairs(data.Inventory) do
			if unit.Id == id then
				return unit
			end
		end
	end

	local function equipped(id)
		return table.find(data.Equipped, id) ~= nil
	end

	local function renderInfo()
		local unit = selected and getUnit(selected)
		info.Visible = unit ~= nil
		TraitIcons.Update(info:FindFirstChild("TraitIcon"), unit and unit.Trait, traitList)
		if not unit then
			return
		end

		text(info:FindFirstChild("Units Name"), unit.Name)
		local rarityLabel = info:FindFirstChild("Tier")
		text(rarityLabel, unit.Rarity)
		RarityStyles.Apply(rarityLabel, unit.Rarity, "Stroke")
		for _, stat in ipairs({ { "DMG", "Damage" }, { "RNG", "Range" }, { "SPA", "SPA" } }) do
			local section = info:FindFirstChild(stat[1])
			local label = section and section:FindFirstChild("TextLabel")
			if label and (label:IsA("TextLabel") or label:IsA("TextButton")) then
				local grade = unit.StatTiers[stat[2]]
				local color = StatTierColors[grade] or "FFFFFF"

				local gradient = label:FindFirstChildOfClass("UIGradient")
				if gradient then
					gradient.Enabled = false
				end

				label.RichText = true
				label.TextColor3 = Color3.new(1, 1, 1)
				label.Text = string.format(
					'%s <font color="#%s">[%s]</font>',
					tostring((unit.EffectiveStats or unit.Stats)[stat[2]]),
					color,
					grade
				)
			end
		end

		local exp = info:FindFirstChild("ExpBar")
		if exp then
			text(exp:FindFirstChild("Lvl"), "Lv. " .. unit.Level)
			text(
				exp:FindFirstChild("Exp"),
				string.format("%d/%d XP", unit.XP or 0, unit.XPRequired or 100)
			)
		end

		text(equipButton:FindFirstChild("TextLabel"), equipped(unit.Id) and "Unequip" or "Equip")
		preview(info:FindFirstChild("ViewportFrame"))
	end

	local function renderHotbar()
		for index = 1, 6 do
			local slot = hotbar:FindFirstChild("Loadout" .. index)
			local card = slot and slot:FindFirstChild("Unit")
			if card and card:IsA("GuiObject") then
				local unit = data.Equipped[index] and getUnit(data.Equipped[index])
				card.Visible = unit ~= nil
				TraitIcons.Update(card:FindFirstChild("TraitIcon"), unit and unit.Trait, traitList)
				if unit then
					text(card:FindFirstChild("Name"), unit.Name)
					text(card:FindFirstChild("Lvl"), "Lv. " .. unit.Level)
					RarityStyles.Apply(
						card:FindFirstChildOfClass("UIStroke"),
						unit.Rarity,
						"Stroke"
					)
					RarityStyles.Apply(card:FindFirstChild("Glow"), unit.Rarity, "Glow")
					preview(card:FindFirstChild("ViewportFrame"))
				end
			elseif slot then
				warn("Missing authored hotbar Unit: " .. slot.Name)
			end
		end
	end

	local function render()
		if sellController then
			sellController.ResetCardStyles()
		end

		local cards = inventoryCards.Sync(data.Inventory)
		for _, unit in ipairs(data.Inventory) do
			local card = cards[unit.Id]
			if card then
				card.Visible = true
				UnitIndicators.UpdateBadge(card, unit, data.Equipped)
				TraitIcons.Update(card:FindFirstChild("TraitIcon"), unit.Trait, traitList)
				text(card:FindFirstChild("Name"), unit.Name)
				text(card:FindFirstChild("Lvl"), "Lv. " .. unit.Level)
				RarityStyles.Apply(card:FindFirstChildOfClass("UIStroke"), unit.Rarity, "Stroke")
				RarityStyles.Apply(card:FindFirstChild("Glow"), unit.Rarity, "Glow")
				preview(card:FindFirstChild("ViewportFrame"))
			end
		end

		if sellController then
			sellController.ReapplyStyles()
		end

		text(storageLabel, string.format("Units: %d/%d", #data.Inventory, data.Capacity or 100))
		resizeCards()
		renderInfo()
		renderHotbar()
	end

	local function request(action, argument)
		if busy then
			return false, { Error = "Please wait" }
		end
		busy = true
		local ok, response = pcall(remote.InvokeServer, remote, action, argument)
		if not ok or not response or not response.Ok then
			busy = false
			local message = tostring(ok and response and response.Error or response)
			warn("Units: " .. message)
			if action == "Summon" then
				if ok and response and response.Code == "InsufficientGems" then
					local required, current = response.RequiredGems, response.CurrentGems
					if type(required) == "number" and type(current) == "number" then
						Notifications.Show(
							"Not enough Gems",
							string.format(
								"%dx summon costs %s Gems. You need %s more.",
								argument,
								Notifications.FormatNumber(required),
								Notifications.FormatNumber(math.max(0, required - current))
							)
						)
					else
						RewardsController.ShowError(summon, message)
					end
				else
					Notifications.Show("Summon failed", message)
				end
			end

			return false, { Error = message }
		end
		data = response.Data
		banner.SetBanner(response.Banner)
		if summonSettings then
			summonSettings.Update(data)
		end
		if traitsController then
			traitsController.Update(data)
		end

		if action == "Summon" then
			for index = #response.Summoned, 1, -1 do
				if not response.Summoned[index].AutoSold then
					selected = response.Summoned[index].Id
					break
				end
			end
		end

		if action ~= "SetAutoSell" then
			render()
		end

		if action == "Summon" then
			local animated, err = pcall(
				RewardsController.Play,
				summon,
				response.Summoned,
				template,
				preview,
				response.Banner
			)
			if not animated then
				warn("Summon reveal failed: " .. tostring(err))
			end
		end
		busy = false
		return true, response
	end
	sellController = SellController.new(units, scroll, function(ids)
		return request("Sell", ids)
	end)
	inventoryCards = InventoryCards.new(template, scroll, function(card)
		sellController.BindCard(card, function(id)
			selected = id
			renderInfo()
			traitSelection.Choose(id)
		end)
	end)
	summonSettings = SummonSettingsController.new(frames, request)
	traitsController = TraitsController.new(frames, request, {
		OpenUnitSelection = traitSelection.Open,
		Preview = preview,
	})
	onClick(equipButton, function()
		if selected then
			request("Equip", selected)
		end
	end)
	local one, ten =
		summonButtons:FindFirstChild("x1") or summonButtons:FindFirstChild("1x"),
		summonButtons:FindFirstChild("x10") or summonButtons:FindFirstChild("10x")
	if one then
		onClick(one, function()
			request("Summon", 1)
		end)
	end

	if ten then
		onClick(ten, function()
			request("Summon", 10)
		end)
	end

	request("Get")
	task.spawn(function()
		while summon.Parent do
			if banner.Tick() then
				request("Get")
			end

			task.wait(1)
		end
	end)
end

return InventoryController
