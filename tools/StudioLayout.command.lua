--// Correct Range VFX Diameter Installer \\--

local RunService = game:GetService("RunService")
assert(not RunService:IsRunning(), "Stop Play before updating the range VFX.")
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
local module = one(coordinator, "RangeVisuals", "ModuleScript")
local before = [==[	end
	circle.Size = NumberSequence.new(range / 2 + 1)
	outline.Size = NumberSequence.new(range / 2 + 0.2)
	circle.Enabled = true
	outline.Enabled = true
	return true
end]==]
local after = [==[	end
	local diameter = range * 2
	circle.Size = NumberSequence.new(diameter)
	outline.Size = NumberSequence.new(diameter)
	circle.Enabled = true
	outline.Enabled = true
	return true
end]==]
local source = module.Source
local oldPosition = string.find(source, before, 1, true)
local newPosition = string.find(source, after, 1, true)
assert(not (oldPosition and newPosition), "Conflicting RangeVisuals source; no changes made.")
if newPosition then
	assert(not string.find(source, after, newPosition + 1, true), "Ambiguous RangeVisuals source; no changes made.")
else
	assert(oldPosition and not string.find(source, before, oldPosition + 1, true), "Unexpected RangeVisuals source; install the previous authored-range update first; no changes made.")
	source = string.sub(source, 1, oldPosition - 1) .. after .. string.sub(source, oldPosition + #before)
end

--// Apply \\--

module.Source = source
print("Range VFX now uses the combat range diameter.")
