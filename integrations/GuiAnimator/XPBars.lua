--// Setup \\--

local Players = game:GetService("Players")
local XPBars = {}

local function number(value)
	local digits, suffix = value:match("^%s*([%d,%.]+)%s*([kKmMbB]?)%s*$")
	if not digits then
		return nil
	end

	local parsed = tonumber((digits:gsub(",", "")))
	if not parsed then
		return nil
	end

	local multiplier = ({ k = 1000, m = 1000000, b = 1000000000 })[suffix:lower()] or 1
	return parsed * multiplier
end

function XPBars.Fraction(text)
	text = text:gsub("<[^>]->", "")
	local current, maximum =
		text:match("([%d][%d,%.]*%s*[kKmMbB]?)%s*/%s*([%d][%d,%.]*%s*[kKmMbB]?)")
	current, maximum = current and number(current), maximum and number(maximum)
	if not current or not maximum or maximum <= 0 then
		return 0
	end

	return math.clamp(current / maximum, 0, 1)
end

function XPBars.Bind(label, fill)
	if
		not label
		or not (label:IsA("TextLabel") or label:IsA("TextButton"))
		or not fill
		or not fill:IsA("GuiObject")
	then
		warn("XP bar is missing its existing label or fill")
		return
	end

	local size, position, anchor = fill.Size, fill.Position, fill.AnchorPoint
	fill.AnchorPoint = Vector2.new(0, anchor.Y)
	fill.Position = UDim2.new(
		position.X.Scale - anchor.X * size.X.Scale,
		position.X.Offset - anchor.X * size.X.Offset,
		position.Y.Scale,
		position.Y.Offset
	)

	local function update()
		local height = fill.Size.Y
		fill.Size = UDim2.new(XPBars.Fraction(label.Text), 0, height.Scale, height.Offset)
	end

	label:GetPropertyChangedSignal("Text"):Connect(update)
	update()
end

function XPBars.Start(frames)
	task.spawn(function()
		local units = frames:WaitForChild("Units", 15)
		local info = units and units:WaitForChild("Info", 15)
		local exp = info and info:WaitForChild("ExpBar", 15)
		local group = exp and exp:WaitForChild("CanvasGroup", 15)
		XPBars.Bind(exp and exp:FindFirstChild("Exp"), group and group:FindFirstChild("Bar"))
	end)
	task.spawn(function()
		local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
		local hud = gui:WaitForChild("Hud", 15)
		local towers = hud and hud:WaitForChild("Towers", 15)
		local level = towers and towers:WaitForChild("Level", 15)
		local label = level and level:FindFirstChild("LevelXP")
		XPBars.Bind(label, level and level:FindFirstChild("XP"))
		local player = Players.LocalPlayer
		local function updatePlayerXP()
			local playerLevel = player:GetAttribute("LobbyPlayerLevel")
			local xp = player:GetAttribute("LobbyPlayerXP")
			local required = player:GetAttribute("LobbyPlayerXPRequired")
			if
				label
				and type(playerLevel) == "number"
				and type(xp) == "number"
				and type(required) == "number"
			then
				label.Text = string.format("Level %d (%d/%d)", playerLevel, xp, required)
			end
		end
		for _, attribute in ipairs({ "LobbyPlayerLevel", "LobbyPlayerXP", "LobbyPlayerXPRequired" }) do
			player:GetAttributeChangedSignal(attribute):Connect(updatePlayerXP)
		end
		updatePlayerXP()
	end)
end

return XPBars
