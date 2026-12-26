--// Setup \\--

local Controller = {}
local rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Omega" }

local function text(object, value)
	if object and (object:IsA("TextLabel") or object:IsA("TextButton")) then
		object.Text = value
	end
end

local function connect(object, callback)
	if object:IsA("GuiButton") then
		object.Activated:Connect(callback)
	elseif object:IsA("GuiObject") then
		object.Active = true
		object.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				callback()
			end
		end)
	end
end

function Controller.new(frames, request)
	local summon = frames:FindFirstChild("Summon")
	local pityLabel = summon and summon:FindFirstChild("LobbyPityProgress")
	if not (pityLabel and pityLabel:IsA("TextLabel")) then
		pityLabel = nil
		warn("Pity UI missing; rerun the Studio installer in Edit mode")
	end

	local settings = frames:FindFirstChild("Settings")
	local body = settings and settings:FindFirstChild("Body")
	local scroll = body and body:FindFirstChild("SettingsScroll")
	local rows, current, saving = {}, {}, false
	if not (scroll and scroll:IsA("ScrollingFrame")) then
		warn("Auto-sell UI: Settings.Body.SettingsScroll missing")
	else
		for _, rarity in ipairs(rarities) do
			local row = scroll:FindFirstChild("AutoSell_" .. rarity)
			local toggle = row and row:FindFirstChild("AutoSellToggle")
			if toggle and toggle:IsA("GuiObject") then
				rows[rarity] = toggle
				connect(toggle, function()
					if saving then
						return
					end
					saving = true
					local ok, response = request(
						"SetAutoSell",
						{ Rarity = rarity, Enabled = not (current[rarity] == true) }
					)
					saving = false
					if not ok then
						local label = toggle:FindFirstChild("TextLabel")
						local message = response and response.Error or "Failed"
						text(label, message)
						task.delay(2, function()
							if label and label.Parent and label.Text == message then
								text(label, current[rarity] and "On" or "Off")
							end
						end)
					end
				end)
			else
				warn("Auto-sell row missing for " .. rarity .. "; rerun installer")
			end
		end

		local layout = scroll:FindFirstChildOfClass("UIListLayout")
		if layout then
			local function resize()
				local padding = scroll:FindFirstChildOfClass("UIPadding")
				local height = layout.AbsoluteContentSize.Y
				if padding then
					height += padding.PaddingTop.Offset + padding.PaddingBottom.Offset + (padding.PaddingTop.Scale + padding.PaddingBottom.Scale) * scroll.AbsoluteWindowSize.Y
				end

				scroll.CanvasSize = UDim2.new(
					scroll.CanvasSize.X.Scale,
					scroll.CanvasSize.X.Offset,
					0,
					math.ceil(height)
				)
			end

			scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
			layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resize)
			scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(resize)
			task.defer(resize)
		end
	end

	local controller = {}

	function controller.Update(data)
		current = data.AutoSell or {}
		for rarity, toggle in pairs(rows) do
			local enabled = current[rarity] == true
			toggle:SetAttribute("On", enabled)
			text(toggle:FindFirstChild("TextLabel"), enabled and "On" or "Off")
		end

		if pityLabel then
			local pity, limits = data.Pity, data.PityLimits
			if pity and limits then
				pityLabel.Text = string.format(
					"Legendary+: %d/%d\nMythic+: %d/%d\nOmega: %d/%d",
					pity.Legendary or 0,
					limits.Legendary,
					pity.Mythic or 0,
					limits.Mythic,
					pity.Omega or 0,
					limits.Omega
				)
			else
				pityLabel.Text = "Pity unavailable"
			end
		end
	end

	return controller
end

return Controller
