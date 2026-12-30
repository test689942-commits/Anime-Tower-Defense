--// Hotbar Gradient Rotation Installer \\--

local RunService = game:GetService("RunService")
assert(not RunService:IsRunning(), "Stop Play before updating hotbar rotation.")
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
local frames = one(StarterGui, "Frames", "ScreenGui")
local coordinator = one(frames, "GameUnitCoordinator", "LocalScript")
local edits = {
	{ before = [==[	outline.Enabled = model ~= nil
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
]==], after = [==[	outline.Enabled = model ~= nil
end

RunService.RenderStepped:Connect(function(dt)
	animateRarity(dt)
	updateOutline()
	indicators.SetSelected(selection.Get())
	if not preview or not selected then
		local model = selection.Get()
]==] },
	{ before = [==[			warn("Missing hotbar rarity gradient: " .. tostring(rarity))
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
]==], after = [==[			warn("Missing hotbar rarity gradient: " .. tostring(rarity))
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
]==] },
	{ before = [==[		label.Text = value
	end
end

local rarityGradients = setmetatable({}, { __mode = "k" })
local missingRarities = {}

local function applyRarity(target, rarity)
	local folder = assets:FindFirstChild("UIGradient")
]==], after = [==[		label.Text = value
	end
end

local rarityGradients = {}
local missingRarities = {}

local function applyRarity(target, rarity)
	local folder = assets:FindFirstChild("UIGradient")
]==] },
}
local source = coordinator.Source
for _, edit in ipairs(edits) do
	local original = string.find(source, edit.before, 1, true)
	local applied = string.find(source, edit.after, 1, true)
	assert(not (original and applied), "Conflicting GameUnitCoordinator source; no changes made.")
	if applied then
		assert(not string.find(source, edit.after, applied + 1, true), "Ambiguous GameUnitCoordinator source; no changes made.")
	else
		assert(original and not string.find(source, edit.before, original + 1, true), "Unexpected GameUnitCoordinator source; no changes made.")
		source = string.sub(source, 1, original - 1) .. edit.after .. string.sub(source, original + #edit.before)
	end
end

--// Apply \\--

coordinator.Source = source
print("Hotbar gradient rotation updated.")
