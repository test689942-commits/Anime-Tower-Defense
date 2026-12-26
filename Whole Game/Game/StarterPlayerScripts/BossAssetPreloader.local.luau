--// Services \\--

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

--// Variables \\--

local preloadBossAssets = ReplicatedStorage:WaitForChild("PreloadBossAssets")

--// Events \\--

preloadBossAssets.OnClientEvent:Connect(function(assetIds)
	if typeof(assetIds) == "table" and #assetIds > 0 then
		ContentProvider:PreloadAsync(assetIds)
	end
end)
