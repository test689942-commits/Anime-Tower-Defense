--// Functions \\--

local UnitIndicators = {}

function UnitIndicators.EquippedSlot(unitId, equippedUnits)
	if not unitId then
		return nil
	end

	return table.find(equippedUnits or {}, unitId)
end

function UnitIndicators.UpdateBadge(card, unit, equippedUnits)
	local authored = card:FindFirstChild("Equipped")
	local badge = authored or card:FindFirstChild("LobbyEquippedBadge")
	if not badge or not badge:IsA("TextLabel") then
		return
	end

	local slot = unit and UnitIndicators.EquippedSlot(unit.Id, equippedUnits)
	badge.Visible = slot ~= nil
	if not authored then
		badge.Text = ""
	end
end

function UnitIndicators.InfoText(unit, equippedUnits)
	local slot = UnitIndicators.EquippedSlot(unit.Id, equippedUnits)
	local equipment = slot and ("Slot " .. slot) or "Not equipped"
	return "Trait: " .. (unit.Trait or "None") .. "  |  " .. equipment
end

function UnitIndicators.SelectionText(unit, equippedUnits, index, total)
	local slot = UnitIndicators.EquippedSlot(unit.Id, equippedUnits)
	local equipment = slot and ("Equipped: Slot " .. slot) or "Not equipped"
	return string.format(
		"%s · Lv. %d · %s  (%d/%d)",
		unit.Name,
		unit.Level,
		equipment,
		index,
		total
	)
end

return UnitIndicators
