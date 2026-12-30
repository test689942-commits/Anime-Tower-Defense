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
local coordinator = object("LocalScript", "GameUnitCoordinator", frames, CASE == "installed" and NEW or OLD)
if CASE == "custom" then coordinator.Source = "-- custom change\n" .. coordinator.Source end
if CASE == "conflict" then coordinator.Source = "different source" end
if CASE == "duplicate" then object("LocalScript", "GameUnitCoordinator", frames, "") end
local before = coordinator.Source
local env = setmetatable({game = {GetService = function(_, name)
	if name == "RunService" then return {IsRunning = function() return CASE == "playing" end} end
	if name == "StarterGui" then return starter end
	error(name)
end}, print = function() end}, {__index = getfenv()})
local run = assert(loadstring(INSTALLER)); setfenv(run, env)
if CASE == "old" or CASE == "installed" or CASE == "custom" then
	run(); assert(coordinator.Source == (CASE == "custom" and "-- custom change\n" or "") .. NEW)
	run(); assert(coordinator.Source == (CASE == "custom" and "-- custom change\n" or "") .. NEW)
else
	assert(not pcall(run)); assert(coordinator.Source == before)
end
