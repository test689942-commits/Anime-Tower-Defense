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
    local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local coordinator=add(frames,"LocalScript","GuiAnimator"); local modules=add(coordinator,"Folder","UnitsSystem"); local controller=add(modules,"ModuleScript","RewardsController"); local helper=add(modules,"ModuleScript","RewardCards"); helper:SetAttribute("LobbyPreparedUI",true)
    local rewards=add(starter,"ScreenGui","Rewards"); local holder=add(rewards,"Frame","Holder"); local ui=add(holder,"Frame","UI"); local received=add(ui,"Frame","RecievedRewardsSection"); local list=add(received,"Frame","RewardsList"); local template=add(list,"Frame","LobbyReceivedSlot1"); template.Archivable=true; local icon=add(template,"ImageLabel","SelectedIcon"); icon.Size="user set size"
    local possible=add(ui,"Frame","PossibleRewardsSection"); local possibleList=add(possible,"Frame","PossibleRewards"); local authored=add(possibleList,"Frame","AuthoredCard"); local custom=add(possibleList,"Frame","LobbyPossibleSlot9"); local slots={}
    for i=1,7 do local card=add(possibleList,"Frame","LobbyPossibleSlot"..i); card:SetAttribute("LobbyPreparedUI",true); table.insert(slots,card) end
    local history=0
    local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() history+=1 end}})[name] end}}, {__index=getfenv()})
    local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
    return fn,controller,helper,template,icon,possible,authored,custom,slots,function() return history end
end
local fn,controller,helper,template,icon,possible,authored,custom,slots,history=setup(); fn()
assert(not possible.Visible and authored.Parent and custom.Parent and template.Parent and icon.Size=="user set size" and helper.Source=="original")
for _,card in ipairs(slots) do assert(not card.Parent) end
assert(controller.Source:find("makeCards(results)",1,true) and not controller.Source:find("PossibleRewardsSection",1,true))
fn(); assert(history()==4 and icon.Size=="user set size")
local missing,mc,mh,mt,_,mp,_,_,ms=setup(); mh:Destroy(); assert(not pcall(missing) and mc.Source=="original" and mp.Visible and ms[1].Parent and mt.Parent)
local absent,ac,_,_,_,ap=setup(); ap:Destroy(); absent(); assert(ac.Source:find("makeCards(results)",1,true))
print("Possible Rewards patch hides authored section, removes owned slots, preserves received rewards and icon size")
