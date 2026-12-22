--// Setup \\--

local RunService = game:GetService("RunService")
local RarityMotion = {}

local function visible(label)
	local object = label
	while object do
		if object:IsA("GuiObject") and not object.Visible then
			return false
		end

		if object:IsA("LayerCollector") then
			return object.Enabled
		end
		object = object.Parent
	end

	return false
end

function RarityMotion.Start(frames)
	local entries = {}

	local function bind(label, phase)
		if label and label:IsA("TextLabel") then
			table.insert(entries, { Label = label, Phase = phase, Gradient = nil, Base = nil })
		end
	end

	local summon = frames:FindFirstChild("Summon")
	local groups = summon
		and (summon:FindFirstChild("Units_Text") or summon:FindFirstChild("unit_text"))
	if groups then
		for index = 1, 3 do
			local slot = groups:FindFirstChild(tostring(index))
			bind(slot and slot:FindFirstChild("UnitRarity"), index * 0.65)
		end
	else
		warn("RarityMotion: Summon rarity labels not found")
	end

	local units = frames:FindFirstChild("Units")
	local info = units and units:FindFirstChild("Info")
	bind(info and info:FindFirstChild("Tier"), 0)
	local connection = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for _, entry in ipairs(entries) do
			if entry.Label.Parent and visible(entry.Label) then
				local gradient = entry.Label:FindFirstChildOfClass("UIGradient")
				if gradient then
					if entry.Gradient ~= gradient then
						entry.Gradient = gradient
						entry.Base = gradient.Offset
					end

					local base = gradient:GetAttribute("RarityBaseOffset") or entry.Base
					local wave = math.sin(now * 1.6 + entry.Phase) * 0.35
					gradient.Offset = Vector2.new(math.clamp(base.X + wave, -1, 1), base.Y)
				end
			end
		end
	end)
	frames.Destroying:Once(function()
		connection:Disconnect()
	end)
end

return RarityMotion
