-- Fades the sky to night while a portal is open, then restores the original lighting
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local FADE_TIME = 0.45
local NIGHT = {
	Ambient = Color3.fromRGB(38, 40, 62),
	OutdoorAmbient = Color3.fromRGB(38, 40, 62),
	Brightness = 1,
	FogEnd = 100000,
}
local CLEAR_AIR = { Density = 0, Haze = 0, Glare = 0 }

local Night = {}

local changes = {}
local disabledEffects = {}
local connection
local amount = 0
local target = 0

local function addChange(object, property, night)
	table.insert(changes, { object = object, property = property, day = object[property], night = night })
end

local function apply(alpha)
	for _, change in changes do
		local day, night = change.day, change.night
		change.object[change.property] = if typeof(day) == "Color3" then day:Lerp(night, alpha) else day + (night - day) * alpha
	end
end

local function restore()
	connection:Disconnect()
	connection = nil
	apply(0)
	for _, effect in disabledEffects do
		effect.Enabled = true
	end
	table.clear(changes)
	table.clear(disabledEffects)
end

local function step(dt)
	local change = dt / FADE_TIME
	amount += math.clamp(target - amount, -change, change)
	if amount == 0 and target == 0 then
		restore()
	else
		apply(amount * amount * (3 - 2 * amount))
	end
end

function Night.start()
	target = 1
	if connection then
		return
	end
	addChange(Lighting, "ClockTime", if Lighting.ClockTime > 12 then 24 else 0)
	for property, value in NIGHT do
		addChange(Lighting, property, value)
	end
	for _, child in Lighting:GetChildren() do
		if child:IsA("Atmosphere") then
			for property, value in CLEAR_AIR do
				addChange(child, property, value)
			end
		elseif child:IsA("PostEffect") and child.Enabled then
			child.Enabled = false
			table.insert(disabledEffects, child)
		end
	end
	connection = RunService.Heartbeat:Connect(step)
end

function Night.stop()
	target = 0
end

return Night
