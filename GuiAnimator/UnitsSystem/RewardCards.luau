--// Functions \\--

local RewardCards = {}

function RewardCards.new(template, list)
	local cards = {}

	local function create(index)
		local card = assert(template:Clone(), "Cannot clone the received reward template")
		table.insert(cards, card)
		for _, descendant in ipairs(card:GetDescendants()) do
			if descendant:IsA("BaseScript") or descendant:IsA("ModuleScript") then
				descendant:Destroy()
			end
		end
		card.Name = "ReceivedRewardCard" .. index
		card:SetAttribute("LobbyPreparedUI", nil)
		card:SetAttribute("LobbyGeneratedReward", true)
		card.Visible = false
		card.Parent = list
		return card
	end

	local function clear()
		for _, card in ipairs(cards) do
			card:Destroy()
		end
		table.clear(cards)
	end

	return { Create = create, Clear = clear }
end

return RewardCards
