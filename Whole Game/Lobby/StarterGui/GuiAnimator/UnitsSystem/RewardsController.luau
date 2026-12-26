--// Setup \\--

local RewardsController = {}
local statusBaselines = setmetatable({}, { __mode = "k" })

function RewardsController.ShowError(summon, message)
	local status = summon:FindFirstChild("BannerNumber")
	if not status or not status:IsA("TextLabel") then
		return
	end

	local previous = statusBaselines[status] or status.Text
	statusBaselines[status] = previous
	local shown = "Summon failed: " .. tostring(message)
	status.Text = shown
	task.delay(2, function()
		if status.Parent and status.Text == shown then
			status.Text = previous
			statusBaselines[status] = nil
		end
	end)
end

return RewardsController
