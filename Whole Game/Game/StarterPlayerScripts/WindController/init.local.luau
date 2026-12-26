local Camera = workspace.CurrentCamera
local RunService = game:GetService("RunService")

local WIND_DIRECTION = Vector3.new(1,0,0.3)
local WIND_SPEED = 5.5
local WIND_POWER = 1


local WindLines = require(script.WindLines)
local WindShake = require(script.WindShake)

WindLines:Init({
	Direction = WIND_DIRECTION;
	Speed = WIND_SPEED;
	Lifetime = 1.5;
	SpawnRate = 11; -- change 0 to 11 if u want wind lines enabled
})

WindShake:Init()
WindShake:SetDefaultSettings({
	Speed = WIND_SPEED;
	Direction = WIND_DIRECTION;
	Power = WIND_POWER;
})


local WIND_ATTRIBUTE = "Wind"

local function ShouldShake(Object)
	if not Object:IsA("BasePart") then
		return false
	end

	local AttributeValue = Object:GetAttribute(WIND_ATTRIBUTE)

	return AttributeValue ~= nil and AttributeValue ~= false
end

local function AddShake(Object)
	if not ShouldShake(Object) then
		return
	end

	local Settings = {}
	local CustomSpeed = Object:GetAttribute("WindSpeed")
	local CustomPower = Object:GetAttribute("WindPower")

	if typeof(CustomSpeed) == "number" then
		Settings.Speed = CustomSpeed
	end

	if typeof(CustomPower) == "number" then
		Settings.Power = CustomPower
	end

	WindShake:AddObjectShake(Object, Settings)
end

for _, Object in pairs(workspace:GetDescendants()) do
	AddShake(Object)
end

workspace.DescendantAdded:Connect(AddShake)
