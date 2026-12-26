--// Services \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

--// Modules \\--

local ModelUtil = require(script.Parent:WaitForChild("ModelUtil"))
local StatTierColors = require(script.Parent:WaitForChild("StatTierColors"))
local TraitIcons = require(script.Parent:WaitForChild("TraitIcons"))

local UnitsView = {}

--// Start \\--

function UnitsView.Start(frames, callbacks)
	--// Variables \\--

	local view = {}

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local leftGui = playerGui:WaitForChild("InventoryLeft")
	local rightGui = playerGui:WaitForChild("InventoryRight")
	local backdropGui = playerGui:WaitForChild("InventoryBackdrop")
	local main = frames:WaitForChild("Units")
	local traitList = frames:WaitForChild("Traits"):WaitForChild("TraitChangeFrame")

	local panelModel = workspace:WaitForChild("InventoryPanels")
	local leftPart = panelModel:WaitForChild("LeftPanelPart")
	local rightPart = panelModel:WaitForChild("RightPanelPart")
	local backdropPart = panelModel:WaitForChild("BackdropPart")

	leftGui.Adornee = leftPart
	rightGui.Adornee = rightPart
	backdropGui.Adornee = backdropPart

	local backdrop = backdropGui:WaitForChild("Backdrop")
	local leftPanel = leftGui:WaitForChild("LeftPanel")
	local rightPanel = rightGui:WaitForChild("RightPanel")
	local preview = main:WaitForChild("Preview")
	local closeImage = main:WaitForChild("X")

	local unitList = leftPanel:WaitForChild("UnitList")
	local topButtons = leftPanel:WaitForChild("TopButtons")
	local searchBox = topButtons:WaitForChild("SearchBar"):FindFirstChild("TextBox", true)
	local filterLabel = topButtons:WaitForChild("Filter"):FindFirstChild("Label", true)
	local sellLabel = topButtons:WaitForChild("Sell"):FindFirstChild("Label", true)

	local equipButton = rightPanel:WaitForChild("EquipButton")
	local equipLabel = equipButton:WaitForChild("Label")
	local unitTitle = rightPanel:WaitForChild("UnitName")

	local assets = ReplicatedStorage:WaitForChild("Assets")
	local gradientFolder = assets:WaitForChild("UIGradient")

	local FILTERS = { "All", "Secret", "Omega", "Mythic", "Legendary", "Epic", "Rare", "Uncommon", "Common" }
	local RARITY_NAMES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Omega", "Secret" }
	local RARITY_GRADIENTS = {}

	for _, rarityName in RARITY_NAMES do
		RARITY_GRADIENTS[rarityName] = gradientFolder:WaitForChild(rarityName == "Secret" and "secret" or rarityName).Color
	end

	local EQUIP_COLOR = Color3.fromHex("4dffa6")
	local UNEQUIP_COLOR = Color3.fromHex("ff4f87")

	local units = {}
	local cards = {}
	local cardsById = {}
	local markedCards = {}
	local selectedCard = nil
	local capacity = 100
	local filterIndex = 1
	local sellMode = false
	local confirmingSale = false
	local selling = false
	local isOpen = false
	local transitionId = 0

	--// Sounds \\--

	local function makeSound(assetId, volume, speed)
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. assetId
		sound.Volume = volume
		sound.PlaybackSpeed = speed
		sound.Parent = script

		return sound
	end

	local SOUNDS = {
		Hover = makeSound(139800881181209, 0.25, 1),
		Click = makeSound(88442833509532, 0.5, 1),
		Equip = makeSound(138323438407619, 0.55, 1),
		Unequip = makeSound(81904985537003, 0.55, 1),
		Sell = makeSound(82803453482376, 0.5, 1),
		Open = makeSound(127877437691780, 0.45, 1),
		Close = makeSound(74657965144290, 0.45, 1),
	}

	local function playSound(name)
		SoundService:PlayLocalSound(SOUNDS[name])
	end

	--// Animation \\--

	local function tween(instance, duration, goal, style, direction)
		local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
		local animation = TweenService:Create(instance, info, goal)
		animation:Play()

		return animation
	end

	local function animateButton(button, target, hoverSize, silentClick)
		local scale = Instance.new("UIScale")
		scale.Parent = target

		local hovering = false

		button.MouseEnter:Connect(function()
			hovering = true
			playSound("Hover")
			tween(scale, 0.18, { Scale = hoverSize }, Enum.EasingStyle.Back)
		end)

		button.MouseLeave:Connect(function()
			hovering = false
			tween(scale, 0.18, { Scale = 1 })
		end)

		button.MouseButton1Down:Connect(function()
			if not silentClick then
				playSound("Click")
			end

			tween(scale, 0.08, { Scale = 0.92 })
		end)

		button.MouseButton1Up:Connect(function()
			tween(scale, 0.2, { Scale = hovering and hoverSize or 1 }, Enum.EasingStyle.Back)
		end)
	end

	local function pop(target)
		local scale = target:FindFirstChildOfClass("UIScale")
		if not scale then return end

		scale.Scale = 0.85
		tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	--// Equip Button \\--

	local function gradientOf(light, middle, dark)
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex(light)),
			ColorSequenceKeypoint.new(0.5, Color3.fromHex(middle)),
			ColorSequenceKeypoint.new(1, Color3.fromHex(dark)),
		})
	end


	local EQUIPPED_GRADIENT = gradientOf("d6fff1", "14b88f", "032a24")
	local EQUIP_GRADIENT = gradientOf("d9ffe9", "4dffa6", "0f8a5a")
	local UNEQUIP_GRADIENT = gradientOf("ffd3e2", "ff4f87", "96103f")
	local SELL_GRADIENT = gradientFolder:WaitForChild("Sell").Color

	local spinningGradients = {}
	local flowingGradients = {}
	local scrollingGradients = {}

	local function setGradient(target, colors, rotation)
		local gradient = target:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
		gradient.Color = colors
		gradient.Rotation = rotation
		gradient.Parent = target

		return gradient
	end

	local function styleCard(card)
		local equipped = card:GetAttribute("Equipped")
		local colors = equipped and EQUIPPED_GRADIENT or RARITY_GRADIENTS[card:GetAttribute("Rarity")]
		local stroke = card:FindFirstChildOfClass("UIStroke")

		stroke.Color = Color3.new(1, 1, 1)
		local fill = card:FindFirstChildOfClass("UIGradient")

		if fill then
			fill:Destroy()
		end

		card.BackgroundTransparency = 1
		stroke.Thickness = math.max(stroke.Thickness, 3)

		local strokeGradient = setGradient(stroke, colors, 45)
		spinningGradients[strokeGradient] = true
	end

	local function refreshEquipButton()
		if not selectedCard then return end

		local equipped = selectedCard:GetAttribute("Equipped")
		local colors = equipped and UNEQUIP_GRADIENT or EQUIP_GRADIENT

		equipLabel.Text = equipped and "UNEQUIP" or "EQUIP"
		equipLabel.TextColor3 = Color3.new(1, 1, 1)
		flowingGradients[setGradient(equipLabel, colors, 90)] = true

		for _, piece in equipButton:GetChildren() do
			if piece:IsA("ImageLabel") then
				piece.ImageColor3 = Color3.new(1, 1, 1)
				setGradient(piece, colors, 90)
			end
		end
	end

	--// Stat Tiers \\--

	local STAT_KEYS = { "Damage", "SPA", "Range" }

	local function makeText(parent, position, size, text)
		local label = Instance.new("TextLabel")
		label.Position = position
		label.Size = size
		label.BackgroundTransparency = 1
		label.Text = text
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		label.ZIndex = parent.ZIndex + 1
		label.Parent = parent

		return label
	end

	local tierBadges = {}

	for index, statKey in STAT_KEYS do
		local badge = makeText(rightPanel, UDim2.fromScale((40 + (index - 1) * 114) / 350, 340 / 525), UDim2.fromScale(46 / 350, 40 / 525), "")
		badge.Name = statKey .. "Grade"

		local textOutline = Instance.new("UIStroke")
		textOutline.Thickness = 2
		textOutline.Parent = badge

		Instance.new("UIScale").Parent = badge

		tierBadges[statKey] = badge
	end

	local function refreshTiers(unit)
		for index, statKey in STAT_KEYS do
			local badge = tierBadges[statKey]
			local grade = unit.StatTiers[statKey]

			badge.Text = grade
			badge.TextColor3 = Color3.fromHex(StatTierColors[grade] or "FFFFFF")

			task.delay(index * 0.08, pop, badge)
		end
	end

	local traitIcon = rightPanel:WaitForChild("TraitIcon")

	local traitName = makeText(rightPanel, UDim2.fromScale(150 / 350, 113 / 525), UDim2.fromScale(110 / 350, 22 / 525), "")
	traitName.Name = "TraitName"
	traitName.TextXAlignment = Enum.TextXAlignment.Right

	local function refreshTrait(unit)
		traitName.Text = unit.Trait or ""
		TraitIcons.Update(traitIcon, unit.Trait, traitList)
		pop(traitIcon)
	end

	--// Card Effects \\--

	local function addShine(card)
		local shine = Instance.new("Frame")
		shine.Name = "Shine"
		shine.Size = UDim2.fromScale(1, 1)
		shine.BackgroundColor3 = Color3.new(1, 1, 1)
		shine.BorderSizePixel = 0
		shine.ZIndex = 6
		shine.Parent = card

		card:FindFirstChildOfClass("UICorner"):Clone().Parent = shine

		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 45
		gradient.Offset = Vector2.new(-1, -1)
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.38, 1),
			NumberSequenceKeypoint.new(0.5, 0.35),
			NumberSequenceKeypoint.new(0.62, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = shine

		card.MouseEnter:Connect(function()
			gradient.Offset = Vector2.new(-1, -1)
			tween(gradient, 0.6, { Offset = Vector2.new(1, 1) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		end)
	end

	local function addSellOverlay(card)
		local overlay = Instance.new("Frame")
		overlay.Name = "SellOverlay"
		overlay.Size = UDim2.fromScale(1, 1)
		overlay.BackgroundColor3 = Color3.fromHex("2a2a30")
		overlay.BackgroundTransparency = 0.12
		overlay.BorderSizePixel = 0
		overlay.ZIndex = 7
		overlay.Visible = false
		overlay.Parent = card

		card:FindFirstChildOfClass("UICorner"):Clone().Parent = overlay

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.new(1, 1, 1)
		stroke.Thickness = 4
		stroke.Parent = overlay

		spinningGradients[setGradient(stroke, SELL_GRADIENT, 45)] = true

		local icon = Instance.new("TextLabel")
		icon.Name = "Icon"
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.42)
		icon.Size = UDim2.fromScale(0.6, 0.43)
		icon.BackgroundColor3 = Color3.new(1, 1, 1)
		icon.Text = "$"
		icon.TextColor3 = Color3.new(1, 1, 1)
		icon.TextScaled = true
		icon.Font = Enum.Font.FredokaOne
		icon.ZIndex = 8
		icon.Parent = overlay

		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = icon

		local outline = Instance.new("UIStroke")
		outline.Thickness = 2
		outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		outline.Parent = icon

		setGradient(icon, SELL_GRADIENT, 90)

		local caption = Instance.new("TextLabel")
		caption.Name = "Caption"
		caption.AnchorPoint = Vector2.new(0.5, 0.5)
		caption.Position = UDim2.fromScale(0.5, 0.78)
		caption.Size = UDim2.fromScale(0.8, 0.14)
		caption.BackgroundTransparency = 1
		caption.Text = "SELL"
		caption.TextColor3 = Color3.new(1, 1, 1)
		caption.TextScaled = true
		caption.Font = Enum.Font.FredokaOne
		caption.ZIndex = 8
		caption.Parent = overlay

		Instance.new("UIScale").Parent = icon
	end

	RunService.Heartbeat:Connect(function(deltaTime)
		if not isOpen then return end

		for gradient in spinningGradients do
			gradient.Rotation = (gradient.Rotation + deltaTime * 90) % 360
		end

		local scroll = (os.clock() * 0.8) % 2.6 - 1.3

		for gradient in scrollingGradients do
			gradient.Offset = Vector2.new(scroll, 0)
		end

		for gradient in flowingGradients do
			gradient.Offset = Vector2.new(0, math.sin(os.clock() * 2) * 0.25)
		end
	end)

	--// Tongue \\--

	local tongueTemplate = assets:FindFirstChild("UnitTongue")
	local tongueJoints = setmetatable({}, { __mode = "k" })
	local tongueFrames = {}

	if tongueTemplate then
		for _, keyframe in tongueTemplate.Idle:GetKeyframes() do
			local poses = {}

			for _, pose in keyframe:GetDescendants() do
				if pose:IsA("Pose") and pose.Weight > 0 then
					poses[pose.Name] = pose.CFrame
				end
			end

			table.insert(tongueFrames, { time = keyframe.Time, poses = poses })
		end

		table.sort(tongueFrames, function(first, second)
			return first.time < second.time
		end)
	end

	local function addTongue(model)
		local head = model:FindFirstChild("Head")
		if not head or not tongueTemplate then return end

		local tongue = tongueTemplate.Tongue:Clone()

		for _, part in tongue:GetDescendants() do
			if part:IsA("BasePart") then
				part.CFrame = head.CFrame * part.CFrame
			end
		end

		tongue.Parent = model

		local headJoint = tongueTemplate.HeadJoint:Clone()
		headJoint.Name = "Base"
		headJoint.Part0 = head
		headJoint.Part1 = tongue.Base
		headJoint.Parent = head

		local joints = { headJoint }

		for _, joint in tongue:GetDescendants() do
			if joint:IsA("Motor6D") then
				table.insert(joints, joint)
			end
		end

		local rest = {}

		for _, joint in joints do
			table.insert(rest, { joint = joint, name = joint.Part1.Name, offset = joint.C0 })
		end

		tongueJoints[model] = rest
	end

	local function poseTongue(model)
		local rest = tongueJoints[model]
		if not rest or #tongueFrames < 2 then return end

		local now = os.clock() % tongueFrames[#tongueFrames].time
		local previous = tongueFrames[1]
		local following = tongueFrames[2]

		for index = 2, #tongueFrames do
			following = tongueFrames[index]

			if following.time >= now then break end

			previous = following
		end

		local span = following.time - previous.time
		local alpha = span > 0 and math.clamp((now - previous.time) / span, 0, 1) or 0

		for _, entry in rest do
			local from = previous.poses[entry.name] or CFrame.identity
			local to = following.poses[entry.name] or from

			if model:GetAttribute("AnimatesTongue") then
				entry.joint.C0 = entry.offset
			else
				entry.joint.C0 = entry.offset * from:Lerp(to, alpha)
			end
		end
	end

	--// Models \\--

	local IDLE_IDS = {
		72804141432840,
		96648182414786,
		112432537737335,
		90009322626124,
		92401664002676,
		90519168297065,
		78435312305133,
		88799584964960,
		136070048947677,
	}

	local TONGUE_IDLE_ID = 96648182414786

	local function playIdle(model, idleIndex)
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if not humanoid then return end

		local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = humanoid

		local assetId = IDLE_IDS[idleIndex or math.random(#IDLE_IDS)]

		local animation = Instance.new("Animation")
		animation.AnimationId = "rbxassetid://" .. assetId

		local track = animator:LoadAnimation(animation)
		track.Looped = true
		track:Play(0)

		model:SetAttribute("AnimatesTongue", assetId == TONGUE_IDLE_ID)
	end

	local function showModel(viewport, idleIndex)
		viewport:ClearAllChildren()

		local template = ModelUtil.Find()
		if not template then return end

		local model = template:Clone()
		model.Name = "Unit"

		for _, descendant in model:GetDescendants() do
			if descendant:IsA("LuaSourceContainer") then
				descendant:Destroy()
			elseif descendant:IsA("BasePart") then
				descendant.Anchored = descendant.Name == "HumanoidRootPart"
			end
		end

		local world = Instance.new("WorldModel")
		world.Parent = viewport
		model.Parent = world

		local pivot, size = model:GetBoundingBox()
		if IDLE_IDS[idleIndex] == TONGUE_IDLE_ID then
			addTongue(model)
		end

		playIdle(model, idleIndex)
		local distance = size.Y * 1.6

		local camera = Instance.new("Camera")
		camera.FieldOfView = 40
		local root = model:FindFirstChild("HumanoidRootPart")
		local focus = pivot.Position

		if root then
			focus = Vector3.new(root.Position.X, pivot.Position.Y, root.Position.Z)
		end

		camera.CFrame = CFrame.lookAt(focus + pivot.LookVector * distance, focus) * CFrame.new(-size.Y * 0.05, 0, 0)
		camera.Parent = viewport

		viewport.CurrentCamera = camera
	end

	--// Screen Fit \\--

	local DESIGN_SIZE = Vector2.new(1508, 841)
	local SCREEN_MARGIN = GuiService:IsTenFootInterface() and 0.9 or 1

	local function makeScreen(name, displayOrder)
		local screenGui = Instance.new("ScreenGui")
		screenGui.Name = name
		screenGui.ResetOnSpawn = frames.ResetOnSpawn
		screenGui.DisplayOrder = displayOrder
		screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

		return screenGui
	end

	local overlayGui = makeScreen("InventoryOverlay", frames.DisplayOrder - 1)
	overlayGui.IgnoreGuiInset = true
	overlayGui.ScreenInsets = Enum.ScreenInsets.None
	overlayGui.Parent = playerGui

	local safeGui = makeScreen("InventorySafeArea", frames.DisplayOrder + 1)
	safeGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	safeGui.Parent = playerGui

	local function makeProbe(parent)
		local probe = Instance.new("Frame")
		probe.Name = "ScreenProbe"
		probe.Size = UDim2.fromScale(1, 1)
		probe.BackgroundTransparency = 1
		probe.Parent = parent

		return probe
	end

	local screenProbe = makeProbe(overlayGui)
	local safeProbe = makeProbe(safeGui)

	local function getSafeCorner()
		return safeProbe.AbsolutePosition - screenProbe.AbsolutePosition
	end

	local function getFitScale()
		local safeSize = safeProbe.AbsoluteSize

		return math.min(safeSize.X / DESIGN_SIZE.X, safeSize.Y / DESIGN_SIZE.Y) * SCREEN_MARGIN
	end

	local function placeFrame()
		local center = getSafeCorner() + safeProbe.AbsoluteSize / 2
		local offset = center - (frames.AbsolutePosition - screenProbe.AbsolutePosition)
		local size = DESIGN_SIZE * getFitScale()

		main.AnchorPoint = Vector2.new(0.5, 0.5)
		main.Position = UDim2.fromOffset(offset.X, offset.Y)
		main.Size = UDim2.fromOffset(size.X, size.Y)
	end

	--// Unit Stage \\--

	local showStageUnit

	local stage = Instance.new("ViewportFrame")
	stage.Name = "UnitStage"
	stage.BackgroundTransparency = 1
	stage.ZIndex = 10
	stage.Parent = backdropGui

	preview.ImageTransparency = 1

	local shadow = Instance.new("ViewportFrame")
	shadow.Name = "UnitShadow"
	shadow.BackgroundTransparency = 1
	shadow.ImageColor3 = Color3.new(0, 0, 0)
	shadow.ImageTransparency = 0.5
	shadow.ZIndex = 9
	shadow.Parent = backdropGui

	RunService.RenderStepped:Connect(function()
		local screen = screenProbe.AbsoluteSize
		if not leftGui.Enabled or screen.X == 0 or screen.Y == 0 then return end

		placeFrame()

		local corner = preview.AbsolutePosition - screenProbe.AbsolutePosition

		backdropGui.CanvasSize = Vector2.new(DESIGN_SIZE.Y * screen.X / screen.Y, DESIGN_SIZE.Y)

		stage.Position = UDim2.fromScale(corner.X / screen.X, corner.Y / screen.Y)
		stage.Size = UDim2.fromScale(preview.AbsoluteSize.X / screen.X, preview.AbsoluteSize.Y / screen.Y)
		stage.Visible = preview.Visible

		shadow.Position = stage.Position + UDim2.fromScale(0.022, 0.012)
		shadow.Size = stage.Size
		shadow.Visible = preview.Visible
	end)

	RunService.RenderStepped:Connect(function()
		if not isOpen then return end

		for _, viewport in { stage, shadow } do
			local model = viewport:FindFirstChild("Unit", true)

			if model then
				poseTongue(model)
			end
		end
	end)

	--// Unit Rotation \\--

	local dragService = game:GetService("UserInputService")

	local DRAG_SPEED = 0.012

	local spinAngle = 0
	local activeDrag = nil
	local lastDragX = 0
	local baseFrames = {}

	local dragArea = Instance.new("TextButton")
	dragArea.Name = "DragArea"
	dragArea.Size = UDim2.fromScale(1, 1)
	dragArea.BackgroundTransparency = 1
	dragArea.Text = ""
	dragArea.Parent = preview

	local function turnModel(viewport)
		local model = viewport:FindFirstChild("Unit", true)
		if not model then return end

		local base = baseFrames[viewport]
		local center = CFrame.new(base.center)

		model:PivotTo(center * CFrame.Angles(0, spinAngle, 0) * center:Inverse() * base.pivot)
	end

	local STAGE_ASPECT = 650 / 750

	local function frameWholeBody(viewport, model)
		local root = model:FindFirstChild("HumanoidRootPart")
		if not root then return end

		local radius = 0
		local lowest = math.huge
		local highest = -math.huge

		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				local offset = part.Position - root.Position
				local reach = Vector2.new(offset.X, offset.Z).Magnitude + math.max(part.Size.X, part.Size.Z) / 2

				radius = math.max(radius, reach)
				lowest = math.min(lowest, part.Position.Y - part.Size.Y / 2)
				highest = math.max(highest, part.Position.Y + part.Size.Y / 2)
			end
		end

		local camera = viewport.CurrentCamera
		local halfView = math.tan(math.rad(camera.FieldOfView / 2))
		local halfHeight = (highest - lowest) / 2
		local distance = math.max(radius * 1.02 / (halfView * STAGE_ASPECT), halfHeight * 1.1 / halfView)
		local focus = Vector3.new(root.Position.X, (highest + lowest) / 2, root.Position.Z)

		camera.CFrame = CFrame.lookAt(focus + root.CFrame.LookVector * distance, focus)
	end

	function showStageUnit(idleIndex)
		spinAngle = 0

		for _, viewport in { stage, shadow } do
			showModel(viewport, idleIndex)

			local model = viewport:FindFirstChild("Unit", true)

			if model then
				frameWholeBody(viewport, model)

				baseFrames[viewport] = {
					pivot = model:GetPivot(),
					center = model:FindFirstChild("HumanoidRootPart") and model.HumanoidRootPart.Position or model:GetBoundingBox().Position,
				}
			end
		end
	end

	dragArea.InputBegan:Connect(function(input)
		local isPress = input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch

		if not isPress then return end

		activeDrag = input
		lastDragX = input.Position.X
	end)

	dragService.InputChanged:Connect(function(input)
		if not activeDrag then return end

		local isDrag = input == activeDrag or input.UserInputType == Enum.UserInputType.MouseMovement
		if not isDrag then return end

		spinAngle += (input.Position.X - lastDragX) * DRAG_SPEED
		lastDragX = input.Position.X

		turnModel(stage)
		turnModel(shadow)
	end)

	dragService.InputEnded:Connect(function(input)
		if not activeDrag then return end

		if input == activeDrag or input.UserInputType == Enum.UserInputType.MouseButton1 then
			activeDrag = nil
		end
	end)

	--// Selection \\--

	local function refreshSellButton()
		local count = 0

		for _ in markedCards do
			count += 1
		end

		if not sellMode then
			sellLabel.Text = "Sell"
		elseif selling then
			sellLabel.Text = "Selling..."
		elseif count == 0 then
			sellLabel.Text = "Cancel"
		elseif confirmingSale then
			sellLabel.Text = "Confirm " .. count .. "?"
		else
			sellLabel.Text = "Sell (" .. count .. ")"
		end
	end

	local function setMarked(card, marked)
		markedCards[card] = marked or nil
		confirmingSale = false
		card.SellOverlay.Visible = marked

		if marked then
			pop(card.SellOverlay.Icon)
		end

		refreshSellButton()
	end

	local function exitSellMode()
		sellMode = false

		for card in markedCards do
			setMarked(card, false)
		end

		refreshSellButton()
	end

	local function formatStat(value)
		return tostring(math.round(value * 100) / 100)
	end

	local function selectCard(card)
		local changed = card ~= selectedCard

		if changed and selectedCard then
			tween(selectedCard:FindFirstChildOfClass("UIStroke"), 0.15, { Thickness = 3 })
		end

		selectedCard = card
		rightPanel.Visible = card ~= nil
		preview.Visible = card ~= nil

		if not card then return end

		local unit = units[card:GetAttribute("UnitId")]
		local stats = unit.EffectiveStats or unit.Stats

		tween(card:FindFirstChildOfClass("UIStroke"), 0.15, { Thickness = 6 })

		unitTitle.Text = string.upper(unit.Name)
		refreshTiers(unit)
		refreshTrait(unit)
		scrollingGradients[setGradient(unitTitle, RARITY_GRADIENTS[unit.Rarity], 34)] = true

		rightPanel.DamageStat.TextLabel.Text = formatStat(stats.Damage)
		rightPanel.SpaStat.TextLabel.Text = formatStat(stats.SPA) .. "s"
		rightPanel.RangeStat.TextLabel.Text = formatStat(stats.Range)

		local experience = unit.XP or 0
		local required = unit.XPRequired or 100
		local expBar = rightPanel.ExpBar

		expBar.Lvl.Text = "Lv. " .. unit.Level
		expBar.Exp.Text = string.format("%d/%d XP", experience, required)
		expBar.CanvasGroup.Bar.Size = UDim2.fromScale(math.clamp(experience / required, 0, 1), 1)

		rightPanel.Tier.Text = unit.Rarity
		scrollingGradients[setGradient(rightPanel.Tier, RARITY_GRADIENTS[unit.Rarity], 34)] = true

		refreshEquipButton()

		if not changed then return end

		unitTitle.TextTransparency = 1
		tween(unitTitle, 0.3, { TextTransparency = 0 })

		showStageUnit(card:GetAttribute("Idle"))
		preview.Position = UDim2.fromScale(522 / 1508, 120 / 841)
		tween(preview, 0.35, { Position = UDim2.fromScale(522 / 1508, 90 / 841) }, Enum.EasingStyle.Back)
	end

	--// Search And Filter \\--

	local function refreshList()
		local query = string.lower(searchBox.Text)
		local filter = FILTERS[filterIndex]

		for _, card in cards do
			local unit = units[card:GetAttribute("UnitId")]
			local matchesSearch = string.find(string.lower(unit.Name), query, 1, true) ~= nil
			local matchesFilter = filter == "All" or unit.Rarity == filter

			card.Visible = matchesSearch and matchesFilter
		end
	end

	--// Storage \\--

	local storage = leftPanel:WaitForChild("Storage")

	local function refreshStorage()
		local used = #cards
		local left = math.max(capacity - used, 0)

		storage.Label.Text = "Storage " .. used .. " / " .. capacity .. "  (" .. left .. " left)"
		storage.Fill.Size = UDim2.fromScale(math.clamp(used / capacity, 0, 1), 1)
	end

	--// Open And Close \\--

	local DISTANCE = 10

	local openAmount = Instance.new("NumberValue")

	local panels = {
		{ part = leftPart, x = -468, y = -24, width = 490, height = 693, angle = 12, slide = -900, swing = 45 },
		{ part = rightPart, x = 572, y = 53, width = 315, height = 473, angle = -12, slide = 700, swing = -45 },
	}

	local slides = {
		{ object = preview, offset = UDim2.fromScale(0, 1) },
		{ object = closeImage, offset = UDim2.fromScale(0, -0.2) },
	}

	for _, slide in slides do
		slide.home = slide.object.Position
	end

	local decorations = {}

	for _, child in backdropGui:GetChildren() do
		if child:IsA("ImageLabel") then
			table.insert(decorations, { object = child, transparency = child.ImageTransparency })
		end
	end

	local function placePanels()
		local camera = workspace.CurrentCamera
		local screen = screenProbe.AbsoluteSize
		if not leftGui.Enabled or screen.X == 0 or screen.Y == 0 then return end

		local viewHeight = 2 * DISTANCE * math.tan(math.rad(camera.FieldOfView / 2))
		local viewWidth = viewHeight * screen.X / screen.Y
		local studsPerPixel = viewHeight / screen.Y
		local unit = getFitScale() * studsPerPixel
		local safeCenter = getSafeCorner() + safeProbe.AbsoluteSize / 2
		local shiftX = (safeCenter.X - screen.X / 2) * studsPerPixel
		local shiftY = (screen.Y / 2 - safeCenter.Y) * studsPerPixel
		local hidden = 1 - openAmount.Value

		for _, panel in panels do
			local offset = CFrame.new(shiftX + (panel.x + panel.slide * hidden) * unit, shiftY + (panel.y + math.sin(os.clock() * 1.4 + panel.x) * 4) * unit, -DISTANCE)
			local rotation = CFrame.Angles(0, math.rad(panel.angle + panel.swing * hidden), 0)

			panel.part.Size = Vector3.new(panel.width * unit, panel.height * unit, 0.05)
			panel.part.CFrame = camera.CFrame * offset * rotation
		end

		backdropPart.Size = Vector3.new(viewWidth * 2, viewHeight * 2, 0.05)
		backdropPart.CFrame = camera.CFrame * CFrame.new(0, 0, -DISTANCE * 2)
	end

	RunService:UnbindFromRenderStep("InventoryPanels")
	RunService:BindToRenderStep("InventoryPanels", Enum.RenderPriority.Camera.Value + 1, placePanels)

	--// Bands And Ribbons \\--

	local bandAmount = Instance.new("NumberValue")

	local bands = {}

	for _, decoration in decorations do
		if decoration.object.Name == "BackGround" then
			local direction = #bands == 0 and -1 or 1

			table.insert(bands, { object = decoration.object, home = decoration.object.Position, direction = direction })
		end
	end

	local RIBBON_WIDTH = 1100
	local WORD_WIDTH = 220
	local WORD_COUNT = 6

	local ribbons = {}

	local function addRibbon(corner, inward, rise, angle, speed, fill, textColor, order)
		local ribbon = Instance.new("Frame")
		ribbon.Name = "Ribbon"
		ribbon.AnchorPoint = Vector2.new(0.5, 0.5)
		ribbon.Size = UDim2.fromOffset(RIBBON_WIDTH, 38)
		ribbon.Rotation = angle
		ribbon.BackgroundColor3 = Color3.fromHex(fill)
		ribbon.BorderSizePixel = 0
		ribbon.ZIndex = order
		ribbon.Parent = overlayGui

		local edge = Instance.new("UIStroke")
		edge.Color = Color3.fromHex(textColor)
		edge.Thickness = 2
		edge.Parent = ribbon

		local scale = Instance.new("UIScale")
		scale.Parent = ribbon

		local words = {}

		for index = 1, WORD_COUNT do
			local word = Instance.new("TextLabel")
			word.Size = UDim2.fromOffset(WORD_WIDTH, 38)
			word.BackgroundTransparency = 1
			word.Text = "INVENTORY  ★"
			word.TextColor3 = Color3.fromHex(textColor)
			word.TextSize = 24
			word.Font = Enum.Font.GothamBlack
			word.ZIndex = order
			word.Parent = ribbon

			words[index] = word
		end

		table.insert(ribbons, {
			frame = ribbon,
			scale = scale,
			words = words,
			corner = corner,
			inward = inward,
			rise = rise,
			speed = speed,
		})
	end

	addRibbon(0, 80, 66, -40, 60, "ff4f87", "ffffff", 15)
	addRibbon(0, 95, 58, -13, -45, "151a30", "ff9fcb", 16)
	addRibbon(1, 80, 66, -40, -60, "ff4f87", "ffffff", 15)
	addRibbon(1, 95, 58, -13, 45, "151a30", "ff9fcb", 16)

	RunService.RenderStepped:Connect(function()
		local amount = bandAmount.Value
		local screenScale = getFitScale()

		for _, band in bands do
			band.object.Position = band.home + UDim2.fromScale(band.direction * (1 - amount), 0)
		end

		for _, ribbon in ribbons do
			local side = ribbon.corner == 0 and 1 or -1
			local away = (1 - amount) * 500
			local x = side * (ribbon.inward - away) * screenScale
			local y = (away - ribbon.rise) * screenScale

			if ribbon.corner == 0 then
				ribbon.frame.Position = UDim2.new(0, x, 0, -y)
			else
				ribbon.frame.Position = UDim2.new(1, x, 1, y)
			end
			ribbon.frame.Visible = amount > 0.01
			ribbon.scale.Scale = screenScale

			local travel = os.clock() * ribbon.speed

			for index, word in ribbon.words do
				local offset = (index * WORD_WIDTH + travel) % (WORD_COUNT * WORD_WIDTH)

				word.Position = UDim2.fromOffset(offset - WORD_WIDTH, 0)
			end
		end
	end)

	local HIDDEN_WHILE_OPEN = { "Buttons", "PlayerList" }
	local towers = frames:WaitForChild("Towers")
	local hiddenScreens = {}

	local function hideOtherScreens()
		towers.Visible = false

		for _, name in HIDDEN_WHILE_OPEN do
			local screenGui = playerGui:FindFirstChild(name)

			if screenGui and screenGui.Enabled then
				screenGui.Enabled = false
				table.insert(hiddenScreens, screenGui)
			end
		end
	end

	local function restoreScreens()
		towers.Visible = true

		for _, screenGui in hiddenScreens do
			screenGui.Enabled = true
		end

		table.clear(hiddenScreens)
	end

	local function popCards()
		local order = 0

		for _, card in cards do
			if card.Visible then
				local scale = card:FindFirstChildOfClass("UIScale")
				scale.Scale = 0
				order += 1

				task.delay(math.min(order, 20) * 0.04, function()
					tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
				end)
			end
		end
	end

	local function setPanelsEnabled(enabled)
		leftGui.Enabled = enabled
		rightGui.Enabled = enabled
		backdropGui.Enabled = enabled
	end

	local function setOpen(shouldOpen)
		if isOpen == shouldOpen then return end

		isOpen = shouldOpen
		transitionId += 1

		local currentId = transitionId
		local duration = shouldOpen and 0.45 or 0.3
		local style = shouldOpen and Enum.EasingStyle.Back or Enum.EasingStyle.Quad
		local direction = shouldOpen and Enum.EasingDirection.Out or Enum.EasingDirection.In

		if shouldOpen then
			placeFrame()
			setPanelsEnabled(true)
			hideOtherScreens()
			popCards()
		else
			exitSellMode()
			restoreScreens()
		end

		playSound(shouldOpen and "Open" or "Close")

		tween(openAmount, duration, { Value = shouldOpen and 1 or 0 }, style, direction)
		tween(bandAmount, shouldOpen and 0.7 or 0.3, { Value = shouldOpen and 1 or 0 }, Enum.EasingStyle.Quint, direction)

		for _, slide in slides do
			local away = slide.home + slide.offset

			if shouldOpen then
				slide.object.Position = away
			end

			tween(slide.object, duration, { Position = shouldOpen and slide.home or away }, style, direction)
		end

		tween(backdrop, duration, { BackgroundTransparency = shouldOpen and 0 or 1 })

		for _, decoration in decorations do
			tween(decoration.object, duration, { ImageTransparency = shouldOpen and decoration.transparency or 1 })
		end

		if shouldOpen then return end

		task.delay(duration, function()
			if currentId ~= transitionId then return end

			setPanelsEnabled(false)
		end)
	end

	--// Hover Card \\--

	local HOVER_WIDTH = 372
	local HOVER_HEIGHT = 136

	local hoverFrame = Instance.new("Frame")
	hoverFrame.Name = "HoverCard"
	hoverFrame.Size = UDim2.fromOffset(HOVER_WIDTH, HOVER_HEIGHT)
	hoverFrame.BackgroundTransparency = 1
	hoverFrame.BorderSizePixel = 0
	hoverFrame.ZIndex = 20
	hoverFrame.Visible = false
	hoverFrame.Parent = safeGui

	local function round(target, radius)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = target
	end

	local function border(target, hex, thickness)
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromHex(hex)
		stroke.Thickness = thickness
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = target
	end

	local function hoverText(parent, x, y, width, height, text)
		local label = makeText(parent, UDim2.fromOffset(x, y), UDim2.fromOffset(width, height), text)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Font = Enum.Font.GothamBlack

		local outline = Instance.new("UIStroke")
		outline.Thickness = 1.5
		outline.Parent = label

		return label
	end

	round(hoverFrame, 8)
	border(hoverFrame, "000000", 3)

	local hoverScale = Instance.new("UIScale")
	hoverScale.Parent = hoverFrame

	local hoverName = hoverText(hoverFrame, 14, 8, 250, 28, "")
	local hoverRarity = hoverText(hoverFrame, 14, 37, 250, 22, "")

	local hoverBackground = Instance.new("ImageLabel")
	hoverBackground.Size = UDim2.fromScale(1, 1)
	hoverBackground.BackgroundTransparency = 1
	hoverBackground.Image = "rbxassetid://137525794528318"
	hoverBackground.ZIndex = 20
	hoverBackground.Parent = hoverFrame

	round(hoverBackground, 8)

	local hoverValues = {}

	for index, statName in { "DamageStat", "SpaStat", "RangeStat" } do
		local box = rightPanel:WaitForChild(statName):Clone()
		box.AnchorPoint = Vector2.zero
		box.Position = UDim2.fromOffset(18 + (index - 1) * 114, 80)
		box.Size = UDim2.fromOffset(106, 38)
		box.ZIndex = 23
		box.Parent = hoverFrame

		for _, piece in box:GetDescendants() do
			if piece:IsA("GuiObject") then
				piece.ZIndex += 23
			end
		end

		hoverValues[index] = box.TextLabel
	end

	local hoveredCard = nil
	local hoverFactor = 1

	local function hideHover()
		hoveredCard = nil
		hoverFrame.Visible = false
	end

	local function showHover(card)
		if UserInputService:GetLastInputType() == Enum.UserInputType.Touch then return end

		hoveredCard = card
		hoverFactor = math.clamp(safeProbe.AbsoluteSize.Y / DESIGN_SIZE.Y, 0.7, 2)

		local unit = units[card:GetAttribute("UnitId")]
		local stats = unit.EffectiveStats or unit.Stats

		hoverName.Text = unit.Name
		hoverRarity.Text = unit.Rarity .. " Unit"
		hoverRarity.TextColor3 = Color3.new(1, 1, 1)
		scrollingGradients[setGradient(hoverRarity, RARITY_GRADIENTS[unit.Rarity], 34)] = true

		hoverValues[1].Text = formatStat(stats.Damage)
		hoverValues[2].Text = formatStat(stats.SPA) .. "s"
		hoverValues[3].Text = formatStat(stats.Range)

		hoverFrame.Visible = true
		hoverScale.Scale = 0.8 * hoverFactor
		tween(hoverScale, 0.22, { Scale = hoverFactor }, Enum.EasingStyle.Back)
	end

	RunService.RenderStepped:Connect(function()
		if not hoveredCard then return end

		if not isOpen or not hoveredCard.Parent or not hoveredCard.Visible then
			hideHover()
			return
		end

		local mouse = UserInputService:GetMouseLocation() - getSafeCorner()
		local screen = safeProbe.AbsoluteSize
		local width = HOVER_WIDTH * hoverFactor
		local height = HOVER_HEIGHT * hoverFactor
		local x = mouse.X + 24

		if x + width > screen.X then
			x = mouse.X - width - 24
		end

		local y = math.clamp(mouse.Y - height / 2, 8, math.max(8, screen.Y - height - 8))

		hoverFrame.Position = UDim2.fromOffset(x, y)
	end)

	--// Cards \\--

	local templateCard = nil

	for _, child in unitList:GetChildren() do
		if child:IsA("TextButton") then
			templateCard = templateCard or child:Clone()
			child:Destroy()
		end
	end

	assert(templateCard, "InventoryLeft UnitList needs one card to copy")

	local function createCard(unit, idleIndex)
		local card = templateCard:Clone()
		card.Name = unit.Name
		card:SetAttribute("UnitId", unit.Id)
		card:SetAttribute("Idle", idleIndex)
		card.Parent = unitList

		animateButton(card, card, 1.05)
		addShine(card)
		addSellOverlay(card)
		Instance.new("UIScale").Parent = card.Equipped

		for _, textName in { "Rarity", "UnitName" } do
			card[textName].TextColor3 = Color3.new(1, 1, 1)

			local outline = Instance.new("UIStroke")
			outline.Thickness = 1.5
			outline.Parent = card[textName]
		end

		showModel(card.Model, idleIndex)

		card.Activated:Connect(function()
			if not sellMode then
				selectCard(card)
				callbacks.Select(card:GetAttribute("UnitId"))
			elseif not selling and not card:GetAttribute("Equipped") then
				setMarked(card, not markedCards[card])
			end

			pop(card)
		end)

		card.MouseEnter:Connect(function()
			showHover(card)
		end)

		card.MouseLeave:Connect(function()
			if hoveredCard == card then
				hideHover()
			end
		end)

		return card
	end

	local function removeCard(card)
		if card == selectedCard then
			selectedCard = nil
		end

		markedCards[card] = nil

		for _, descendant in card:GetDescendants() do
			spinningGradients[descendant] = nil
			scrollingGradients[descendant] = nil
			flowingGradients[descendant] = nil
		end

		card:Destroy()
	end

	function view.Render(data, preferredId)
		units = {}
		capacity = data.Capacity or 100

		for _, unit in data.Inventory do
			units[unit.Id] = unit
		end

		for id, card in cardsById do
			if not units[id] then
				cardsById[id] = nil
				removeCard(card)
			end
		end

		table.clear(cards)

		local tongueIdle = table.find(IDLE_IDS, TONGUE_IDLE_ID)

		for index, unit in data.Inventory do
			local card = cardsById[unit.Id] or createCard(unit, index == 1 and tongueIdle or math.random(#IDLE_IDS))
			local equipped = table.find(data.Equipped, unit.Id) ~= nil

			cardsById[unit.Id] = card
			cards[index] = card

			card.LayoutOrder = index
			card:SetAttribute("Rarity", unit.Rarity)
			card:SetAttribute("Equipped", equipped)
			card.Rarity.Text = unit.Rarity
			card.UnitName.Text = unit.Name
			card.Equipped.Visible = equipped
			styleCard(card)
		end

		refreshList()
		refreshStorage()
		refreshSellButton()
		selectCard(cardsById[preferredId] or selectedCard or cards[1])
	end

	--// Events \\--

	for _, name in { "SearchBar", "Filter", "Sell" } do
		local button = topButtons[name]
		animateButton(button, button, 1.06)
	end

	animateButton(equipButton, equipButton, 1.06, true)
	animateButton(closeImage, closeImage, 1.15, true)

	local closeShadow = closeImage:FindFirstChildOfClass("UIShadow")

	if closeShadow then
		closeImage.MouseEnter:Connect(function()
			closeShadow.Enabled = true
		end)

		closeImage.MouseLeave:Connect(function()
			closeShadow.Enabled = false
		end)
	end

	equipButton.Activated:Connect(function()
		local card = selectedCard
		if not card then return end

		local wasEquipped = card:GetAttribute("Equipped")
		if not callbacks.Equip(card:GetAttribute("UnitId")) then return end

		playSound(wasEquipped and "Unequip" or "Equip")
		pop(card.Equipped)
		pop(equipButton)
		pop(card)
	end)

	searchBox:GetPropertyChangedSignal("Text"):Connect(refreshList)

	topButtons.SearchBar.Activated:Connect(function()
		searchBox:CaptureFocus()
	end)

	topButtons.Filter.Activated:Connect(function()
		filterIndex = filterIndex % #FILTERS + 1
		filterLabel.Text = filterIndex == 1 and "Filter" or FILTERS[filterIndex]
		refreshList()
		popCards()
	end)

	topButtons.Sell.Activated:Connect(function()
		if selling then return end

		if not sellMode then
			sellMode = true
			refreshSellButton()
			return
		end

		if not next(markedCards) then
			exitSellMode()
			return
		end

		if not confirmingSale then
			confirmingSale = true
			refreshSellButton()
			return
		end

		local ids = {}

		for card in markedCards do
			table.insert(ids, card:GetAttribute("UnitId"))
		end

		selling = true
		refreshSellButton()

		local sold, response = callbacks.Sell(ids)
		selling = false

		if not sold then
			confirmingSale = false
			refreshSellButton()
			return
		end

		playSound("Sell")
		exitSellMode()
		sellLabel.Text = "Sold +" .. tostring(response.Refund or 0) .. " Gems"
		task.delay(2, refreshSellButton)
	end)

	--// Setup \\--

	setPanelsEnabled(false)
	backdrop.BackgroundTransparency = 1

	for _, decoration in decorations do
		decoration.object.ImageTransparency = 1
	end

	rightPanel.Visible = false
	preview.Visible = false

	main:GetPropertyChangedSignal("Visible"):Connect(function()
		setOpen(main.Visible)
	end)

	setOpen(main.Visible)

	frames.Destroying:Once(function()
		RunService:UnbindFromRenderStep("InventoryPanels")
		restoreScreens()
	end)

	return view
end

return UnitsView
