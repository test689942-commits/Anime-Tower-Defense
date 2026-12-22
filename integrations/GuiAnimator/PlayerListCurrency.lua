--// Services \\--

local Players = game:GetService("Players")

--// Functions \\--

local PlayerListCurrency = {}
local started = false
local attached = setmetatable({}, { __mode = "k" })
local columns = {
	People = { 0, 0.48 },
	Level = { 0.48, 0.18 },
	Playtime = { 0.66, 0.34 },
}

local function place(object, column)
	local span = columns[column]
	object.AnchorPoint = Vector2.new(0, object.AnchorPoint.Y)
	object.Position = UDim2.new(span[1], 0, object.Position.Y.Scale, object.Position.Y.Offset)
	object.Size = UDim2.new(span[2], 0, object.Size.Y.Scale, object.Size.Y.Offset)
end

local function hideCurrency(parent)
	for _, item in ipairs(parent:GetDescendants()) do
		if
			item:IsA("GuiObject")
			and (
				item.Name == "LobbyGems"
				or item.Name == "LobbyCoins"
				or item.Name == "Gems"
				or item.Name == "Coins"
				or item.Name == "GemsLabel"
				or item.Name == "CoinsLabel"
			)
		then
			item.Visible = false
		end
	end
end

function PlayerListCurrency.Start()
	if started then
		return
	end
	started = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("PlayerList")
	local main = gui:WaitForChild("TopRightContainer"):WaitForChild("MainPanel")
	local scroll = main:WaitForChild("PlayerListScroll")
	local header = main:WaitForChild("HeaderCanvas"):WaitForChild("HeaderBar")
	for _, name in ipairs({ "GemsHeader", "CoinsHeader" }) do
		local label = header:FindFirstChild(name)
		if label and label:IsA("GuiObject") then
			label.Visible = false
		end
	end
	for _, entry in ipairs({
		{ "PeopleHeader", "People" },
		{ "LevelHeader", "Level" },
		{ "PlaytimeHeader", "Playtime" },
	}) do
		local label = header:FindFirstChild(entry[1])
		if label and label:IsA("GuiObject") then
			place(label, entry[2])
		end
	end

	local function attach(row)
		if not row:IsA("Frame") or not string.match(row.Name, "^Row_%d+$") or attached[row] then
			return
		end
		local canvas = row:WaitForChild("RowCanvas", 10)
		local button = canvas and canvas:WaitForChild("RowButton", 10)
		local content = button and button:WaitForChild("Content", 10)
		if not content or not row.Parent then
			return
		end
		attached[row] = true
		for _, entry in ipairs({
			{ "NameSection", "People" },
			{ "LevelLabel", "Level" },
			{ "PlaytimeGroup", "Playtime" },
		}) do
			local item = content:FindFirstChild(entry[1])
			if item and item:IsA("GuiObject") then
				place(item, entry[2])
			end
		end
		hideCurrency(content)
		content.DescendantAdded:Connect(function()
			hideCurrency(content)
		end)
	end

	scroll.ChildAdded:Connect(function(row)
		task.spawn(attach, row)
	end)
	for _, row in ipairs(scroll:GetChildren()) do
		task.spawn(attach, row)
	end
end

return PlayerListCurrency
