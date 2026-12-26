--// Functions \\--

local InventoryCards = {}

function InventoryCards.new(template, scroll, bindCard)
	local cards = {}

	local function createCard(unit, index)
		local card = template:Clone()
		if not card then
			warn("Cannot clone the inventory Unit template")
			return
		end

		for _, descendant in ipairs(card:GetDescendants()) do
			if descendant:IsA("BaseScript") or descendant:IsA("ModuleScript") then
				descendant:Destroy()
			end
		end
		card.Name = "InventoryUnit" .. index
		card:SetAttribute("LobbyPreparedUI", nil)
		card:SetAttribute("LobbyGeneratedUnit", true)
		card:SetAttribute("LobbyUnitSlot", index)
		card:SetAttribute("UnitInstanceId", unit.Id)
		card.LayoutOrder = index
		card.Visible = false
		bindCard(card)
		card.Parent = scroll
		return card
	end

	return {
		Sync = function(inventory)
			local owned = {}
			for _, unit in ipairs(inventory) do
				owned[unit.Id] = true
			end
			for id, card in pairs(cards) do
				if not owned[id] then
					cards[id] = nil
					card:Destroy()
				end
			end

			for index, unit in ipairs(inventory) do
				local card = cards[unit.Id]
				if not card then
					card = createCard(unit, index)
					cards[unit.Id] = card
				end
				if card then
					card.Name = "InventoryUnit" .. index
					card.LayoutOrder = index
					card:SetAttribute("LobbyUnitSlot", index)
				end
			end
			return cards
		end,
	}
end

return InventoryCards
