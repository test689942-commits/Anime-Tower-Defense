--// Services \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
task.spawn(function()
	require(script:WaitForChild("EndScreen")).Start(player, playerGui)
end)
local frames = script.Parent
local main = frames:WaitForChild("Towers"):WaitForChild("Main")
local assets = ReplicatedStorage:WaitForChild("Assets")
local models = assets:WaitForChild("Models"):WaitForChild("Units")
local geometry = require(ReplicatedStorage:WaitForChild("GameTowers"):WaitForChild("PlacementGeometry"))
local remote = ReplicatedStorage:WaitForChild("GameTowersRequest")
local path = Workspace:WaitForChild("Map"):WaitForChild("Path")
local vfx = assets:WaitForChild("VFX")
local aoeAssets = vfx:WaitForChild("AoeAssets")
local highlightTemplate = aoeAssets:WaitForChild("HighLight")
local outlineTemplate = vfx:WaitForChild("Highlight")
local RangeVisuals = require(script:WaitForChild("RangeVisuals"))
local UnitSelection = require(script:WaitForChild("UnitSelection"))
local AttackIndicators = require(script:WaitForChild("AttackIndicators"))
local indicators = AttackIndicators.new()
local hints = playerGui:WaitForChild("PlacementHints")
local hintList = hints:WaitForChild("List")
local hintScale = hintList:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
hintScale.Parent = hintList
hints.Enabled = false

local TOWER_COLLISION_GROUP = "TD_UnitNonColliding"
local HINT_GAP = 24
local HINT_DISTANCE = 30
local MIN_HINT_SCALE = 0.55
local MAX_HINT_SCALE = 1.4
local ranges = RangeVisuals.new()
local selection = UnitSelection.new(player, playerGui:WaitForChild("UnitPanelGui"):WaitForChild("Panel"), function(model)
	ranges.Show(model:GetAttribute("Range"), model:GetAttribute("MaxRange"))
end)
local outline = assert(outlineTemplate:Clone(), "VFX.Highlight must be Archivable")
assert(outline:IsA("Highlight"), "VFX.Highlight must be a Highlight instance")
outline.Enabled = false
outline.Adornee = nil
outline.Parent = Workspace.CurrentCamera
local selectedOutline = assert(outlineTemplate:Clone(), "VFX.Highlight must be Archivable")
selectedOutline.Enabled = false
selectedOutline.Adornee = nil
selectedOutline.Parent = Workspace.CurrentCamera

--// State \\--

local units = {}
local selected, preview, previewHighlight, target, radius
local placementRotation = 0
local rotationTarget = 0
local smoothedRotation = 0
local sending = false
local hasPosition = false
local lastValidity
local footOffset, smoothed

local FOLLOW_SPEED = 18
local TILT_SPEED = 12
local ROTATION_SPEED = 14
local TILT_PER_STUD = math.rad(6)
local MAX_TILT = math.rad(14)

local baseRotation
local lean = Vector3.zero
local ground = geometry.FindBaseplate(Workspace)
local touchPosition
local blockedBy
local status

local function setStatus(value)
	if status ~= value then
		status = value
		player:SetAttribute("GamePlacementStatus", value)
	end
end

--// Models \\--

local function templateFor(unit)
	local name = unit.UnitId == "Sukuna" and "Sukuna" or "Temp Unit"
	local template = models:FindFirstChild(name)
	return template and template:IsA("Model") and template or nil
end

local function clean(model, animated)
	local root = animated and (model:FindFirstChild("HumanoidRootPart", true) or model.PrimaryPart)
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BaseScript") or item:IsA("ModuleScript") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = not animated or root == nil or item == root
			pcall(function()
				item.CollisionGroup = TOWER_COLLISION_GROUP
			end)
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		end
	end
end

local function assignPreviewCollisionGroup(model)
	local ready = true
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			local ok = pcall(function()
				item.CollisionGroup = TOWER_COLLISION_GROUP
			end)
			ready = ready and ok
		end
	end
	return ready
end

local function playPreviewIdle(model, unit)
	if unit.UnitId ~= "Sukuna" then
		return
	end
	local animations = assets:FindFirstChild("Animations")
	local sukuna = animations and animations:FindFirstChild("Sukuna's Anims")
	local idle = sukuna and sukuna:FindFirstChild("Idle")
	local controller = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildOfClass("AnimationController")
	if not idle or not idle:IsA("Animation") or not controller or not model.Parent then
		return
	end
	local animator = controller:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = controller
	end
	local ok, track = pcall(animator.LoadAnimation, animator, idle)
	if ok then
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Idle
		track:Play(0.2)
	end
