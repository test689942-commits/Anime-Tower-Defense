--// Lower Air Enemies Installer \\--

local RunService = game:GetService("RunService")
assert(not RunService:IsRunning(), "Stop Play before installing the lower air height.")
local ServerScriptService = game:GetService("ServerScriptService")

--// Validate \\--

local spawner
for _, child in ipairs(ServerScriptService:GetChildren()) do
	if child.Name == "EnemySpawner" then
		assert(not spawner, "Duplicate ServerScriptService.EnemySpawner; no changes made.")
		spawner = child
	end
end
assert(spawner and spawner:IsA("Script"), "Missing or unexpected ServerScriptService.EnemySpawner; no changes made.")
local original = "local AIR_HEIGHT = 4\n"
local updated = "local AIR_HEIGHT = 2\n"
local source = spawner.Source
local oldPosition = string.find(source, original, 1, true)
local newPosition = string.find(source, updated, 1, true)
assert(not (oldPosition and newPosition), "Conflicting air-height settings; no changes made.")
if newPosition then
	assert(not string.find(source, updated, newPosition + 1, true), "Ambiguous air-height setting; no changes made.")
else
	assert(oldPosition and not string.find(source, original, oldPosition + 1, true), "Unexpected air-height setting; no changes made.")
	source = string.sub(source, 1, oldPosition - 1) .. updated .. string.sub(source, oldPosition + #original)
end

--// Apply \\--

spawner.Source = source
print("Air enemies lowered from 4 to 2 extra studs.")
