local methods={}
local function object(class)
	local p={ClassName=class,Name=class,children={},Source="original"}
	return setmetatable({}, {__index=function(_,k) return methods[k] or p[k] end,
		__newindex=function(self,k,v) if k=="Parent" then if p.Parent then local i=table.find(p.Parent.children,self); if i then table.remove(p.Parent.children,i) end end; p.Parent=v; if v then table.insert(v.children,self) end else p[k]=v end end})
end
function methods:IsA(class) return self.ClassName==class end
function methods:FindFirstChild(name) for _,item in ipairs(self.children) do if item.Name==name then return item end end end
local function add(parent,class,name) local item=object(class); item.Name=name; item.Parent=parent; return item end
local function setup(withClient)
	local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local gui=add(frames,"LocalScript","GuiAnimator"); local modules=add(gui,"Folder","UnitsSystem")
	local controller=add(modules,"ModuleScript","TraitsController"); local other=add(modules,"ModuleScript","Other")
	local client=withClient and add(modules,"ModuleScript","Progression")
	local traits=add(frames,"Frame","Traits"); local list=add(traits,"Frame","TraitChangeFrame")
	for _,id in ipairs({"Adept","Ascension","Astral","Aurora","Celestial","Ethereal","Fortune","Golden","Lighting","Powerful","Radiant","Range","Swift","Xenith"}) do local row=add(list,"Frame",id); add(row,"TextLabel","TraitName"); add(row,"TextLabel","TraitChange") end
	local service=object("ServerScriptService"); local server=add(service,"Script","LobbyUnitServer"); local progression=add(server,"ModuleScript","Progression"); local config=add(server,"ModuleScript","Config"); config.Source="custom config"
	local history=0; local running=false
	local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,ServerScriptService=service,RunService={IsRunning=function() return running end},ChangeHistoryService={SetWaypoint=function() history+=1 end}})[name] end}}, {__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
	return fn,controller,progression,client,server,config,other,list,function() return history end,function(value) running=value end
end
for _,withClient in ipairs({false,true}) do
	local fn,controller,progression,client,server,config,other,_,history=setup(withClient)
	fn(); assert(controller.Source:find("DisplayName",1,true) and progression.Source:find("Weight = 2800",1,true))
	assert(server.Source=="original" and config.Source=="custom config" and other.Source=="original")
	if client then assert(client.Source==progression.Source) end
	local src=progression.Source; fn(); assert(progression.Source==src and history()==4)
end
local fn,controller,progression,_,_,_,_,list,history,setRunning=setup(false)
list:FindFirstChild("Adept"):FindFirstChild("TraitName").Parent=nil
assert(not pcall(fn) and controller.Source=="original" and progression.Source=="original" and history()==0)
local live,lc,lp,_,_,_,_,_,lh,run=setup(false); run(true)
assert(not pcall(live) and lc.Source=="original" and lp.Source=="original" and lh()==0)
print("Trait balance patch validates and updates only progression and Traits UI sources")
