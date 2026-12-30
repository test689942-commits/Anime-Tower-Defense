--// Hotbar Rarity and Authored Range Installer \\--

local RunService = game:GetService("RunService")
assert(not RunService:IsRunning(), "Stop Play before installing hotbar and range updates.")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

--// Validation \\--

local function one(parent, name, class)
	local found
	for _, child in ipairs(parent:GetChildren()) do
		if child.Name == name then
			assert(not found, "Duplicate " .. parent:GetFullName() .. "." .. name .. "; no changes made.")
			found = child
		end
	end
	assert(found and found:IsA(class), "Missing or unexpected " .. parent:GetFullName() .. "." .. name .. "; no changes made.")
	return found
end
local assets = one(ReplicatedStorage, "Assets", "Folder")
local gradientFolder = one(assets, "UIGradient", "Folder")
for _, rarity in ipairs({ "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Omega" }) do
	one(gradientFolder, rarity, "UIGradient")
end
local vfx = one(assets, "VFX", "Folder")
local aoe = one(vfx, "AoeAssets", "Folder")
local range = one(aoe, "Range", "BasePart")
assert(range.Archivable, "Range VFX is not Archivable; no changes made.")
for _, name in ipairs({ "Range", "Max Range" }) do
	local attachment = one(range, name, "Attachment")
	one(attachment, "Circle", "ParticleEmitter")
	one(attachment, "Thin Dotted Outline", "ParticleEmitter")
end
local frames = one(StarterGui, "Frames", "ScreenGui")
local towers = one(frames, "Towers", "GuiObject")
local main = one(towers, "Main", "GuiObject")
for index = 1, 6 do
	local slot = one(main, "Loadout" .. index, "GuiObject")
	local unit = one(slot, "Unit", "GuiObject")
	local stroke = one(unit, "UIStroke", "UIStroke")
	local glow = one(unit, "Glow", "GuiObject")
	assert(stroke:FindFirstChildOfClass("UIGradient") and glow:FindFirstChildOfClass("UIGradient"),
		"Missing prepared hotbar stroke or glow gradient in " .. slot:GetFullName() .. "; no changes made.")
end
local coordinator = one(frames, "GameUnitCoordinator", "LocalScript")
local scripts = {
	coordinator = coordinator,
	range = one(coordinator, "RangeVisuals", "ModuleScript"),
}

--// Source Patches \\--

