local methods = {}
methods.__index = methods
local function object(class, name, parent, source)
	local item = setmetatable({ClassName = class, Name = name, children = {}, Source = source, Archivable = true}, methods)
	if parent then table.insert(parent.children, item) end
	return item
end
function methods:IsA(class)
	return self.ClassName == class or (class == "BasePart" and self.ClassName == "Part")
		or (class == "GuiObject" and (self.ClassName == "Frame" or self.ClassName == "ImageLabel" or self.ClassName == "ImageButton"))
end
function methods:GetChildren() return self.children end
function methods:GetFullName() return self.Name end
function methods:FindFirstChildOfClass(class)
	for _, child in ipairs(self.children) do if child:IsA(class) then return child end end
end
local storage = object("ReplicatedStorage", "ReplicatedStorage")
local starter = object("StarterGui", "StarterGui")
local assets = object("Folder", "Assets", storage)
local gradients = object("Folder", "UIGradient", assets)
for _, rarity in ipairs({"Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Omega"}) do
	if not (CASE == "missingGradient" and rarity == "Mythic") then object("UIGradient", rarity, gradients) end
end
local vfx = object("Folder", "VFX", assets)
local aoe = object("Folder", "AoeAssets", vfx)
local effect = object("Part", "Range", aoe); effect.Archivable = CASE ~= "notArchivable"
for _, name in ipairs({"Range", "Max Range"}) do
	local a = object("Attachment", name, effect)
	object("ParticleEmitter", "Circle", a)
	if not (CASE == "missingEmitter" and name == "Max Range") then object("ParticleEmitter", "Thin Dotted Outline", a) end
end
local frames = object("ScreenGui", "Frames", starter)
local towers = object("Frame", "Towers", frames)
local main = object("Frame", "Main", towers)
for index = 1, 6 do
	local slot = object("ImageButton", "Loadout" .. index, main)
	local unit = object("Frame", "Unit", slot)
	local stroke = object("UIStroke", "UIStroke", unit)
	local glow = object("ImageLabel", "Glow", unit)
	object("UIGradient", "Common", stroke)
	if not (CASE == "missingCardGradient" and index == 3) then object("UIGradient", "Common", glow) end
end
local inputs = CASE == "installed" and NEWS or OLDS
local coordinator = object("LocalScript", "GameUnitCoordinator", frames, inputs.coordinator)
local range = object("ModuleScript", "RangeVisuals", coordinator, inputs.range)
local scripts = {coordinator = coordinator, range = range}
if CASE == "custom" then for _, obj in pairs(scripts) do obj.Source = "-- other change\n" .. obj.Source end end
if CASE == "conflict" then range.Source = "different source" end
local before = {}; for name, obj in pairs(scripts) do before[name] = obj.Source end
local env = setmetatable({game = {GetService = function(_, name)
	if name == "RunService" then return {IsRunning = function() return CASE == "playing" end} end
	if name == "ReplicatedStorage" then return storage end
	if name == "StarterGui" then return starter end
	error(name)
end}, print = function() end}, {__index = getfenv()})
local run = assert(loadstring(INSTALLER)); setfenv(run, env)
if CASE == "old" or CASE == "installed" or CASE == "custom" then
	run()
	for name, obj in pairs(scripts) do assert(obj.Source == (CASE == "custom" and "-- other change\n" or "") .. NEWS[name], name) end
	run()
	for name, obj in pairs(scripts) do assert(obj.Source == (CASE == "custom" and "-- other change\n" or "") .. NEWS[name], name) end
else
	assert(not pcall(run))
	for name, obj in pairs(scripts) do assert(obj.Source == before[name], name) end
end