end

local function previewInViewport(viewport, unit)
	if not viewport or not viewport:IsA("ViewportFrame") then
		return
	end
	local world = viewport:FindFirstChildOfClass("WorldModel")
	if not world then
		world = Instance.new("WorldModel")
		world.Parent = viewport
	end
	world:ClearAllChildren()
	local template = templateFor(unit)
	local clone = template and template:Clone()
	if not clone then
		return
	end
	clean(clone)
	clone.Parent = world
	clone:PivotTo(CFrame.new())
	local bounds, size = clone:GetBoundingBox()
	local camera = viewport:FindFirstChildOfClass("Camera")
	if not camera then
		camera = Instance.new("Camera")
		camera.Parent = viewport
	end
	local distance = math.max(size.X, size.Y, size.Z, 2) * 1.8
	camera.CFrame = CFrame.lookAt(bounds.Position + Vector3.new(0, size.Y * 0.1, distance), bounds.Position)
	viewport.CurrentCamera = camera
end

--// Hotbar \\--

local function text(parent, name, value)
	local label = parent:FindFirstChild(name)
	if label and (label:IsA("TextLabel") or label:IsA("TextButton")) then
		label.Text = value
	end
end

local rarityGradients = {}
local missingRarities = {}

local function applyRarity(target, rarity)
	local folder = assets:FindFirstChild("UIGradient")
	local source = folder and type(rarity) == "string" and folder:FindFirstChild(rarity)
	local gradient = target and target:FindFirstChildOfClass("UIGradient")
	if not gradient or not source or not source:IsA("UIGradient") then
		if not missingRarities[rarity or "?"] then
			missingRarities[rarity or "?"] = true
			warn("Missing hotbar rarity gradient: " .. tostring(rarity))
		end
		return
	end
	if not rarityGradients[gradient] or gradient.Name ~= rarity then
		gradient.Rotation = source.Rotation
	end
	gradient.Name = rarity
	gradient.Color = source.Color
	gradient.Transparency = source.Transparency
	gradient.Offset = source.Offset
	gradient.Enabled = true
	rarityGradients[gradient] = true
	if target:IsA("UIStroke") then
		target.Color = Color3.new(1, 1, 1)
	elseif target:IsA("ImageLabel") or target:IsA("ImageButton") then
		target.ImageColor3 = Color3.new(1, 1, 1)
	end
end

local function animateRarity(dt)
	for gradient in pairs(rarityGradients) do
		if not gradient.Parent then
			rarityGradients[gradient] = nil
		elseif gradient.Enabled then
			gradient.Rotation = (gradient.Rotation + 35 * math.min(dt, 0.1)) % 360
		end
	end
end

local function renderHotbar()
	for index = 1, 6 do
		local slot = main:FindFirstChild("Loadout" .. index)
		local card = slot and slot:FindFirstChild("Unit")
		local unit = units[index]
		if card and card:IsA("GuiObject") then
			card.Visible = unit ~= nil
			local traitIcon = card:FindFirstChild("TraitIcon")
			if traitIcon and traitIcon:IsA("GuiObject") then
				traitIcon.Visible = false
			end
			if unit then
				applyRarity(card:FindFirstChildOfClass("UIStroke"), unit.Rarity)
				applyRarity(card:FindFirstChild("Glow"), unit.Rarity)
				text(card, "Name", unit.Name)
				text(card, "Lvl", "Lv. " .. unit.Level)
				previewInViewport(card:FindFirstChild("ViewportFrame"), unit)
			end
		end
	end
end

local function refresh()
	local ok, response = pcall(remote.InvokeServer, remote, "Get")
	if ok and type(response) == "table" and response.Ok and type(response.Units) == "table" then
		units = response.Units
		renderHotbar()
		return true
	end
	return false
end

--// Placement Preview \\--

local function moveHints(position)
	local camera = Workspace.CurrentCamera
	local centre = position + Vector3.yAxis * footOffset.Y
	local side = camera.CFrame.RightVector * radius
	local rightEdge, onScreen = camera:WorldToScreenPoint(centre + side)
	local scale = math.clamp(HINT_DISTANCE / math.max(rightEdge.Z, 1), MIN_HINT_SCALE, MAX_HINT_SCALE)

	hintScale.Scale = scale

	local width = hintList.Size.X.Offset * scale
	local x = rightEdge.X + HINT_GAP * scale

	if x + width > hints.AbsoluteSize.X then
		local leftEdge = camera:WorldToScreenPoint(centre - side)

		x = leftEdge.X - HINT_GAP * scale - width
	end

	hintList.AnchorPoint = Vector2.new(0, 0.5)
	hintList.Position = UDim2.fromOffset(x, rightEdge.Y)
	hints.Enabled = onScreen
