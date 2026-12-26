--// Setup \\--

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Notifications = require(script.Parent:WaitForChild("Notifications"))
local CurrencyGradients = require(script.Parent:WaitForChild("CurrencyGradients"))
local RewardFeed = require(script.Parent:WaitForChild("RewardFeed"))
local CodesController = {}

local function imageFor(playerGui, name)
	local screen = playerGui:FindFirstChild("Frames")
	local towers = screen and screen:FindFirstChild("Towers")
	local currency = towers and towers:FindFirstChild("Currency")
	local entry = currency and currency:FindFirstChild(name)
	if entry and (entry:IsA("ImageLabel") or entry:IsA("ImageButton")) and entry.Image ~= "" then
		return entry.Image
	end
	if entry then
		for _, child in ipairs(entry:GetDescendants()) do
			if (child:IsA("ImageLabel") or child:IsA("ImageButton")) and child.Image ~= "" then
				return child.Image
			end
		end
	end
	return ""
end

local function showRewards(playerGui, rewards, template)
	local gui = playerGui:FindFirstChild("Rewards")
	local popup = gui and gui:FindFirstChild("Reward-Mini Pop UP")

	if not gui or not gui:IsA("ScreenGui") or not popup or not popup:IsA("GuiObject") then
		Notifications.Show("Your code was redeemed. Rewards were added to your balance.")
		warn("Missing Rewards.Reward-Mini Pop UP")
		return
	end

	local entries = {
		{ Label = "Coins", Amount = rewards.Coins, Currency = "Gold", IconScale = 1.3 },
		{ Label = "Gems", Amount = rewards.Gems, Currency = "Gems", IconScale = 1.3 },
		{ Label = "Trait Tokens", Amount = rewards.TraitTokens, Currency = "Traits", IconScale = 1 },
	}

	local cards = {}

	for _, entry in ipairs(entries) do
		local card = template:Clone()
		local icon = card:FindFirstChild("Icon")

		card.Name = "CodeReward" .. entry.Currency

		icon.Image = entry.Currency == "Gold" and "rbxassetid://88631269056488"
			or imageFor(playerGui, entry.Currency)

		icon.Size = UDim2.fromScale(icon.Size.X.Scale * entry.IconScale, icon.Size.Y.Scale * entry.IconScale)

		card:FindFirstChild("Count").Text = "+" .. tostring(entry.Amount)
		card:FindFirstChild("ItemName").Text = entry.Label

		card:SetAttribute("RewardAmount", entry.Amount)
		CurrencyGradients.Apply(card, entry.Currency)
		table.insert(cards, card)
	end

	RewardFeed.Push(gui, popup, cards)
end

function CodesController.Start(frames)
	local codes = frames:WaitForChild("Codes")
	local bar = codes:WaitForChild("CodeBar")
	local input = bar:WaitForChild("TextBox")
	local redeem = codes:WaitForChild("Redeem")
	local assets = ReplicatedStorage:WaitForChild("Assets")
	local template = assets:WaitForChild("UITemp"):WaitForChild("Minipop Temp")
	local remote = ReplicatedStorage:WaitForChild("LobbyUnitsRequest")
	if
		not redeem:IsA("GuiButton")
		or not input:IsA("TextBox")
		or not template:IsA("GuiObject")
		or not template.Archivable
	then
		warn("Codes UI or Minipop Temp is not configured correctly")
		return
	end
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local rewardGui = playerGui:FindFirstChild("Rewards")
	local popup = rewardGui and rewardGui:FindFirstChild("Reward-Mini Pop UP")
	if popup and popup:IsA("GuiObject") then
		popup.Visible = false
	end
	local busy = false
	local function submit()
		if busy then
			return
		end
		busy = true
		local ok, response = pcall(remote.InvokeServer, remote, "RedeemCode", input.Text)
		busy = false
		if not ok or type(response) ~= "table" then
			Notifications.Show("Could not redeem your code. Please try again.")
			return
		end
		if not response.Ok then
			Notifications.Show(response.Error or "Could not redeem your code.")
			return
		end
		showRewards(Players.LocalPlayer:WaitForChild("PlayerGui"), response.Rewards, template)
	end
	redeem.Activated:Connect(submit)
	input.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			submit()
		end
	end)
end

return CodesController
