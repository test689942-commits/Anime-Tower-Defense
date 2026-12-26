--// Setup \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RarityStyles = {}

function RarityStyles.Apply(target, rarity, category)
	if not target or type(rarity) ~= "string" then
		return
	end

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("UIGradient")
	local source = folder and folder:FindFirstChild(rarity)
	if not source or not source:IsA("UIGradient") then
		warn("Missing rarity gradient " .. rarity .. " in ReplicatedStorage.Assets.UIGradient")
		return
	end

	local gradient
	for _, child in ipairs(target:GetChildren()) do
		if
			child:IsA("UIGradient")
			and child.Name ~= "SellSelectionGradient"
			and child.Name ~= "Sell"
		then
			gradient = child
			break
		end
	end

	if not gradient then
		warn("Missing prepared rarity gradient on " .. target:GetFullName() .. "; rerun installer")
		return
	end

	for _, child in ipairs(target:GetChildren()) do
		if child:IsA("UIGradient") and child ~= gradient then
			child.Enabled = false
		end
	end

	local previousRarity = gradient:GetAttribute("LobbyRarityName")
	gradient.Name = rarity
	gradient:SetAttribute("LobbyRarityName", rarity)
	gradient:SetAttribute("LobbyRarityGradient", true)
	gradient.Color = source.Color
	gradient.Transparency = source.Transparency
	gradient.Offset = source.Offset
	gradient:SetAttribute("RarityBaseOffset", source.Offset)
	if previousRarity ~= rarity then
		gradient.Rotation = source.Rotation
	end
	gradient.Enabled = true
	if target:IsA("TextLabel") or target:IsA("TextButton") then
		target.TextColor3 = Color3.new(1, 1, 1)
	end
end

return RarityStyles
