--// Setup \\--

local TweenService = game:GetService("TweenService")
local MenuNavigation = {}
local map = {
	Codes = "Codes",
	Inventory = "Units",
	Items = "Items",
	Quest = "Quests",
	TP = "Teleport",
	Profile = "Profile",
	Summon = "Summon",
	Traits = "Traits",
}

local disabledFrames = { Items = true, Quests = true, Profile = true }

function MenuNavigation.Start(frames, buttons)
	local current, tween, token = nil, nil, 0

	local function scaleFor(frame)
		local scale = frame:FindFirstChildOfClass("UIScale")
		if not scale then
			warn("Missing menu UIScale on " .. frame:GetFullName() .. "; rerun installer")
		end

		return scale
	end

	local function close(frame, instant)
		token += 1
		local ownToken = token
		if tween then
			tween:Cancel()
			tween = nil
		end

		if current == frame then
			current = nil
		end

		local scale = scaleFor(frame)
		if instant or not scale then
			frame.Visible = false
			return
		end
		tween = TweenService:Create(
			scale,
			TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Scale = 0 }
		)
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed and token == ownToken then
				frame.Visible = false
			end
		end)
		tween:Play()
	end

	local function open(name, forceOpen)
		if disabledFrames[name] then
			return
		end

		local frame = frames:FindFirstChild(name)
		if not frame or not frame:IsA("GuiObject") then
			return
		end

		if current == frame then
			if not forceOpen then
				close(frame, false)
			end
			return
		end

		if current then
			close(current, true)
		end
		token += 1
		if tween then
			tween:Cancel()
			tween = nil
		end
		current = frame
		local scale = scaleFor(frame)
		frame.Visible = true
		if not scale then
			return
		end

		scale.Scale = 0.75
		tween = TweenService:Create(
			scale,
			TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		)
		tween:Play()
	end

	for _, frame in ipairs(frames:GetChildren()) do
		if frame:IsA("GuiObject") and frame.Name ~= "Towers" then
			frame.Visible = false
			local closeButton = frame:FindFirstChild("X")
			if closeButton and closeButton:IsA("GuiButton") then
				closeButton.Activated:Connect(function()
					close(frame, false)
				end)
			end
		end
	end

	local main = buttons:WaitForChild("Main")
	local layout = main:WaitForChild("Layout")

	local function bind(button)
		if button:IsA("GuiButton") and map[button.Name] then
			if disabledFrames[map[button.Name]] then
				button.Visible = false
			else
				if button.Name == "Codes" then
					button.Visible = true
				end
				button.Activated:Connect(function()
					open(map[button.Name])
				end)
			end
		end
	end

	for _, button in ipairs(layout:GetChildren()) do
		bind(button)
	end

	layout.ChildAdded:Connect(bind)
	local settings = buttons:FindFirstChild("SettingsUI")
	if settings and settings:IsA("GuiButton") then
		settings.Activated:Connect(function()
			open("Settings")
		end)
	end

	return {
		Show = function(name)
			open(name, true)
		end,
		Hide = function(name)
			local frame = frames:FindFirstChild(name)
			if frame and frame:IsA("GuiObject") then
				close(frame, false)
			end
		end,
	}
end

return MenuNavigation
