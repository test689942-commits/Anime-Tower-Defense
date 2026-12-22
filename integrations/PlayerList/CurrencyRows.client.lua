--// Setup \\--

local attached = setmetatable({}, { __mode = "k" })
local Players = game:GetService("Players")
local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("PlayerList")
local main = gui:WaitForChild("TopRightContainer"):WaitForChild("MainPanel")
local scroll = main:WaitForChild("PlayerListScroll")
local header = main:WaitForChild("HeaderCanvas"):WaitForChild("HeaderBar")

local columns = {
	People = { 0.00, 0.32 },
	Level = { 0.32, 0.13 },
	Gems = { 0.45, 0.16 },
	Coins = { 0.61, 0.16 },
	Playtime = { 0.77, 0.23 },
}

local function place(object, column)
	local span = columns[column]
	object.AnchorPoint = Vector2.new(0, object.AnchorPoint.Y)
	object.Position = UDim2.new(span[1], 0, object.Position.Y.Scale, object.Position.Y.Offset)
	object.Size = UDim2.new(span[2], 0, object.Size.Y.Scale, object.Size.Y.Offset)
end

local peopleHeader = header:WaitForChild("PeopleHeader")
local levelHeader = header:WaitForChild("LevelHeader")
local playtimeHeader = header:WaitForChild("PlaytimeHeader")
place(peopleHeader, "People")
place(levelHeader, "Level")
place(playtimeHeader, "Playtime")
for _, name in ipairs({ "Gems", "Coins" }) do
	local label = header:FindFirstChild(name .. "Header")
	if not label then
		label = levelHeader:Clone()
		label.Name = name .. "Header"
		label.Parent = header
	end

	if label:IsA("TextLabel") then
		label.Text = name
		label.TextScaled = true
		label.Visible = true
		place(label, name)
	end
end

local function attach(row)
	if not row:IsA("Frame") then
		return
	end

	local userId = tonumber(string.match(row.Name, "^Row_(%d+)$") or "")
	if not userId then
		return
	end

	local player = Players:GetPlayerByUserId(userId)
	if not player or attached[row] then
		return
	end
	attached[row] = true
	local content = row:WaitForChild("RowCanvas"):WaitForChild("RowButton"):WaitForChild("Content")
	local nameSection = content:WaitForChild("NameSection")
	local levelLabel = content:WaitForChild("LevelLabel")
	local playtime = content:WaitForChild("PlaytimeGroup")
	place(nameSection, "People")
	place(levelLabel, "Level")
	place(playtime, "Playtime")
	local labels = {}
	for _, name in ipairs({ "Gems", "Coins" }) do
		local label
		local candidates = {}
		for _, item in ipairs(content:GetDescendants()) do
			if
				(item:IsA("TextLabel") or item:IsA("TextButton"))
				and (
					item.Name == "Lobby" .. name
					or item.Name == name
					or item.Name == name .. "Label"
				)
			then
				table.insert(candidates, item)
				if not label or (label.Parent ~= content and item.Parent == content) then
					label = item
				end
			end
		end

		if not label then
			label = levelLabel:Clone()
			label.Name = "Lobby" .. name
			label.Text = "—"
			label.TextXAlignment = Enum.TextXAlignment.Center
			label.Parent = content
		end

		for _, item in ipairs(candidates) do
			if item ~= label and item.Name == "Lobby" .. name then
				item.Visible = false
			end
		end

		label.Visible = true
		if label.Parent == content then
			place(label, name)
		end
		labels[name] = label
	end

	local connections, statConnections = {}, {}

	local function disconnect(list)
		for _, connection in ipairs(list) do
			connection:Disconnect()
		end

		table.clear(list)
	end

	local function update()
		local stats = player:FindFirstChild("leaderstats")
		for name, label in pairs(labels) do
			local value = stats and stats:FindFirstChild(name)
			label.Text = (value and (value:IsA("IntValue") or value:IsA("NumberValue")))
					and tostring(value.Value)
				or "—"
		end
	end

	local function watchStats()
		disconnect(statConnections)
		local stats = player:FindFirstChild("leaderstats")
		if stats then
			table.insert(statConnections, stats.ChildAdded:Connect(watchStats))
			table.insert(statConnections, stats.ChildRemoved:Connect(watchStats))
			for _, name in ipairs({ "Gems", "Coins" }) do
				local value = stats:FindFirstChild(name)
				if value and (value:IsA("IntValue") or value:IsA("NumberValue")) then
					table.insert(statConnections, value.Changed:Connect(update))
				end
			end
		end

		update()
	end

	table.insert(
		connections,
		player.ChildAdded:Connect(function(child)
			if child.Name == "leaderstats" then
				watchStats()
			end
		end)
	)
	table.insert(
		connections,
		player.ChildRemoved:Connect(function(child)
			if child.Name == "leaderstats" then
				watchStats()
			end
		end)
	)
	table.insert(
		connections,
		row.Destroying:Connect(function()
			disconnect(connections)
			disconnect(statConnections)
		end)
	)
	watchStats()
end

scroll.ChildAdded:Connect(function(row)
	task.spawn(attach, row)
end)
for _, row in ipairs(scroll:GetChildren()) do
	task.spawn(attach, row)
end
