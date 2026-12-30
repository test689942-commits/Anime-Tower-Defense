local function event()
	local listeners = {}
	local value = {}
	function value:Connect(callback)
		local entry = { callback = callback, active = true }
		table.insert(listeners, entry)
		return { Disconnect = function() entry.active = false end }
	end
	function value:Fire(...)
		for _, entry in ipairs(listeners) do if entry.active then entry.callback(...) end end
	end
	return value
end
local function size(x, xo, y, yo)
	return { X = { Scale = x, Offset = xo }, Y = { Scale = y, Offset = yo } }
end
local function object(class, name)
	local value = { Name = name, ClassName = class, children = {} }
	function value:IsA(expected)
		return expected == self.ClassName or (expected == "GuiObject" and (self.ClassName == "Frame" or self.ClassName == "TextLabel"))
	end
	function value:FindFirstChild(child, recursive)
		if self.children[child] then return self.children[child] end
		if recursive then
			for _, item in pairs(self.children) do
				local found = item:FindFirstChild(child, true)
				if found then return found end
			end
		end
	end
	function value:WaitForChild(child) return self.children[child] end
	function value:Add(child) self.children[child.Name] = child; child.Parent = self; return child end
	return value
end
local enemies = object("Folder", "ActiveEnemies")
enemies.ChildAdded, enemies.ChildRemoved = event(), event()
function enemies:GetChildren() local result = {}; for _, item in pairs(self.children) do table.insert(result, item) end; return result end
local workspace = { WaitForChild = function(_, name) assert(name == "ActiveEnemies"); return enemies end }
local tweens = {}
local tweenService = { Create = function(_, obj, _, props)
	local tween = { cancelled = false }
	function tween:Cancel() self.cancelled = true end
	function tween:Play() obj.Size = props.Size end
	table.insert(tweens, tween)
	return tween
end }
local env = setmetatable({
	game = { GetService = function(_, name) if name == "Workspace" then return workspace elseif name == "TweenService" then return tweenService end end },
	UDim2 = { new = size }, TweenInfo = { new = function() return {} end },
	task = { spawn = function(fn) fn() end },
}, { __index = getfenv() })
local run = assert(loadstring(SOURCE)); setfenv(run, env)
local module = run()
module.Start(); module.Start()
local model = object("Model", "Enemie")
local hum = model:Add(object("Humanoid", "Humanoid"))
hum.Health = 200; hum.MaxHealth = 200
hum.HealthChanged, hum.maxChanged = event(), event()
function hum:GetPropertyChangedSignal(name) assert(name == "MaxHealth"); return self.maxChanged end
local head = model:Add(object("Part", "Head"))
local bar = head:Add(object("BillboardGui", "enemyBar"))
bar.Enabled = false
local holder = bar:Add(object("Frame", "Holder"))
local barFrame = holder:Add(object("Frame", "Bar"))
local track = barFrame:Add(object("Frame", "Track"))
local fill = track:Add(object("Frame", "Fill")); fill.Size = size(0.8, 10, 1, 0)
local lag = track:Add(object("Frame", "Lag")); lag.Size = size(1, 0, 1, 0)
local percent = holder:Add(object("TextLabel", "Percent")); local pctDup = percent:Add(object("TextLabel", "Txt"))
local title = holder:Add(object("TextLabel", "Title")); local titleDup = title:Add(object("TextLabel", "Txt"))
enemies:Add(model); enemies.ChildAdded:Fire(model)
assert(bar.Enabled and percent.Text == "200 / 200" and pctDup.Text == "200 / 200")
assert(title.Text == "Enemie" and titleDup.Text == "Enemie")
hum.Health = 50; hum.HealthChanged:Fire()
assert(fill.Size.X.Scale == 0.2 and fill.Size.X.Offset == 2.5)
assert(lag.Size.X.Scale == 0.25 and percent.Text == "50 / 200")
hum.MaxHealth = 100; hum.maxChanged:Fire()
assert(tweens[1].cancelled and fill.Size.X.Scale == 0.4 and percent.Text == "50 / 100")
enemies.ChildRemoved:Fire(model)
assert(tweens[2].cancelled)
hum.Health = 0; hum.HealthChanged:Fire()
assert(percent.Text == "50 / 100")

local whale = object("Model", "Island Whale")
local whaleHum = whale:Add(object("Humanoid", "Humanoid"))
whaleHum.Health = 2208; whaleHum.MaxHealth = 2208
whaleHum.HealthChanged, whaleHum.maxChanged = event(), event()
function whaleHum:GetPropertyChangedSignal() return self.maxChanged end
local whaleRoot = whale:Add(object("Part", "HumanoidRootPart"))
local whaleBar = whaleRoot:Add(object("BillboardGui", "enemyBar"))
local whaleHolder = whaleBar:Add(object("Frame", "Holder"))
local whaleBarFrame = whaleHolder:Add(object("Frame", "Bar"))
local whaleTrack = whaleBarFrame:Add(object("Frame", "Track"))
local whaleFill = whaleTrack:Add(object("Frame", "Fill")); whaleFill.Size = size(1, 0, 1, 0)
local whaleTitle = whaleHolder:Add(object("TextLabel", "Title"))
enemies:Add(whale); enemies.ChildAdded:Fire(whale)
assert(whaleBar.Enabled and whaleTitle.Text == "Island Whale")
whaleHum.Health = 1104; whaleHum.HealthChanged:Fire()
assert(whaleFill.Size.X.Scale == 0.5)
