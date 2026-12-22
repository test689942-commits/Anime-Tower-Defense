--// Setup \\--

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Notifications = {}
local notificationGeneration = 0
local currentAnimation

function Notifications.FormatNumber(value)
	local digits = tostring(math.floor(value + 0.5))
	local formatted = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()

	return (formatted:gsub("^,", ""))
end

local function findNotificationElements()
	local playerGui = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local notificationGui = playerGui and playerGui:FindFirstChild("Notifications")
	local toast = notificationGui and notificationGui:FindFirstChild("Toast")
	local detail = toast and toast:FindFirstChild("Detail")

	if not notificationGui or not notificationGui:IsA("ScreenGui") then
		return nil
	end

	if not toast or not toast:IsA("GuiObject") then
		return nil
	end

	if not detail or not detail:IsA("TextLabel") then
		return nil
	end

	return notificationGui, toast, detail
end

local function setNotificationText(toast, detail, title, message)
	local heading = toast:FindFirstChild("Heading")

	if heading and heading:IsA("TextLabel") then
		heading.Text = title
		detail.Text = message
		return
	end

	detail.Text = title .. "\n" .. message
end

local function animateToast(toast, position, duration, easingStyle, easingDirection)
	local tweenInfo = TweenInfo.new(duration, easingStyle, easingDirection)

	currentAnimation = TweenService:Create(toast, tweenInfo, { Position = position })
	currentAnimation:Play()
end

local function dismissAfterDelay(toast, generation)
	task.delay(4, function()
		if notificationGeneration ~= generation or not toast.Parent then
			return
		end

		animateToast(
			toast,
			UDim2.new(0.5, 0, 0, -100),
			0.25,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)

		task.delay(0.25, function()
			if notificationGeneration == generation and toast.Parent then
				toast.Visible = false
			end
		end)
	end)
end

function Notifications.Show(title, message)
	local notificationGui, toast, detail = findNotificationElements()

	if not notificationGui then
		warn("Missing prepared Notifications GUI; rerun the Studio installer")
		return
	end

	notificationGeneration += 1
	local generation = notificationGeneration

	if currentAnimation then
		currentAnimation:Cancel()
	end

	setNotificationText(toast, detail, title, message)

	notificationGui.Enabled = true
	toast.Visible = true
	toast.Position = UDim2.new(0.5, 0, 0, -100)

	animateToast(
		toast,
		UDim2.new(0.5, 0, 0, 28),
		0.32,
		Enum.EasingStyle.Quart,
		Enum.EasingDirection.Out
	)
	dismissAfterDelay(toast, generation)
end

return Notifications
