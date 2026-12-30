local methods, mt = {}, {}
mt.__index = methods
mt.__newindex = function(self, key, value)
	if key == "Parent" then
		rawset(self, key, value)
		if value then table.insert(value.children, self) end
	else rawset(self, key, value) end
end
local function object(class, name, parent, source)
	local item = setmetatable({ClassName = class, Name = name, children = {}, Source = source}, mt)
	if parent then item.Parent = parent end
	return item
end
function methods:IsA(class) return self.ClassName == class or (class == "BasePart" and self.ClassName == "Part") end
function methods:GetChildren() return self.children end
function methods:GetFullName() return self.Name end
function methods:FindFirstChildOfClass(class)
	for _, child in ipairs(self.children) do if child:IsA(class) then return child end end
end
local storage = object("ReplicatedStorage", "ReplicatedStorage")
local server = object("ServerScriptService", "ServerScriptService")
local starter = object("StarterPlayer", "StarterPlayer")
local assets = object("Folder", "Assets", storage)
local models = object("Folder", "Models", assets)
local enemies = object("Folder", "Enemies", models)
if CASE ~= "missing" then
	local whale = object("Model", "Island Whale", enemies)
	object("Part", CASE == "rootpart" and "RootPart" or "HumanoidRootPart", whale)
	object("Humanoid", "Humanoid", whale)
end
local animations = object("Folder", "Animations", assets)
local enemyAnimations = object("Folder", "Enemies", animations)
if CASE == "foreign" then
	local folder = object("Folder", "Mini Bosses", enemyAnimations)
	local animation = object("Animation", "Island Whale", folder)
	animation.AnimationId = "rbxassetid://1"
end
local utils = object("Folder", "Utils", storage)
local cmdr = object("ModuleScript", "Cmdr", utils)
local builtins = object("Folder", "BuiltInCommands", cmdr)
local admin = object("Folder", "Admin", builtins)
local playerScripts = object("StarterPlayerScripts", "StarterPlayerScripts", starter)
local starterGui = object("StarterGui", "StarterGui")
local frames = object("ScreenGui", "Frames", starterGui)
local coordinator = object("LocalScript", "GameUnitCoordinator", frames)
local inputs = CASE == "installed" and NEWS or OLDS
local scripts = {
	healthbars = object("ModuleScript", "EnemyHealthBars", coordinator, inputs.healthbars),
	spawner = object("Script", "EnemySpawner", server, inputs.spawner),
	movement = object("LocalScript", "EnemyMovement", playerScripts, inputs.movement),
	command = object("ModuleScript", "gameSpawnEnemy", admin, inputs.command),
}
if CASE == "custom" then for _, value in pairs(scripts) do value.Source = "-- other changes\n" .. value.Source end end
if CASE == "conflict" then scripts.command.Source = "different source" end
if CASE == "duplicate" then object("Script", "EnemySpawner", server) end
local before = {}; for name, value in pairs(scripts) do before[name] = value.Source end
local env = setmetatable({game = { GetService = function(_, name)
	if name == "RunService" then return { IsRunning = function() return CASE == "playing" end } end
	if name == "ReplicatedStorage" then return storage end
	if name == "ServerScriptService" then return server end
	if name == "StarterPlayer" then return starter end
	if name == "StarterGui" then return starterGui end
	error(name)
end }, Instance = {new = function(class) return object(class, class) end}, print = function() end}, {__index = getfenv()})
local run = assert(loadstring(INSTALLER)); setfenv(run, env)
if CASE == "old" or CASE == "installed" or CASE == "custom" or CASE == "rootpart" then
	run()
	for name, value in pairs(scripts) do assert(value.Source == (CASE == "custom" and "-- other changes\n" or "") .. NEWS[name], name) end
	run()
	assert(#enemyAnimations.children == 1)
	local folder = enemyAnimations.children[1]
	assert(folder.Name == "Mini Bosses" and #folder.children == 1)
	assert(folder.children[1].Name == "Island Whale" and folder.children[1].AnimationId == "rbxassetid://82395487200370")
else
	assert(not pcall(run))
	for name, value in pairs(scripts) do assert(value.Source == before[name], name) end
	assert(#enemyAnimations.children == (CASE == "foreign" and 1 or 0))
end