end

local function cancel()
	hints.Enabled = false
	selected, target, radius = nil, nil, nil
	placementRotation = 0
	rotationTarget = 0
	smoothedRotation = 0
	blockedBy = nil
	hasPosition = false
	lastValidity = nil
	footOffset, smoothed = nil, nil
	baseRotation = nil
	lean = Vector3.zero
	ranges.Hide()
	selection.Hide()
	indicators.SetSelected(nil)
	outline.Adornee = nil
	outline.Enabled = false
	selectedOutline.Adornee = nil
	selectedOutline.Enabled = false
	setStatus("Idle")
	if preview then
		preview:Destroy()
		preview = nil
	end
	if previewHighlight then
		previewHighlight:Destroy()
		previewHighlight = nil
	end
end

local function choose(index)
	if sending then
		return
	end
	if selected == index then
		cancel()
		return
	end
	cancel()
	local unit = units[index]
	if not unit then
		setStatus("EmptySlot")
		return
	end
	if unit.UnitId ~= "Sukuna" then
		setStatus("UnitNotPlaceable")
		warn("Placement: " .. unit.Name .. " is not placeable yet.")
		return
	end
	local template = templateFor(unit)
	local clone = template and template:Clone()
	if not clone then
		setStatus("ModelMissing")
		warn("Placement: Sukuna model is missing or cannot be cloned.")
		return
	end
	clean(clone, true)
	local foot, footprintRadius = geometry.ModelFootprint(clone)
	radius = footprintRadius
	footOffset = clone:GetPivot().Position - foot
	baseRotation = clone:GetPivot().Rotation
	preview = clone
	selected = index
	if unit.Stats then
		ranges.Show(unit.Stats.Range, unit.MaxRange)
	end
	setStatus("Selected")
	warn("Placement: Sukuna selected. Move over the Baseplate and click to place.")
	clone.Parent = Workspace.CurrentCamera
	task.spawn(function()
		while preview == clone and clone.Parent do
			if assignPreviewCollisionGroup(clone) then
				break
			end
			RunService.Heartbeat:Wait()
		end
	end)
	task.spawn(playPreviewIdle, clone, unit)
	local highlight = highlightTemplate:Clone()
	if highlight and highlight:IsA("BasePart") then
		highlight.Anchored = true
		highlight.CanCollide = false
		highlight.CanTouch = false
		highlight.CanQuery = false
		for _, item in ipairs(highlight:GetDescendants()) do
			if item:IsA("BaseScript") or item:IsA("ModuleScript") then
				item:Destroy()
			elseif item:IsA("ParticleEmitter") then
				item.LockedToPart = true
			end
		end
		previewHighlight = highlight
	end
end

local function groundPoint()
	local camera = Workspace.CurrentCamera
	if not ground or not ground.Parent then
		ground = geometry.FindBaseplate(Workspace)
	end
	if not camera or not ground or not ground.CanQuery then
		return nil, "BaseplateUnavailable"
	end
	local ray
	if touchPosition then
		ray = camera:ScreenPointToRay(touchPosition.X, touchPosition.Y)
	else
		local mouse = UserInputService:GetMouseLocation()
		ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { ground }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
	if not hit then
		return nil, "CursorOffBaseplate"
	end
	if hit.Normal.Y < 0.98 then
		return hit.Position, "GroundNotFlat"
	end
	if not geometry.InsideGround(ground, hit.Position, radius) then
		return hit.Position, "OutsideGroundEdge"
	end
	local blocked, part = geometry.PathBlocked(path, hit.Position, radius)
	if blocked then
		return hit.Position, "BlockedByPath", part
	end
	local towers = Workspace:FindFirstChild("PlacedTowers")
	for _, tower in ipairs(towers and towers:GetChildren() or {}) do
		local position = tower:GetAttribute("PlacementPosition")
		local otherRadius = tower:GetAttribute("PlacementRadius")
		if position and otherRadius then
			local delta = position - hit.Position
			if Vector2.new(delta.X, delta.Z).Magnitude < radius + otherRadius then
				return hit.Position, "BlockedByUnit"
			end
		end
	end
	return hit.Position, "ReadyToPlace"
end

