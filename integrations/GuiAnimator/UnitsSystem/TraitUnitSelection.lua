--// Functions \\--

local TraitUnitSelection = {}

function TraitUnitSelection.new(navigation, onSelect)
	local active = false

	return {
		Open = function()
			active = true
			navigation.Show("Units")
		end,
		Cancel = function()
			active = false
		end,
		Choose = function(unitId)
			if not active then
				return false
			end

			active = false
			onSelect(unitId)
			navigation.Show("Traits")
			return true
		end,
	}
end

return TraitUnitSelection
