local methods={}
local function object(class)
	local p={ClassName=class,Name=class,children={},attributes={},Source="original",Archivable=true}
	return setmetatable({}, {__index=function(_,key) return methods[key] or p[key] end,
		__newindex=function(self,key,value) if key=="Parent" then if p.Parent then local i=table.find(p.Parent.children,self); if i then table.remove(p.Parent.children,i) end end; p.Parent=value; if value then table.insert(value.children,self) end else p[key]=value end end})
end
function methods:IsA(class) return self.ClassName==class end
function methods:FindFirstChild(name) for _,item in ipairs(self.children) do if item.Name==name then return item end end end
function methods:FindFirstChildOfClass(class) for _,item in ipairs(self.children) do if item:IsA(class) then return item end end end
function methods:GetChildren() return table.clone(self.children) end
function methods:GetDescendants() local result={} for _,item in ipairs(self.children) do table.insert(result,item); for _,child in ipairs(item:GetDescendants()) do table.insert(result,child) end end return result end
function methods:SetAttribute(name,value) self.attributes[name]=value end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:Destroy() self.Parent=nil end
function methods:Clone() local copy=object(self.ClassName); copy.Name=self.Name; copy.Color=self.Color; for _,child in ipairs(self.children) do local c=child:Clone(); for k,v in pairs(child.attributes) do c:SetAttribute(k,v) end; c.Parent=copy end; return copy end
local function add(parent,class,name) local item=object(class); item.Name=name; item.Parent=parent; return item end
local function setup()
	local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local gui=add(frames,"LocalScript","GuiAnimator"); local modules=add(gui,"Folder","UnitsSystem")
	local controller=add(modules,"ModuleScript","TraitsController"); local icons=add(modules,"ModuleScript","TraitIcons"); local unrelated=add(modules,"ModuleScript","Other")
	local traits=add(frames,"Frame","Traits"); local list=add(traits,"Frame","TraitChangeFrame"); local adept=add(list,"Frame","Adept"); local sourceIcon=add(adept,"ImageLabel","TraitIcon"); local source=add(sourceIcon,"UIGradient","UIGradient"); source.Color="authored-yellow"
	local remnant=add(traits,"Frame","Remnant"); local frame=add(remnant,"Frame","Frame"); local shard=add(frame,"ImageLabel","Shard"); local glow=add(frame,"ImageLabel","Glow"); local glowGradient=add(glow,"UIGradient","Common"); glowGradient.Color="preserve glow"
	local stroke=add(frame,"UIStroke","UIStroke"); local strokeGradient=add(stroke,"UIGradient","Common"); strokeGradient.Color="preserve stroke"
	local previewButton=add(traits,"Frame","UnitFrame"); local previewCard=add(previewButton,"Frame","Frameunit"); local previewIcon=add(previewCard,"ImageLabel","TraitIcon")
	local units=add(frames,"Frame","Units"); local info=add(units,"Frame","Info"); local infoIcon=add(info,"ImageLabel","TraitIcon"); local holder=add(units,"Frame","Holder"); local scroll=add(holder,"ScrollingFrame","ScrollingFrame")
	local template=add(scroll,"Frame","Unit"); local templateIcon=add(template,"ImageLabel","TraitIcon")
	local existing=add(scroll,"Frame","InventoryUnit1"); existing:SetAttribute("LobbyPreparedUI",true); existing:SetAttribute("LobbyGeneratedUnit",true)
	local hud=add(starter,"ScreenGui","Hud"); local towers=add(hud,"Frame","Towers"); local main=add(towers,"Frame","Main"); local hotbarIcons={}
	for index=1,5 do local slot=add(main,"Frame","Loadout"..index); local card=add(slot,"Frame","Unit"); table.insert(hotbarIcons,add(card,"ImageLabel","TraitIcon")) end
	local history=0
	local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() history+=1 end}})[name] end}}, {__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
	return fn,controller,icons,unrelated,shard,templateIcon,infoIcon,previewIcon,hotbarIcons,existing,source,glowGradient,strokeGradient
end
local fn,controller,icons,unrelated,shard,template,info,preview,hotbar,existing,source,glow,stroke=setup()
fn()
for _,icon in ipairs({shard,template,info,preview,hotbar[1],hotbar[5]}) do local gradient=assert(icon:FindFirstChild("TraitIconGradient")); assert(gradient.Color=="authored-yellow" and gradient:GetAttribute("LobbyPreparedUI") and not gradient.Enabled) end
assert(existing:FindFirstChild("TraitIcon"):FindFirstChild("TraitIconGradient"))
assert(source.Color=="authored-yellow" and glow.Color=="preserve glow" and stroke.Color=="preserve stroke" and unrelated.Source=="original")
assert(controller.Source:find("TraitIcons.ApplyGradient",1,true) and icons.Source:find("LobbyTraitGradientOriginalEnabled",1,true))
local saved=shard:FindFirstChild("TraitIconGradient"); fn(); assert(shard:FindFirstChild("TraitIconGradient")==saved)
local bad,bc,bi,_,bs,_,_,_,bh=setup(); bh[5].Parent=nil
assert(not pcall(bad) and bc.Source=="original" and bi.Source=="original" and not bs:FindFirstChild("TraitIconGradient"))
local collide,cc,ci,_,cs=setup(); add(cs,"Frame","TraitIconGradient")
assert(not pcall(collide) and cc.Source=="original" and ci.Source=="original")
print("Trait icon patch copies authored gradients to existing icons, preserves frame gradients, and validates first")