local function updateOutline()
	local chosen = selection.Get()
	if selectedOutline.Parent ~= Workspace.CurrentCamera then
		selectedOutline.Parent = Workspace.CurrentCamera
	end
	selectedOutline.Adornee = chosen
	selectedOutline.Enabled = chosen ~= nil
	local model = preview
	if not model and UserInputService.MouseEnabled and not touchPosition then
		local position = UserInputService:GetMouseLocation()
		local blocked = false
		for _, object in ipairs(playerGui:GetGuiObjectsAtPosition(position.X, position.Y)) do
			if object.Active then
				blocked = true
				break
			end
		end
		if not blocked then
			local ignored = { Workspace.CurrentCamera }
			if player.Character then
				table.insert(ignored, player.Character)
			end
			model = selection.HoverAt({ Position = position }, ignored)
		end
	end
	if outline.Parent ~= Workspace.CurrentCamera then
		outline.Parent = Workspace.CurrentCamera
	end
	if model == chosen then
		model = nil
	end
	outline.Adornee = model
	outline.Enabled = model ~= nil
end

RunService.RenderStepped:Connect(function(dt)
	animateRarity(dt)
	updateOutline()
	indicators.SetSelected(selection.Get())
	if not preview or not selected then
		local model = selection.Get()
		if model then
			local position = model:GetAttribute("PlacementPosition")
			ranges.Update(position, dt)
		else
			ranges.Hide()
		end
		return
	end
	local position, reason, obstacle = groundPoint()
	blockedBy = obstacle
	local valid = reason == "ReadyToPlace"
	target = valid and position or nil
	setStatus(reason)
	if lastValidity ~= valid then
		lastValidity = valid
		for _, part in ipairs(preview:GetDescendants()) do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = valid and 0 or 0.4
			end
		end
		if previewHighlight and not valid then
			previewHighlight.Parent = nil
			for _, item in ipairs(previewHighlight:GetDescendants()) do
				if item:IsA("ParticleEmitter") then
					item:Clear()
				end
			end
		end
	end
	if not position then
		ranges.Update(nil)
		return
	end
	if hasPosition then
		smoothed = smoothed:Lerp(position, 1 - math.exp(-dt * FOLLOW_SPEED))
	else
		smoothed = position
		hasPosition = true
	end
	lean = lean:Lerp((position - smoothed) * Vector3.new(1, 0, 1), 1 - math.exp(-dt * TILT_SPEED))

	local tilt = CFrame.identity

	if lean.Magnitude > 0.001 then
		local angle = math.min(lean.Magnitude * TILT_PER_STUD, MAX_TILT)

		tilt = CFrame.fromAxisAngle(lean.Unit:Cross(Vector3.yAxis), angle)
	end

	smoothedRotation += (rotationTarget - smoothedRotation) * (1 - math.exp(-dt * ROTATION_SPEED))
	local rotation = CFrame.Angles(0, smoothedRotation, 0)
	preview:PivotTo(CFrame.new(smoothed) * tilt * rotation * CFrame.new(footOffset) * baseRotation)
	moveHints(smoothed)
	ranges.Update(smoothed, dt)
	if previewHighlight and valid then
		local lift = Vector3.yAxis * (previewHighlight.Size.Y / 2)
		previewHighlight.CFrame = CFrame.new(smoothed + lift) * previewHighlight.CFrame.Rotation
		if not previewHighlight.Parent then
			previewHighlight.Parent = Workspace.CurrentCamera
			for _, item in ipairs(previewHighlight:GetDescendants()) do
				if item:IsA("ParticleEmitter") and item.Enabled then
					item:Emit(1)
				end
			end
		end
	end
end)

--// Input \\--

local function slotAt(input)
	local position = input.Position
	local objects = playerGui:GetGuiObjectsAtPosition(position.X, position.Y)
	for _, object in ipairs(objects) do
		for index = 1, 6 do
			local slot = main:FindFirstChild("Loadout" .. index)
			if slot and slot.Visible and (object == slot or object:IsDescendantOf(slot)) then
				return index
			end
		end
	end
end

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch then
		touchPosition = input.Position
	elseif input.UserInputType == Enum.UserInputType.MouseMovement then
		touchPosition = nil
	end
end)
local numberSlots = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6,
}

UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.Escape then
		cancel()
		return
	end
	if not processed and not UserInputService:GetFocusedTextBox() and preview and selected and not sending then
		if input.KeyCode == Enum.KeyCode.C then
			cancel()
			return
		elseif input.KeyCode == Enum.KeyCode.R then
			placementRotation = (placementRotation + 1) % 4
			rotationTarget += math.pi / 2
			return
		end
	end
	local keySlot = numberSlots[input.KeyCode]
	if keySlot then
		if not processed and not UserInputService:GetFocusedTextBox() then
			choose(keySlot)
		end
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local slot = slotAt(input)
	if slot then
		choose(slot)
		return
	end
	if processed then
		if selected then
			warn("Placement: A UI element is blocking this click.")
		end
		return
	end
	if not selected then
		local ignored = { Workspace.CurrentCamera }
		if player.Character then
			table.insert(ignored, player.Character)
		end
		local model = selection.At(input, ignored)
		if model and model == selection.Get() then
			return
		end
		ranges.Hide()
		if selection.Show(model) then
			ranges.Show(model:GetAttribute("Range"), model:GetAttribute("MaxRange"))
		else
			selection.Hide()
		end
		return
	end
	if sending then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch then
		touchPosition = input.Position
		local position, reason, obstacle = groundPoint()
		blockedBy = obstacle
		setStatus(reason)
		target = reason == "ReadyToPlace" and position or nil
	end
	if not target then
		local detail = blockedBy and (" (" .. blockedBy:GetFullName() .. ")") or ""
		warn("Placement: " .. tostring(status) .. detail)
		return
	end
	sending = true
	local slot, position, rotation = selected, target, placementRotation
	task.spawn(function()
		local ok, response = pcall(remote.InvokeServer, remote, "Place", slot, position, rotation)
		sending = false
		if ok and type(response) == "table" and response.Ok then
			cancel()
			setStatus("Placed")
		else
			local message = tostring(ok and response and response.Error or response)
			setStatus("ServerRejected")
			warn("Placement: " .. message)
		end
	end)
end)

--// Cmdr Placement \\--

local cmdrPlacement = ReplicatedStorage:WaitForChild("GameCmdrPlacement")
cmdrPlacement.OnClientEvent:Connect(function(slot)
	if type(slot) == "number" and slot % 1 == 0 and slot >= 1 and slot <= 6 then
		if selected == slot then
			cancel()
		end
		choose(slot)
	end
end)

--// Upgrades \\--

local upgrading = false
local function upgrade(model)
	if upgrading then
		return
	end
	upgrading = true
	task.spawn(function()
		local ok, response = pcall(remote.InvokeServer, remote, "Upgrade", model)
		upgrading = false
		if not ok or type(response) ~= "table" or not response.Ok then
			warn("Upgrade: " .. tostring(ok and response and response.Error or response))
		end
	end)
end
selection.BindUpgrade(upgrade)

--// Sell and Target \\--

local selling = false
local function sell(model)
	if selling then
		return
	end
	selling = true
	task.spawn(function()
		local ok, response = pcall(remote.InvokeServer, remote, "Sell", model)
		selling = false
		if ok and type(response) == "table" and response.Ok then
			if selection.Get() == model then
				cancel()
			end
		else
			warn("Sell: " .. tostring(ok and response and response.Error or response))
		end
	end)
end
selection.BindSell(sell)

local changingTarget = false
selection.BindTarget(function(model)
	if changingTarget then
		return
	end
	changingTarget = true
	task.spawn(function()
		local ok, response = pcall(remote.InvokeServer, remote, "Target", model)
		changingTarget = false
		if not ok or type(response) ~= "table" or not response.Ok then
			warn("Target: " .. tostring(ok and response and response.Error or response))
		end
	end)
end)

--// Unit Hotkeys \\--

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard or UserInputService:GetFocusedTextBox()
		or selected or preview or sending
	then
		return
	end
	if input.KeyCode ~= Enum.KeyCode.E and input.KeyCode ~= Enum.KeyCode.X then
		return
	end
	local model = selection.Get()
	if not model then
		return
	end
	if input.KeyCode == Enum.KeyCode.E then
		upgrade(model)
	else
		sell(model)
	end
end)

--// Enemy Health Bars \\--

task.spawn(function()
	local bars = require(script:WaitForChild("EnemyHealthBars"))
	bars.Start()
end)

--// Combat Effects \\--

task.spawn(function()
	local effects = require(script:WaitForChild("TowerAttackEffects"))
	effects.Start()
end)

--// Initialization \\--

ReplicatedStorage:GetAttributeChangedSignal("MatchRound"):Connect(cancel)
player:GetAttributeChangedSignal("MatchLoadoutStatus"):Connect(function()
	if player:GetAttribute("MatchLoadoutStatus") == "Ready" then
		refresh()
	end
end)
refresh()
