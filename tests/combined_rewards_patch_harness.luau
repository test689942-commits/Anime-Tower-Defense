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
    local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local coordinator=add(frames,"LocalScript","GuiAnimator"); local modules=add(coordinator,"Folder","UnitsSystem"); local controller=add(modules,"ModuleScript","RewardsController")
    local rewards=add(starter,"ScreenGui","Rewards"); local holder=add(rewards,"Frame","Holder"); local ui=add(holder,"Frame","UI"); local section=add(ui,"Frame","RecievedRewardsSection"); local list=add(section,"Frame","RewardsList")
    local cards={}; for i=1,12 do local card=add(list,"Frame","LobbyReceivedSlot"..i); card:SetAttribute("LobbyPreparedUI",true); card.Archivable=true; table.insert(cards,card) end
    local overlay=add(cards[1],"Frame","SellSelectionOverlay"); local icon=add(overlay,"ImageLabel","SelectedIcon"); icon.Size="user changed size"; add(icon,"UIScale","SellIconScale"); add(cards[1],"UIScale","RewardsRevealScale")
    local authored=add(list,"Frame","RecievedReward1"); local possible=add(ui,"Frame","PossibleRewardsSection"); local possibleList=add(possible,"Frame","PossibleRewards"); local possibleAuthored=add(possibleList,"Frame","AuthoredCard"); local possibleSlots={}
    for i=1,7 do local card=add(possibleList,"Frame","LobbyPossibleSlot"..i); card:SetAttribute("LobbyPreparedUI",true); table.insert(possibleSlots,card) end
    local history=0
    local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() history+=1 end}})[name] end},Instance={new=object}}, {__index=getfenv()})
    local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
    return fn,modules,controller,cards,icon,authored,possible,possibleAuthored,possibleSlots,function() return history end
end
local fn,modules,controller,cards,icon,authored,possible,possibleAuthored,possibleSlots,history=setup(); fn()
assert(cards[1].Parent and not cards[1].Visible and icon.Size=="user changed size" and authored.Parent and not possible.Visible and possibleAuthored.Parent)
for i=2,12 do assert(not cards[i].Parent) end
for _,card in ipairs(possibleSlots) do assert(not card.Parent) end
local helper=assert(modules:FindFirstChild("RewardCards")); assert(helper:GetAttribute("LobbyPreparedUI") and helper.Source:find("LobbyGeneratedReward",1,true) and controller.Source:find("makeCards(results)",1,true) and not controller.Source:find("PossibleRewardsSection",1,true))
fn(); assert(modules:FindFirstChild("RewardCards")==helper and history()==4 and icon.Size=="user changed size")
local bad,_,badController,badCards,_,_,badPossible=setup(); badCards[12]:SetAttribute("LobbyPreparedUI",false); assert(not pcall(bad) and badController.Source=="original" and badCards[2].Parent and badPossible.Visible)
local missing,_,missingController,missingCards,_,_,missingPossible=setup(); missingCards[1]:FindFirstChild("RewardsRevealScale"):Destroy(); assert(not pcall(missing) and missingController.Source=="original" and missingCards[2].Parent and missingPossible.Visible)
local collision,collisionModules,collisionController,collisionCards=setup(); add(collisionModules,"ModuleScript","RewardCards"); assert(not pcall(collision) and collisionController.Source=="original" and collisionCards[2].Parent)
local absent,absentModules,absentController,_,_,_,absentPossible=setup(); absentPossible:Destroy(); absent(); assert(absentModules:FindFirstChild("RewardCards") and absentController.Source:find("makeCards(results)",1,true))
print("Combined patch clones received rewards and removes possible rewards while preserving authored UI and icon size")
