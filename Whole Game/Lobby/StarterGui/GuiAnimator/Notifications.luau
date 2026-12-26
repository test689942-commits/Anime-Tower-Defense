--// Setup \\--

local Players = game:GetService("Players")
local Notifications = {}
local stacks = setmetatable({}, { __mode = "k" })

--// Helpers \\--

function Notifications.FormatNumber(value)
	local digits = tostring(math.floor(value + 0.5))
	local formatted = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()

	return (formatted:gsub("^,", ""))
end

local function findTemplate()
	local playerGui = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local notificationGui = playerGui and playerGui:FindFirstChild("Notifications")
	local toast = notificationGui and notificationGui:FindFirstChild("Toast")
	local detail = toast and toast:FindFirstChild("Detail")
	if not (notificationGui and notificationGui:IsA("ScreenGui")) then
		return nil
	end
	if not (toast and toast:IsA("GuiObject") and toast.Archivable) then
		return nil
	end
	if not (detail and detail:IsA("TextLabel")) then
		return nil
	end
	return notificationGui, toast
end

local function arrange(gui, template)
	local stack = stacks[gui]
	if not stack then
		return
	end

	local offset = 28
	for index = #stack, 1, -1 do
		if stack[index].Parent ~= gui then
			table.remove(stack, index)
		end
	end
	for index, toast in ipairs(stack) do
		toast.LayoutOrder = index
		toast.Position = UDim2.new(template.Position.X.Scale, template.Position.X.Offset, 0, offset)
		local height = toast.AbsoluteSize.Y
		if height <= 0 then
			height = math.max(template.AbsoluteSize.Y, toast.Size.Y.Offset)
			if height <= 0 then
				height = 82
			end
		end
		offset += height + 8
	end
end

local function dismiss(gui, template, toast)
	local stack = stacks[gui]
	if stack then
		local index = table.find(stack, toast)
		if index then
			table.remove(stack, index)
		end
	end
	if toast.Parent then
		toast:Destroy()
	end
	arrange(gui, template)
end

--// Notifications \\--

function Notifications.Show(title, message)
	local notificationGui, template = findTemplate()
	if not notificationGui then
		warn("Missing archivable Notifications.Toast with Detail")
		return
	end

	local toast = template:Clone()
	if not toast then
		warn("Could not clone Notifications.Toast")
		return
	end
	local detail = toast:FindFirstChild("Detail")
	if not (detail and detail:IsA("TextLabel")) then
		toast:Destroy()
		warn("Notifications.Toast.Detail must be archivable")
		return
	end
	toast.Name = "LobbyNotification"
	local heading = toast:FindFirstChild("Heading")
	if heading and heading:IsA("GuiObject") then
		heading.Visible = false
	end
	detail.Text = tostring(message or title or "")
	toast.Visible = true
	toast.Parent = notificationGui
	template.Visible = false
	notificationGui.Enabled = true

	local stack = stacks[notificationGui]
	if not stack then
		stack = {}
		stacks[notificationGui] = stack
	end
	table.insert(stack, toast)
	arrange(notificationGui, template)
	task.delay(4, function()
		dismiss(notificationGui, template, toast)
	end)
end

return Notifications
