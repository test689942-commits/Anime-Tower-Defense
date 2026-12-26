local methods={}
local function object(class,name,parent)
	local props={ClassName=class,Name=name,children={},Source="original",Parent=parent}
	local node=setmetatable({}, {__index=function(_,key) return methods[key] or props[key] end,__newindex=function(_,key,value) props[key]=value end})
	if parent then table.insert(parent.children,node) end
	return node
end
function methods:IsA(kind) return kind=="Instance" or self.ClassName==kind or (kind=="LuaSourceContainer" and (self.ClassName=="Script" or self.ClassName=="LocalScript")) end
function methods:FindFirstChild(name) for _,child in ipairs(self.children) do if child.Name==name and child.Parent==self then return child end end end
function methods:GetFullName() return self.Name end
local function setup()
	local world=object("Workspace","Workspace"); local map=object("Model","Map",world); local paths=object("Folder","Paths",map)
	object("Folder","1",paths); local branch=object("Folder","2",paths); object("Model","Path",map)
	local server=object("ServerScriptService","ServerScriptService"); local spawner=object("Script","EnemySpawner",server); local other=object("Script","Other",server)
	local starter=object("StarterPlayer","StarterPlayer"); local scripts=object("StarterPlayerScripts","StarterPlayerScripts",starter); local effects=object("LocalScript","SpawnEffects",scripts)
	local replicated=object("ReplicatedStorage","ReplicatedStorage"); local image=object("ImageLabel","BrokenImage"); image.Image="rbxassetid://203785492"
	local run={IsRunning=function() return false end}; local history=0; local warnings={}; local game={PlaceId=87309381238658}
	local services={Workspace=world,ServerScriptService=server,StarterPlayer=starter,ReplicatedStorage=replicated,RunService=run,ChangeHistoryService={SetWaypoint=function() history+=1 end}}
	function game:GetService(name) return assert(services[name],name) end
	function game:GetDescendants() return {spawner,effects,other,image} end
	local env=setmetatable({game=game,warn=function(message) table.insert(warnings,message) end},{__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
	return fn,spawner,effects,other,branch,run,game,warnings,function() return history end
end
local fn,spawner,effects,other,_,_,_,warnings,history=setup(); fn()
assert(spawner.Source:find('workspace:WaitForChild("Map")',1,true) and effects.Source:find('workspace:WaitForChild("Map")',1,true) and other.Source=="original" and history()==2)
assert(#warnings==2 and warnings[1]:find("PathVisualizer") and warnings[2]:find("BrokenImage.Image"))
local missing,server2,effects2,_,branch=setup(); branch.Parent=nil
assert(not pcall(missing) and server2.Source=="original" and effects2.Source=="original")
local running,server3,_,_,_,run=setup(); run.IsRunning=function() return true end
assert(not pcall(running) and server3.Source=="original")
local wrong,server4,_,_,_,_,game=setup(); game.PlaceId=110906534535723
assert(not pcall(wrong) and server4.Source=="original")
print("Game path installer validates map and place before editing, and reports missing visualizer and mismatched asset references")
