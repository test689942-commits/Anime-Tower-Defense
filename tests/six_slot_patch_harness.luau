local methods={}
local function object(class)
	local p={ClassName=class,Name=class,children={},attributes={},Source="original",Archivable=true}
	return setmetatable({}, {__index=function(_,key) return methods[key] or p[key] end,
		__newindex=function(self,key,value) if key=="Parent" then if p.Parent then local i=table.find(p.Parent.children,self); if i then table.remove(p.Parent.children,i) end end; p.Parent=value; if value then table.insert(value.children,self) end else p[key]=value end end})
end
function methods:IsA(class) return self.ClassName==class or (class=="GuiObject" and self.ClassName=="Frame") end
function methods:FindFirstChild(name) for _,item in ipairs(self.children) do if item.Name==name then return item end end end
function methods:FindFirstChildOfClass(class) for _,item in ipairs(self.children) do if item:IsA(class) then return item end end end
function methods:GetChildren() return table.clone(self.children) end
function methods:GetDescendants() local result={} for _,item in ipairs(self.children) do table.insert(result,item); for _,child in ipairs(item:GetDescendants()) do table.insert(result,child) end end return result end
function methods:SetAttribute(name,value) self.attributes[name]=value end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:Destroy() self.Parent=nil end
function methods:Clone() local copy=object(self.ClassName); copy.Name=self.Name; copy.Color=self.Color; return copy end
local function add(parent,class,name) local item=object(class); item.Name=name; item.Parent=parent; return item end
local function setup()
	local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local gui=add(frames,"LocalScript","GuiAnimator"); local modules=add(gui,"Folder","UnitsSystem"); local inventory=add(modules,"ModuleScript","InventoryController"); local other=add(modules,"ModuleScript","Other")
	local traits=add(frames,"Frame","Traits"); local list=add(traits,"Frame","TraitChangeFrame"); local adept=add(list,"Frame","Adept"); local traitIcon=add(adept,"ImageLabel","TraitIcon"); local traitGradient=add(traitIcon,"UIGradient","UIGradient"); traitGradient.Color="authored trait"
	local hud=add(starter,"ScreenGui","Hud"); local towers=add(hud,"Frame","Towers"); local main=add(towers,"Frame","Main")
	local slots={}
	for i=1,6 do
		local slot=add(main,"Frame","Loadout"..i); slots[i]=slot; local unit=add(slot,"Frame","Unit"); unit.Visible=true
		add(unit,"TextLabel","Name"); add(unit,"TextLabel","Lvl"); add(unit,"ViewportFrame","ViewportFrame"); add(unit,"ImageLabel","TraitIcon")
		local glow=add(unit,"ImageLabel","Glow"); local stroke=add(unit,"UIStroke","UIStroke")
		if i==1 then add(glow,"UIGradient","Common").Color="authored glow"; add(stroke,"UIGradient","Common").Color="authored stroke" end
	end
	local storage=object("ReplicatedStorage"); local serverService=object("ServerScriptService"); local server=add(serverService,"Script","LobbyUnitServer"); local config=add(server,"ModuleScript","Config")
	config.Source="-- MaxEquipped = 999, preserve comment\nreturn {\n\tMaxEquipped = 5, -- user note\n\tEnableStudioSaving = true,\n\tSummonPrice = 123,\n}\n"
	local history=0
	local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,ReplicatedStorage=storage,ServerScriptService=serverService,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() history+=1 end}})[name] end}}, {__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
	return fn,inventory,server,config,other,slots,traitGradient,function() return history end
end
local fn,inventory,server,config,other,slots,source,history=setup()
local before=config.Source; fn()
assert(config.Source==before:gsub("MaxEquipped = 5,", "MaxEquipped = 6,"))
assert(inventory.Source:find("index = 1, 6",1,true) and server.Source:find("config.MaxEquipped",1,true) and other.Source=="original")
local card=slots[6]:FindFirstChild("Unit"); local icon=card:FindFirstChild("TraitIcon"); local trait=assert(icon:FindFirstChild("TraitIconGradient"))
assert(trait.Color=="authored trait" and not trait.Enabled and not card.Visible and source.Color=="authored trait")
assert(card:FindFirstChild("Glow"):FindFirstChild("LobbyRarityGradient").Color=="authored glow")
assert(card:FindFirstChildOfClass("UIStroke"):FindFirstChild("LobbyRarityGradient").Color=="authored stroke")
local result=config.Source; fn(); assert(config.Source==result and icon:FindFirstChild("TraitIconGradient")==trait and history()==4)
local bad,bi,bs,bc,_,badSlots=setup(); badSlots[6].Parent=nil
local original=bc.Source; assert(not pcall(bad) and bc.Source==original and bi.Source=="original" and bs.Source=="original")
local duplicate,di,ds,dc=setup(); dc.Source="return {\nMaxEquipped = 5,\nMaxEquipped = 5,\n}"
assert(not pcall(duplicate) and di.Source=="original" and ds.Source=="original")
local expression,ei,es,ec=setup(); ec.Source="return {\nMaxEquipped = 5 + 1,\n}"
assert(not pcall(expression) and ei.Source=="original" and es.Source=="original")
print("Six-slot patch preserves custom config, prepares slot six visuals, and validates before changes")
