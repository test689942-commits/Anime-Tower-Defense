--// Setup \\--

local RarityStyles = require(script.Parent:WaitForChild("RarityStyles"))
local BannerPresenter = {}

local function labelText(label, value)
	if label and (label:IsA("TextLabel") or label:IsA("TextButton")) then
		label.Text = value
	end
end

function BannerPresenter.new(summon, preview)
	local container = summon:FindFirstChild("Units_Text") or summon:FindFirstChild("unit_text")
	if not container then
		warn("Summon featured unit text container not found")
	end

	local current
	local previewed = setmetatable({}, { __mode = "k" })
	local presenter = {}

	function presenter.SetBanner(banner)
		current = banner
		local oddsLabel = summon:FindFirstChild("LobbySummonOdds")
		if oddsLabel and banner and type(banner.Odds) == "table" then
			local entries = {}
			for _, entry in ipairs(banner.Odds) do
				if type(entry.Rarity) == "string" and type(entry.Chance) == "number" then
					table.insert(entries, string.format("%s %g%%", entry.Rarity, entry.Chance))
				end
			end

			local lines = { "Base odds (before pity):" }
			for index = 1, #entries, 2 do
				table.insert(
					lines,
					entries[index]
						.. (entries[index + 1] and ("  •  " .. entries[index + 1]) or "")
				)
			end

			labelText(oddsLabel, table.concat(lines, "\n"))
		end

		if not container or not banner or not banner.Featured then
			return
		end

		for index = 1, 3 do
			local entry = container:FindFirstChild(tostring(index))
			local unit = banner.Featured[index]
			if unit and unit.Available == false then
				unit = nil
			end
			local units = summon:FindFirstChild("Units")
			local canvas = units and units:FindFirstChild("CanvasGroup")
			local slot = canvas and canvas:FindFirstChild(tostring(index))
			local glow = canvas and canvas:FindFirstChild(tostring(index) .. "_Glow")
			if entry and entry:IsA("GuiObject") then
				entry.Visible = unit ~= nil
			end
			if slot and slot:IsA("GuiObject") then
				slot.Visible = unit ~= nil
			end
			if glow and glow:IsA("GuiObject") then
				glow.Visible = unit ~= nil
			end
			if entry and unit then
				labelText(entry:FindFirstChild("UnitName"), unit.Name)
				local rarityLabel = entry:FindFirstChild("UnitRarity")
				labelText(rarityLabel, unit.Rarity)
				RarityStyles.Apply(rarityLabel, unit.Rarity, "Stroke")
				RarityStyles.Apply(glow, unit.Rarity, "Glow")

				local viewport = slot
					and (
						slot:IsA("ViewportFrame") and slot
						or slot:FindFirstChildWhichIsA("ViewportFrame", true)
					)
				if viewport and preview and previewed[viewport] ~= unit.UnitId then
					if preview(viewport, unit) then
						previewed[viewport] = unit.UnitId
					end
				end
			end
		end
	end

	function presenter.Tick()
		if not current or type(current.RefreshAt) ~= "number" then
			return true
		end

		local remaining = math.max(0, math.ceil(current.RefreshAt - workspace:GetServerTimeNow()))
		local minutes = math.floor(remaining / 60)
		local seconds = remaining % 60
		labelText(
			summon:FindFirstChild("BannerReset"),
			string.format("Refresh in %02d:%02d", minutes, seconds)
		)
		return remaining == 0
	end

	return presenter
end

return BannerPresenter
