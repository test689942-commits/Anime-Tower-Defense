--// Functions \\--

local TraitIcons = {}
local imageProperties = { "Image", "ImageRectOffset", "ImageRectSize", "ImageColor3" }
local originalEnabledAttribute = "LobbyTraitGradientOriginalEnabled"

function TraitIcons.ApplyGradient(destination, source, active)
	if not destination then
		return
	end

	local gradient = destination:FindFirstChild("TraitIconGradient")
	if not gradient or not gradient:IsA("UIGradient") then
		warn("Missing prepared TraitIconGradient on " .. destination:GetFullName())
		return
	end

	for _, child in ipairs(destination:GetChildren()) do
		if child:IsA("UIGradient") and child ~= gradient then
			local original = child:GetAttribute(originalEnabledAttribute)
			if active then
				if original == nil then
					child:SetAttribute(originalEnabledAttribute, child.Enabled)
				end
				child.Enabled = false
			elseif original ~= nil then
				child.Enabled = original
				child:SetAttribute(originalEnabledAttribute, nil)
			end
		end
	end

	if active and source and source:IsA("UIGradient") and source.Enabled then
		gradient.Color = source.Color
		gradient.Transparency = source.Transparency
		gradient.Offset = source.Offset
		gradient.Rotation = source.Rotation
		gradient.Enabled = true
	else
		gradient.Enabled = false
	end
end

function TraitIcons.Update(destination, traitName, traitList)
	if not destination or not (destination:IsA("ImageLabel") or destination:IsA("ImageButton")) then
		return
	end

	local entry = traitName and traitList and traitList:FindFirstChild(traitName)
	local source = entry and entry:FindFirstChild("TraitIcon")
	local valid = source and (source:IsA("ImageLabel") or source:IsA("ImageButton"))
	destination.Visible = valid ~= nil and valid ~= false
	TraitIcons.ApplyGradient(
		destination,
		valid and source:FindFirstChildOfClass("UIGradient"),
		valid
	)
	if not valid then
		destination.Image = ""
		return
	end

	for _, property in ipairs(imageProperties) do
		destination[property] = source[property]
	end
end

return TraitIcons
