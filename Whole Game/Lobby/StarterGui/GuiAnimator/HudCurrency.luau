--// Services \\--

local Players = game:GetService("Players")

--// Functions \\--

local HudCurrency = {}
local started = false

local function formatAmount(value)
	if type(value) ~= "number" then
		return "—"
	end
	local digits = tostring(math.floor(value + 0.5))
	local formatted = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

function HudCurrency.Start()
	if started then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui")
	local screen = gui:WaitForChild("Frames", 15)
	local towers = screen and screen:WaitForChild("Towers", 15)
	local currency = towers and towers:FindFirstChild("Currency")
	if not currency then
		warn("Missing Frames.Towers.Currency")
		return
	end

	local labels = {}
	for _, name in ipairs({ "Gems", "Gold", "Traits" }) do
		local item = currency:FindFirstChild(name)
		local label = item and item:FindFirstChild("Text")
		if not label or not (label:IsA("TextLabel") or label:IsA("TextButton")) then
			warn("Missing Frames.Towers.Currency." .. name .. ".Text")
			return
		end
		labels[name] = label
	end

	local statConnections = {}
	local function disconnectStats()
		for _, connection in ipairs(statConnections) do
			connection:Disconnect()
		end
		table.clear(statConnections)
	end

	local function updateTraits()
		labels.Traits.Text = formatAmount(player:GetAttribute("LobbyTraitTokens"))
	end

	local function updateBalances()
		local stats = player:FindFirstChild("leaderstats")
		for _, entry in ipairs({ { "Gems", "Gems" }, { "Gold", "Coins" } }) do
			local value = stats and stats:FindFirstChild(entry[2])
			local amount = value
				and (value:IsA("IntValue") or value:IsA("NumberValue"))
				and value.Value
			labels[entry[1]].Text = formatAmount(amount)
		end
	end

	local function watchStats()
		disconnectStats()
		local stats = player:FindFirstChild("leaderstats")
		if stats then
			table.insert(statConnections, stats.ChildAdded:Connect(watchStats))
			table.insert(statConnections, stats.ChildRemoved:Connect(watchStats))
			for _, name in ipairs({ "Gems", "Coins" }) do
				local value = stats:FindFirstChild(name)
				if value and (value:IsA("IntValue") or value:IsA("NumberValue")) then
					table.insert(statConnections, value.Changed:Connect(updateBalances))
				end
			end
		end
		updateBalances()
	end

	player.ChildAdded:Connect(function(child)
		if child.Name == "leaderstats" then
			watchStats()
		end
	end)
	player.ChildRemoved:Connect(function(child)
		if child.Name == "leaderstats" then
			watchStats()
		end
	end)
	player:GetAttributeChangedSignal("LobbyTraitTokens"):Connect(updateTraits)
	watchStats()
	updateTraits()
end

return HudCurrency