local edits = {
	{ target = "coordinator", before = [==[			return
		end
		ranges.Hide()
		if selection.Show(model) then
			ranges.Show(model:GetAttribute("Range"))
		else
			selection.Hide()
		end
		return
]==], after = [==[			return
		end
		ranges.Hide()
		if selection.Show(model) then
			ranges.Show(model:GetAttribute("Range"), model:GetAttribute("MaxRange"))
		else
			selection.Hide()
		end
		return
]==] },
	{ target = "coordinator", before = [==[	outline.Enabled = model ~= nil
end

RunService.RenderStepped:Connect(function(dt)
	updateOutline()
	indicators.SetSelected(selection.Get())
	if not preview or not selected then
		local model = selection.Get()
]==], after = [==[	outline.Enabled = model ~= nil
end

RunService.RenderStepped:Connect(function(dt)
	for gradient in pairs(rarityGradients) do
		if gradient.Parent and gradient.Enabled then
			gradient.Rotation = (gradient.Rotation + 35 * math.min(dt, 0.1)) % 360
		end
	end
	updateOutline()
	indicators.SetSelected(selection.Get())
	if not preview or not selected then
		local model = selection.Get()
]==] },
	{ target = "coordinator", before = [==[	baseRotation = clone:GetPivot().Rotation
	preview = clone
	selected = index
	if unit.Stats then
		ranges.Show(unit.Stats.Range)
	end
	setStatus("Selected")
	warn("Placement: Sukuna selected. Move over the Baseplate and click to place.")
	clone.Parent = Workspace.CurrentCamera
]==], after = [==[	baseRotation = clone:GetPivot().Rotation
	preview = clone
	selected = index
	if unit.Stats then
		ranges.Show(unit.Stats.Range, unit.MaxRange)
	end
	setStatus("Selected")
	warn("Placement: Sukuna selected. Move over the Baseplate and click to place.")
	clone.Parent = Workspace.CurrentCamera
]==] },
	{ target = "coordinator", before = [==[			if traitIcon and traitIcon:IsA("GuiObject") then
				traitIcon.Visible = false
			end
			if unit then
				text(card, "Name", unit.Name)
				text(card, "Lvl", "Lv. " .. unit.Level)
				previewInViewport(card:FindFirstChild("ViewportFrame"), unit)
			end
]==], after = [==[			if traitIcon and traitIcon:IsA("GuiObject") then
				traitIcon.Visible = false
			end
			if unit then
				applyRarity(card:FindFirstChildOfClass("UIStroke"), unit.Rarity)
				applyRarity(card:FindFirstChild("Glow"), unit.Rarity)
				text(card, "Name", unit.Name)
				text(card, "Lvl", "Lv. " .. unit.Level)
				previewInViewport(card:FindFirstChild("ViewportFrame"), unit)
			end
]==] },
	{ target = "coordinator", before = [==[		label.Text = value
	end
end

local function renderHotbar()
	for index = 1, 6 do
		local slot = main:FindFirstChild("Loadout" .. index)
		local card = slot and slot:FindFirstChild("Unit")
]==], after = [==[		label.Text = value
	end
end

local rarityGradients = setmetatable({}, { __mode = "k" })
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
	gradient.Name = rarity
	gradient.Color = source.Color
	gradient.Transparency = source.Transparency
	gradient.Offset = source.Offset
	gradient.Rotation = source.Rotation
	gradient.Enabled = true
	rarityGradients[gradient] = true
	if target:IsA("UIStroke") then
		target.Color = Color3.new(1, 1, 1)
	elseif target:IsA("ImageLabel") or target:IsA("ImageButton") then
		target.ImageColor3 = Color3.new(1, 1, 1)
	end
end

local function renderHotbar()
	for index = 1, 6 do
		local slot = main:FindFirstChild("Loadout" .. index)
		local card = slot and slot:FindFirstChild("Unit")
]==] },
	{ target = "coordinator", before = [==[local MIN_HINT_SCALE = 0.55
local MAX_HINT_SCALE = 1.4
local ranges = RangeVisuals.new()
local selection = UnitSelection.new(player, playerGui:WaitForChild("UnitPanelGui"):WaitForChild("Panel"), function(model)
	ranges.Show(model:GetAttribute("Range"))
end)
local outline = assert(outlineTemplate:Clone(), "VFX.Highlight must be Archivable")
assert(outline:IsA("Highlight"), "VFX.Highlight must be a Highlight instance")
outline.Enabled = false
]==], after = [==[local MIN_HINT_SCALE = 0.55
local MAX_HINT_SCALE = 1.4
local ranges = RangeVisuals.new()
local selection = UnitSelection.new(player, playerGui:WaitForChild("UnitPanelGui"):WaitForChild("Panel"), function(model)
	ranges.Show(model:GetAttribute("Range"), model:GetAttribute("MaxRange"))
end)
local outline = assert(outlineTemplate:Clone(), "VFX.Highlight must be Archivable")
assert(outline:IsA("Highlight"), "VFX.Highlight must be a Highlight instance")
outline.Enabled = false
]==] },
	{ target = "range", before = [==[		if typeof(position) ~= "Vector3" or not Workspace.CurrentCamera then
			visual.Parent = nil
			return
		end
		visual.CFrame = CFrame.new(position + Vector3.yAxis * 0.05) * CFrame.Angles(0, 0, math.pi / 2)
		if visual.Parent ~= Workspace.CurrentCamera then
			visual.Parent = Workspace.CurrentCamera
		end
		if growing and not growthStarted then
			growthStarted = true
			growing:Play()
		end
	end

	return controller
]==], after = [==[		if typeof(position) ~= "Vector3" or not Workspace.CurrentCamera then
			visual.Parent = nil
			return
		end
		visual.CFrame = CFrame.new(position + Vector3.yAxis * 0.05)
		if visual.Parent ~= Workspace.CurrentCamera then
			visual.Parent = Workspace.CurrentCamera
		end
	end

	return controller
]==] },
	{ target = "range", before = [==[--// Services \\--

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local RangeVisuals = {}

--// Range Cylinder \\--

local ANIMATION_TIME = 0.25
local MIN_SIZE = 0.01

function RangeVisuals.new()
	local visual
	local growing
	local growthStarted = false
	local controller = {}

	function controller.Hide()
		if not visual then
			return
		end
		local closing = visual
		visual = nil
		if growing then
			growing:Cancel()
			growing = nil
		end
		if not closing.Parent then
			closing:Destroy()
			return
		end
		local tween = TweenService:Create(closing, TweenInfo.new(ANIMATION_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = Vector3.new(0.08, MIN_SIZE, MIN_SIZE),
		})
		tween.Completed:Connect(function()
			closing:Destroy()
		end)
		tween:Play()
	end

	function controller.Show(current)
		controller.Hide()
		if type(current) ~= "number" or current <= 0 then
			return
		end
		local part = Instance.new("Part")
		part.Name = "TemporaryRange"
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(0.08, MIN_SIZE, MIN_SIZE)
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromRGB(210, 225, 255)
		part.Transparency = 0.85
		visual = part
		growthStarted = false
		growing = TweenService:Create(part, TweenInfo.new(ANIMATION_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.08, current * 2, current * 2),
		})
	end

	function controller.Update(position)
		if not visual then
]==], after = [==[--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RangeVisuals = {}

--// Range Effect \\--

local function setSize(attachment, range)
	local circle = attachment:FindFirstChild("Circle")
	local outline = attachment:FindFirstChild("Thin Dotted Outline")
	if not circle or not circle:IsA("ParticleEmitter") or not outline or not outline:IsA("ParticleEmitter") then
		warn("Range VFX is missing its circle or outline emitter")
		return false
	end
	circle.Size = NumberSequence.new(range / 2 + 1)
	outline.Size = NumberSequence.new(range / 2 + 0.2)
	circle.Enabled = true
	outline.Enabled = true
	return true
end

function RangeVisuals.new()
	local assets = ReplicatedStorage:WaitForChild("Assets")
	local template = assets:WaitForChild("VFX"):WaitForChild("AoeAssets"):WaitForChild("Range")
	local visual
	local controller = {}

	function controller.Hide()
		if visual then
			visual:Destroy()
			visual = nil
		end
	end

	function controller.Show(current, maximum)
		controller.Hide()
		if type(current) ~= "number" or current ~= current or current <= 0 then
			return
		end
		local part = template:Clone()
		if not part or not part:IsA("BasePart") then
			if part then part:Destroy() end
			warn("Range VFX must be an archivable BasePart")
			return
		end
		local currentAttachment = part:FindFirstChild("Range")
		local maxAttachment = part:FindFirstChild("Max Range")
		if not currentAttachment or not currentAttachment:IsA("Attachment")
			or not maxAttachment or not maxAttachment:IsA("Attachment")
		then
			part:Destroy()
			warn("Range VFX is missing its Range or Max Range attachment")
			return
		end
		local maxRange = type(maximum) == "number" and maximum == maximum and maximum > 0 and maximum or current
		if not setSize(currentAttachment, current) or not setSize(maxAttachment, maxRange) then
			part:Destroy()
			return
		end
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		visual = part
	end

	function controller.Update(position)
		if not visual then
]==] },
}
local changes = {}
for _, edit in ipairs(edits) do
	local object = scripts[edit.target]
	local source = changes[object] or object.Source
	local applied = string.find(source, edit.after, 1, true)
	local original = string.find(source, edit.before, 1, true)
	assert(not (applied and original), "Conflicting " .. edit.target .. " source; no changes made.")
	if applied then
		assert(not string.find(source, edit.after, applied + 1, true), "Ambiguous " .. edit.target .. " source; no changes made.")
	else
		assert(original and not string.find(source, edit.before, original + 1, true), "Unexpected " .. edit.target .. " source; no changes made.")
		source = string.sub(source, 1, original - 1) .. edit.after .. string.sub(source, original + #edit.before)
	end
	changes[object] = source
end

--// Apply \\--

for object, source in pairs(changes) do
	object.Source = source
end
print("Hotbar rarity and authored range effect installed.")
