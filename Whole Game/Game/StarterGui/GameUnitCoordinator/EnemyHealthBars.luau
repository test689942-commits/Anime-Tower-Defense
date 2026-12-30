--// Services \\--

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local EnemyHealthBars = {}
local started = false

--// Presentation \\--

local function text(target, value)
	if not target then
		return
	end
	if target:IsA("TextLabel") or target:IsA("TextButton") then
		target.Text = value
	end
	local duplicate = target:FindFirstChild("Txt")
	if duplicate and (duplicate:IsA("TextLabel") or duplicate:IsA("TextButton")) then
		duplicate.Text = value
	end
end

local function scaled(size, fraction)
	return UDim2.new(size.X.Scale * fraction, size.X.Offset * fraction, size.Y.Scale, size.Y.Offset)
end

--// Enemy Bars \\--

function EnemyHealthBars.Start()
	if started then
		return
	end
	started = true
	local enemies = Workspace:WaitForChild("ActiveEnemies")
	local entries = {}

	local function remove(model)
		local entry = entries[model]
		entries[model] = nil
		if not entry then
			return
		end
		for _, connection in ipairs(entry.Connections) do
			connection:Disconnect()
		end
		if entry.Tween then
			entry.Tween:Cancel()
		end
	end

	local function add(model)
		if not model:IsA("Model") or entries[model] then
			return
		end
		local entry = { Connections = {} }
		entries[model] = entry
		task.spawn(function()
			local humanoid = model:WaitForChild("Humanoid", 10)
			local head
			if model.Name == "Island Whale" then
				head = model:WaitForChild("HumanoidRootPart", 10)
			else
				head = model:WaitForChild("Head", 10)
			end
			local bar = head and head:WaitForChild("enemyBar", 10)
			local holder = bar and bar:WaitForChild("Holder", 10)
			if entries[model] ~= entry or model.Parent ~= enemies or not humanoid or not humanoid:IsA("Humanoid") or not holder then
				return
			end
			if bar:IsA("BillboardGui") then
				bar.Enabled = true
			end
			local barFrame = holder:WaitForChild("Bar", 10)
			local track = barFrame and barFrame:WaitForChild("Track", 10)
			local fill = track and track:WaitForChild("Fill", 10)
			local lag = track and track:FindFirstChild("Lag")
			if entries[model] ~= entry or model.Parent ~= enemies or not fill or not fill:IsA("GuiObject") then
				return
			end
			local fullSize = fill.Size
			local lagSize = lag and lag:IsA("GuiObject") and lag.Size or nil
			local percent = holder:FindFirstChild("Percent", true)
			local title = holder:FindFirstChild("Title", true)
			text(title, model.Name)
			local first = true

			local function update()
				local maxHealth = humanoid.MaxHealth
				local fraction = maxHealth > 0 and math.clamp(humanoid.Health / maxHealth, 0, 1) or 0
				fill.Size = scaled(fullSize, fraction)
				local current = math.ceil(math.max(0, humanoid.Health))
				local maximum = math.floor(math.max(0, maxHealth) + 0.5)
				text(percent, tostring(current) .. " / " .. tostring(maximum))
				if lagSize then
					if entry.Tween then
						entry.Tween:Cancel()
					end
					local target = scaled(lagSize, fraction)
					if first then
						lag.Size = target
					else
						entry.Tween = TweenService:Create(lag, TweenInfo.new(0.3), { Size = target })
						entry.Tween:Play()
					end
				end
				first = false
			end

			table.insert(entry.Connections, humanoid.HealthChanged:Connect(update))
			table.insert(entry.Connections, humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(update))
			update()
		end)
	end

	enemies.ChildAdded:Connect(add)
	enemies.ChildRemoved:Connect(remove)
	for _, model in ipairs(enemies:GetChildren()) do
		add(model)
	end
end

return EnemyHealthBars
