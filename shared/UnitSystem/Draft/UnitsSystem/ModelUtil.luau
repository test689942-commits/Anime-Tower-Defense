--// Setup \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ModelUtil = {}

local catalog = require(ReplicatedStorage:WaitForChild("UnitSystem"):WaitForChild("UnitCatalog"))

function ModelUtil.Find(unitId)
	local definition = catalog.Get(unitId)
	local asset = ReplicatedStorage:FindFirstChild("Asset")
	local folder = asset and asset:FindFirstChild("Model")
	local model = definition and folder and folder:FindFirstChild(definition.LobbyModelName)
	return model and model:IsA("Model") and model or nil
end

function ModelUtil.Clean(model)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BaseScript") or descendant:IsA("ModuleScript") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end
end

return ModelUtil
