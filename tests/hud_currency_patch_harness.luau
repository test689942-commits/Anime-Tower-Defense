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
	local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local controller=add(frames,"LocalScript","GuiAnimator"); local listModule=add(controller,"ModuleScript","PlayerListCurrency"); local other=add(controller,"ModuleScript","Other"); other.Source="my code"
	local hud=add(starter,"ScreenGui","Hud"); local towers=add(hud,"Frame","Towers"); local currency=add(towers,"Frame","Currency")
	local labels={}; for _,name in ipairs({"Gems","Gold","Traits"}) do local item=add(currency,"Frame",name); labels[name]=add(item,"TextLabel","Text"); labels[name].Text="authored" end
	local playerList=add(starter,"ScreenGui","PlayerList"); local templates=add(playerList,"Folder","Templates"); local template=add(templates,"Frame","PlayerRowTemplate"); local canvas=add(template,"CanvasGroup","RowCanvas"); local button=add(canvas,"ImageButton","RowButton"); local content=add(button,"Frame","Content")
	add(content,"Frame","NameSection"); add(content,"TextLabel","LevelLabel"); add(content,"Frame","PlaytimeGroup"); local oldGems=add(content,"TextLabel","LobbyGems"); local oldCoins=add(content,"TextLabel","LobbyCoins"); local custom=add(content,"TextLabel","CustomLabel")
	local top=add(playerList,"Frame","TopRightContainer"); local main=add(top,"Frame","MainPanel"); local headerCanvas=add(main,"CanvasGroup","HeaderCanvas"); local header=add(headerCanvas,"Frame","HeaderBar")
	for _,name in ipairs({"PeopleHeader","LevelHeader","PlaytimeHeader","GemsHeader","CoinsHeader"}) do add(header,"TextLabel",name) end
	local serverService=object("ServerScriptService"); local server=add(serverService,"Script","LobbyUnitServer"); local config=add(server,"ModuleScript","Config"); config.Source="my config"
	local history=0
	local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,ServerScriptService=serverService,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() history+=1 end}})[name] end},Instance={new=object}}, {__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
	return fn,controller,listModule,server,config,other,labels,content,header,oldGems,oldCoins,custom,function() return history end
end
local fn,controller,list,server,config,other,labels,content,header,oldGems,oldCoins,custom,history=setup()
fn(); local hudModule=assert(controller:FindFirstChild("HudCurrency"))
assert(hudModule:GetAttribute("LobbyPreparedUI") and hudModule.Source:find("LobbyTraitTokens",1,true))
assert(controller.Source:find("HudCurrency",1,true) and list.Source:find("People",1,true) and server.Source:find("LobbyTraitTokens",1,true))
assert(not oldGems.Parent and not oldCoins.Parent and not header:FindFirstChild("GemsHeader").Visible and not header:FindFirstChild("CoinsHeader").Visible)
assert(labels.Gold.Text=="authored" and custom.Parent==content and other.Source=="my code" and config.Source=="my config")
fn(); assert(controller:FindFirstChild("HudCurrency")==hudModule and history()==4)
local bad,bc,bl,bs,_,_,badLabels,badContent=setup(); badLabels.Gold.Parent=nil
assert(not pcall(bad) and bc.Source=="original" and bl.Source=="original" and bs.Source=="original" and badContent:FindFirstChild("LobbyGems"))
local collision,cc,cl,cs=setup(); add(cc,"ModuleScript","HudCurrency")
assert(not pcall(collision) and cc.Source=="original" and cl.Source=="original" and cs.Source=="original")
print("HUD currency patch preserves authored UI, removes old labels, and validates before changes")
