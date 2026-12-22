local methods={}
local guiClasses={Frame=true,TextLabel=true,TextButton=true,ImageLabel=true,ImageButton=true,ScrollingFrame=true,CanvasGroup=true}
local function object(class)
	local p={ClassName=class,Name=class,children={},attributes={},Source="original",Visible=true}
	return setmetatable({}, {__index=function(_,key) return methods[key] or p[key] end,
		__newindex=function(self,key,value) if key=="Parent" then if p.Parent then local i=table.find(p.Parent.children,self); if i then table.remove(p.Parent.children,i) end end; p.Parent=value; if value then table.insert(value.children,self) end else p[key]=value end end})
end
function methods:IsA(class) return self.ClassName==class or (class=="GuiObject" and guiClasses[self.ClassName]) end
function methods:FindFirstChild(name) for _,item in ipairs(self.children) do if item.Name==name then return item end end end
function methods:GetChildren() return table.clone(self.children) end
function methods:GetDescendants() local result={} for _,item in ipairs(self.children) do table.insert(result,item); for _,child in ipairs(item:GetDescendants()) do table.insert(result,child) end end return result end
function methods:SetAttribute(name,value) self.attributes[name]=value end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:Destroy() self.Parent=nil end
local function add(parent,class,name) local item=object(class); item.Name=name; item.Parent=parent; return item end
local function setup()
    local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local gui=add(frames,"LocalScript","GuiAnimator"); local shared=add(gui,"ModuleScript","Shared"); local modules=add(gui,"Folder","UnitsSystem"); local visual=add(modules,"ModuleScript","SellVisual"); local sell=add(modules,"ModuleScript","SellController"); local rewards=add(modules,"ModuleScript","RewardsController"); local untouched=add(modules,"ModuleScript","InventoryController")
    local storage=object("ReplicatedStorage"); local assets=add(storage,"Folder","Assets"); local library=add(assets,"Folder","UIGradient"); local gradient=add(library,"UIGradient","Sell"); local secret=add(library,"UIGradient","secret")
    local history=0
    local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,ReplicatedStorage=storage,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() history+=1 end}})[name] end}}, {__index=getfenv()})
    local fn=assert(loadstring(SOURCE)); setfenv(fn,env); return fn,shared,visual,sell,rewards,untouched,gradient,secret,function() return history end
end
local fn,shared,visual,sell,rewards,untouched,gradient,secret,history=setup(); fn()
assert(shared.Source:find("LobbySellAnimated",1,true) and visual.Source:find("LobbySellAnimated",1,true) and sell.Source:find("drag.selecting",1,true) and rewards.Source:find("LobbySellAnimated",1,true))
assert(untouched.Source=="original" and gradient.Parent and secret.Parent and history()==2); fn(); assert(history()==4)
local missing,missingShared,missingVisual,missingSell,missingRewards,_,missingGradient=setup(); missingGradient:Destroy(); assert(not pcall(missing) and missingShared.Source=="original" and missingVisual.Source=="original" and missingSell.Source=="original" and missingRewards.Source=="original")
print("Sell interaction patch replaces only intended modules and validates before edits")
