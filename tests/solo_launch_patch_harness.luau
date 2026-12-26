local methods={}
local function object(class,name,parent)
	local props={ClassName=class,Name=name,children={},Source="original",Parent=parent}
	local node=setmetatable({}, {__index=function(_,key) return methods[key] or props[key] end,__newindex=function(_,key,value) props[key]=value end})
	if parent then table.insert(parent.children,node) end
	return node
end
function methods:IsA(kind) return kind=="Instance" or self.ClassName==kind or (kind=="GuiObject" and (self.ClassName=="Frame" or self.ClassName=="ImageButton" or self.ClassName=="TextLabel")) or (kind=="GuiButton" and self.ClassName=="ImageButton") end
function methods:FindFirstChild(name) for _,child in ipairs(self.children) do if child.Name==name and child.Parent==self then return child end end end
function methods:FindFirstChildWhichIsA(kind,recursive) for _,child in ipairs(self.children) do if child:IsA(kind) then return child end; if recursive then local result=child:FindFirstChildWhichIsA(kind,true); if result then return result end end end end
function methods:GetFullName() return self.Name end
local function setup()
	local starter=object("StarterGui","StarterGui"); local frames=object("ScreenGui","Frames",starter); local animator=object("LocalScript","GuiAnimator",frames)
	local controller=object("ModuleScript","PartyController",animator); local untouched=object("ModuleScript","Notifications",animator)
	local teleport=object("Folder","Teleport",animator); object("ModuleScript","LoadingScreen",teleport)
	local party=object("Frame","Party",frames); local play=object("Frame","Play",party); object("ImageButton","ImageButton",play)
	local loading=object("ScreenGui","loading screen",starter); local frame=object("Frame","Frame",loading); local bar=object("Frame","loadingbar",frame)
	for _,name in ipairs({"BackBar","FrontBar","loadingBar"}) do object("Frame",name,bar) end
	object("TextLabel","Tips",frame); object("Frame","MouseIcon",frame); object("Folder","BackGrounds",frame); local images=object("Folder","ImageBackgrounds",frame)
	local server=object("ServerScriptService","ServerScriptService"); local partyServer=object("Script","LobbyPartyServer",server)
	local config=object("ModuleScript","PartyConfig",partyServer); local selection=object("ModuleScript","PartySelection",partyServer)
	local history=0; local run={IsRunning=function() return false end}; local game={PlaceId=110906534535723}
	local services={StarterGui=starter,ServerScriptService=server,RunService=run,ChangeHistoryService={SetWaypoint=function() history+=1 end}}
	function game:GetService(name) return assert(services[name],name) end
	local env=setmetatable({game=game},{__index=getfenv()}); local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
	return fn,partyServer,config,selection,controller,untouched,images,run,game,function() return history end
end
local fn,server,config,selection,controller,untouched,_,_,_,history=setup(); fn()
assert(server.Source:find("TeleportAsync",1,true) and config.Source:find("87309381238658",1,true) and selection.Source:find("LaunchAvailable",1,true) and controller.Source:find("LoadingScreen",1,true) and untouched.Source=="original" and history()==2)
local missing,server2,config2,selection2,controller2,_,images=setup(); images.Parent=nil
assert(not pcall(missing) and server2.Source=="original" and config2.Source=="original" and selection2.Source=="original" and controller2.Source=="original")
local running,server3,_,_,_,_,_,run=setup(); run.IsRunning=function() return true end
assert(not pcall(running) and server3.Source=="original")
local wrong,server4,_,_,_,_,_,_,game=setup(); game.PlaceId=87309381238658
assert(not pcall(wrong) and server4.Source=="original")
print("Solo launch installer validates lobby place and UI before replacing four scripts")
