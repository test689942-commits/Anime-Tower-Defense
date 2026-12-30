local original = "-- unrelated\nlocal AIR_HEIGHT = 4\n-- end\n"
local updated = "-- unrelated\nlocal AIR_HEIGHT = 2\n-- end\n"
local scriptObject = {Name = "EnemySpawner", Source = CASE == "updated" and updated or original}
function scriptObject:IsA(class) return class == "Script" end
if CASE == "mismatch" then scriptObject.Source = "local AIR_HEIGHT = 7\n" end
if CASE == "ambiguous" then scriptObject.Source = original .. "local AIR_HEIGHT = 4\n" end
if CASE == "conflict" then scriptObject.Source = original .. "local AIR_HEIGHT = 2\n" end
local children = CASE == "missing" and {} or {scriptObject}
if CASE == "duplicate" then table.insert(children, scriptObject) end
local env = setmetatable({
	game = {GetService = function(_, name)
		if name == "RunService" then return {IsRunning = function() return CASE == "playing" end} end
		return {GetChildren = function() return children end}
	end},
	print = function() end,
}, {__index = getfenv()})
local run = assert(loadstring(INSTALLER)); setfenv(run, env)
local before = scriptObject.Source
if CASE == "old" or CASE == "updated" then
	run(); assert(scriptObject.Source == updated)
	run(); assert(scriptObject.Source == updated)
else
	assert(not pcall(run)); assert(scriptObject.Source == before)
end
