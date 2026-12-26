--// Setup \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ModelUtil = {}

local function child(parent, names)
	for _, candidate in ipairs(parent:GetChildren()) do
		for _, name in ipairs(names) do
			if string.lower(candidate.Name) == name then
				return candidate
			end
		end
	end
end

function ModelUtil.Find()
	local asset = child(ReplicatedStorage, { "asset", "assets" })
	local folder = asset and child(asset, { "model", "models" })
	local model = folder and child(folder, { "temp unit", "tempunit" })
	if model and model:IsA("Model") then
		return model
	end

	return nil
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
