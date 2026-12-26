--// Setup \\--

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local UISounds = {}
local SOUND_IDS = {
	Hover = "rbxassetid://6895079853",
	Click = "rbxassetid://6895079853",
}

local function displayed(object)
	local node = object
	while node do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end

		if node:IsA("LayerCollector") and not node.Enabled then
			return false
		end
		node = node.Parent
	end

	return true
end

function UISounds.Start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local sounds = {}
	for _, name in ipairs({ "Hover", "Click" }) do
		local sound = Instance.new("Sound")
		sound.Name = "LobbyUI" .. name
		sound.SoundId = SOUND_IDS[name]
		sound.Volume = name == "Hover" and 0.18 or 0.35
		sound.PlaybackSpeed = name == "Hover" and 1 or 1.25
		sound.Parent = SoundService
		sounds[name] = sound
	end

	local sfxToggle

	local function enabled()
		if not sfxToggle or not sfxToggle.Parent then
			local frames = playerGui:FindFirstChild("Frames")
			local settings = frames and frames:FindFirstChild("Settings")
			local body = settings and settings:FindFirstChild("Body")
			local scroll = body and body:FindFirstChild("SettingsScroll")
			local row = scroll and scroll:FindFirstChild("Row_SFX")
			sfxToggle = row and row:FindFirstChild("Toggle")
		end

		return not sfxToggle or sfxToggle:GetAttribute("On") ~= false
	end

	local lastHover = 0

	local function play(name)
		if not enabled() then
			return
		end

		if name == "Hover" then
			local now = os.clock()
			if now - lastHover < 0.07 then
				return
			end
			lastHover = now
		end
		sounds[name].TimePosition = 0
		sounds[name]:Play()
	end

	local bound = {}

	local function add(item)
		if bound[item] or not item:IsA("GuiObject") then
			return
		end

		local parent = item.Parent
		local unitCard = item:IsA("Frame")
			and item:GetAttribute("LobbyUnitSlot") ~= nil
			and parent
			and parent:IsA("ScrollingFrame")
		local special = item.Name == "AutoSellToggle"
			or (item.Name == "Toggle" and parent and parent.Parent and parent.Parent.Name == "SettingsScroll")
			or (parent and parent.Name == "ResetRow" and (item.Name == "ResetDataBtn" or item.Name == "ConfirmReset" or item.Name == "CancelReset"))
			or (
				parent
				and parent.Name == "Buttons"
				and (
					item.Name == "EquipBtn"
					or item.Name == "SellBtn"
					or item.Name == "FavoriteBtn"
				)
			)
		if not item:IsA("GuiButton") and not unitCard and not special then
			return
		end

		local connections = {}
		table.insert(
			connections,
			item.MouseEnter:Connect(function()
				if displayed(item) then
					play("Hover")
				end
			end)
		)
		if item:IsA("GuiButton") then
			table.insert(
				connections,
				item.Activated:Connect(function()
					if displayed(item) then
						play("Click")
					end
				end)
			)
		else
			table.insert(
				connections,
				item.InputBegan:Connect(function(input)
					if
						displayed(item)
						and (
							input.UserInputType == Enum.UserInputType.MouseButton1
							or input.UserInputType == Enum.UserInputType.Touch
						)
					then
						play("Click")
					end
				end)
			)
		end
		bound[item] = connections
	end

	local function remove(item)
		if bound[item] then
			for _, connection in ipairs(bound[item]) do
				connection:Disconnect()
			end
			bound[item] = nil
		end
	end

	playerGui.DescendantAdded:Connect(add)
	playerGui.DescendantRemoving:Connect(remove)
	for _, item in ipairs(playerGui:GetDescendants()) do
		add(item)
	end
end

return UISounds
