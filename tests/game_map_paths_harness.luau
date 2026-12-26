local function event()
	local callbacks={}
	return {Connect=function(_,fn) table.insert(callbacks,fn) end, Fire=function(_,...) for _,fn in ipairs(callbacks) do fn(...) end end}
end
local methods={}
local function object(class,name,parent)
	local obj={ClassName=class,Name=name,Parent=parent,children={},attributes={}}
	setmetatable(obj,{__index=methods})
	if parent then parent.children[name]=obj end
	return obj
end
function methods:WaitForChild(name) return assert(self.children[name],"Missing " .. self.Name .. "." .. name) end
function methods:FindFirstChild(name) return self.children[name] end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:GetDescendants()
	local items={}
	local function add(parent) for _,node in pairs(parent.children) do table.insert(items,node); add(node) end end
	add(self)
	return items
end
function methods:IsA(kind) return self.ClassName==kind end
local world=object("Workspace","Workspace")
local map=object("Folder","Map",world)
local paths=object("Folder","Paths",map)
local main=object("Folder","1",paths); local branches=object("Folder","2",paths)
local routeCalls={}
local route={GetCorners=function(path,other,base) table.insert(routeCalls,{path,other,base}); return {path} end, Build=function(points) return {points} end}
local replicated=object("ReplicatedStorage","ReplicatedStorage"); local routeModule=object("ModuleScript","EnemyRoute",replicated); object("Folder","Enemies",replicated)
local services={ReplicatedStorage=replicated,RunService={},PhysicsService={},Players={}}
local env=setmetatable({game={GetService=function(_,name) return assert(services[name],name) end},workspace=world,require=function(module) assert(module==routeModule); return route end,Random={new=function() return {} end}},{__index=getfenv()})
local preamble=assert(SERVER:match("^(.-)local SECOND_PATH_DELAY = 60")); local fn=assert(loadstring(preamble.."\nreturn waypoints, paths, routes")); setfenv(fn,env)
local result,actualPaths,routes=fn()
assert(result==main and actualPaths==paths and #routes==3 and #routeCalls==3)
assert(routeCalls[1][1]==main and routeCalls[2][1]==branches and routeCalls[2][2]==false and routeCalls[2][3]==main and routeCalls[3][2]==true)
local active=object("Folder","ActiveEnemies",world); active.ChildAdded=event()
local path=object("Folder","Path",map); local entrance=object("Folder","Entrance",path); local mainEffect=object("Folder","SpawnEffect",entrance)
local branch=object("Folder","SecondPath",path); local branchEntrance=object("Folder","Entrance",branch); local branchEffect=object("Folder","SpawnEffect",branchEntrance)
local mainEmitter=object("ParticleEmitter","MainEmitter",mainEffect); mainEmitter.attributes.EmitCount=4; local branchEmitter=object("ParticleEmitter","BranchEmitter",branchEffect)
function methods:Emit(count) self.Emitted=(self.Emitted or 0)+count end
local effectsChunk=assert(loadstring(EFFECTS)); setfenv(effectsChunk,env); effectsChunk()
local enemy=object("Model","Enemy"); active.ChildAdded:Fire(enemy); assert(mainEmitter.Emitted==4 and branchEmitter.Emitted==nil)
enemy.attributes.Path=2; active.ChildAdded:Fire(enemy); assert(branchEmitter.Emitted==1 and mainEmitter.Emitted==4)
env.ReplicatedStorage=replicated
local visualize=assert(SERVER:match('(local pathVisualizer = ReplicatedStorage:FindFirstChild%(%"PathVisualizer%"%)(.-)pathVisualizer%.Parent = ReplicatedStorage)'))
local visual=object("Model","PathVisualizer",replicated); local viz=assert(loadstring(visualize.."\nreturn pathVisualizer")); setfenv(viz,env); assert(viz()==visual)
replicated.children.PathVisualizer=nil; local worldVisual=object("Model","PathVisualizer",world); assert(viz()==worldVisual and worldVisual.Parent==replicated)
print("Enemy routes and spawn particles use Workspace.Map paths; existing path visualizer locations both work")
