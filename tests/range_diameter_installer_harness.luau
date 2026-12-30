local methods = {}
methods.__index = methods
local function object(class, name, parent, source)
	local item = setmetatable({ClassName = class, Name = name, children = {}, Source = source}, methods)
	if parent then table.insert(parent.children, item) end
	return item
end
function methods:IsA(class) return self.ClassName == class end
function methods:GetChildren() return self.children end
function methods:GetFullName() return self.Name end
local starter = object("StarterGui", "StarterGui")
local frames = object("ScreenGui", "Frames", starter)
local coordinator = object("LocalScript", "GameUnitCoordinator", frames)
local module = object("ModuleScript", "RangeVisuals", coordinator, CASE == "installed" and NEW or OLD)
if CASE == "custom" then module.Source = "-- custom\n" .. module.Source end
if CASE == "conflict" then module.Source = "unrelated source" end
if CASE == "duplicate" then object("ModuleScript", "RangeVisuals", coordinator, "") end
local before = module.Source
local env = setmetatable({game = {GetService = function(_, name)
	if name == "RunService" then return {IsRunning = function() return CASE == "playing" end} end
	if name == "StarterGui" then return starter end
	error(name)
end}, print = function() end}, {__index = getfenv()})
local run = assert(loadstring(INSTALLER)); setfenv(run, env)
if CASE == "old" or CASE == "installed" or CASE == "custom" then
	run(); assert(module.Source == (CASE == "custom" and "-- custom\n" or "") .. NEW)
	run(); assert(module.Source == (CASE == "custom" and "-- custom\n" or "") .. NEW)
else
	assert(not pcall(run)); assert(module.Source == before)
end
