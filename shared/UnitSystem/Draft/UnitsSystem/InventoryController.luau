--// Setup \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local models = require(script.Parent:WaitForChild("ModelUtil"))
local BannerPresenter = require(script.Parent:WaitForChild("BannerPresenter"))
local RarityStyles = require(script.Parent:WaitForChild("RarityStyles"))
local RarityMotion = require(script.Parent:WaitForChild("RarityMotion"))
local RewardsController = require(script.Parent:WaitForChild("RewardsController"))
local SummonSettingsController = require(script.Parent:WaitForChild("SummonSettingsController"))
local Notifications = require(script.Parent.Parent:WaitForChild("Notifications"))
local TraitsController = require(script.Parent:WaitForChild("TraitsController"))
local TraitUnitSelection = require(script.Parent:WaitForChild("TraitUnitSelection"))
local TraitIcons = require(script.Parent:WaitForChild("TraitIcons"))
local UnitsView = require(script.Parent:WaitForChild("UnitsView"))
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

local function preview(viewport, unit)
	if not viewport or not viewport:IsA("ViewportFrame") then
		return
	end

	local world = viewport:FindFirstChildOfClass("WorldModel")
	if not world then
		world = Instance.new("WorldModel")
		world.Parent = viewport
	end

	world:ClearAllChildren()
	local template = unit and models.Find(unit.UnitId)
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

	local traitList = frames:WaitForChild("Traits"):WaitForChild("TraitChangeFrame")
	local summon = frames:WaitForChild("Summon")
	local summonButtons = summon:WaitForChild("Buttons")
	local banner = BannerPresenter.new(summon, preview)
	local hotbar = frames:WaitForChild("Towers"):WaitForChild("Main")
	RarityMotion.StartHotbar(hotbar)
	local data = { Inventory = {}, Equipped = {}, Capacity = 100 }
	local selected, busy = nil, false
	local summonSettings, traitsController, view
	local traitSelection = TraitUnitSelection.new(navigation, function(unitId)
		if traitsController then
			traitsController.SelectUnit(unitId)
		end
	end)

	local unitsFrame = frames:WaitForChild("Units")
	unitsFrame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not unitsFrame.Visible then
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
					preview(card:FindFirstChild("ViewportFrame"), unit)
				end
			elseif slot then
				warn("Missing authored hotbar Unit: " .. slot.Name)
			end
		end
	end

	local function render()
		view.Render(data, selected)
		selected = nil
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
			local fx = game:GetService("ReplicatedStorage"):FindFirstChild("StarFX")
			local cutscene = fx and fx:FindFirstChild("PlaySummon")
			local animated, err = pcall(function()
				game:GetService("ReplicatedStorage").StarFX.PlaySummon:Invoke(response.Summoned)
			end)

			if not animated then
				warn("Summon reveal failed: " .. tostring(err))
			end
		end
		busy = false
		return true, response
	end
	view = UnitsView.Start(frames, {
		Select = traitSelection.Choose,
		Equip = function(id)
			return request("Equip", id)
		end,
		Sell = function(ids)
			return request("Sell", ids)
		end,
	})
	summonSettings = SummonSettingsController.new(frames, request)
	traitsController = TraitsController.new(frames, request, {
		OpenUnitSelection = traitSelection.Open,
		Preview = preview,
	})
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

	local refreshingGrant = false
	Players.LocalPlayer:GetAttributeChangedSignal("LobbyInventoryRevision"):Connect(function()
		if refreshingGrant then
			return
		end
		refreshingGrant = true
		task.spawn(function()
			repeat
				local revision = Players.LocalPlayer:GetAttribute("LobbyInventoryRevision")
				task.wait(0.3)
				while busy and summon.Parent do
					task.wait(0.2)
				end
				if not summon.Parent then
					break
				end
				local success = request("Get")
				if
					success
					and revision == Players.LocalPlayer:GetAttribute("LobbyInventoryRevision")
				then
					break
				end
			until not summon.Parent
			refreshingGrant = false
		end)
	end)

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
