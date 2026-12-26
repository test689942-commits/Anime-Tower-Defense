local function event()
	local listeners={}
	return {Connect=function(_,fn) table.insert(listeners,fn); return {Disconnect=function() end} end, Fire=function(_,...) for _,fn in ipairs(listeners) do fn(...) end end}
end
local methods={}
local function object(class,name,parent)
	local props={ClassName=class,Name=name,children={},attributes={},Text=name,Visible=true,Parent=parent,Activated=event(),InputBegan=event()}
	local obj=setmetatable({}, {__index=function(_,key) return methods[key] or props[key] end,__newindex=function(_,key,value) props[key]=value end})
	if parent then table.insert(parent.children,obj) end
	return obj
end
function methods:IsA(kind) return self.ClassName==kind or (kind=="GuiObject" and (self.ClassName=="Frame" or self.ClassName=="TextLabel" or self.ClassName=="ImageButton")) or (kind=="GuiButton" and self.ClassName=="ImageButton") end
function methods:FindFirstChild(name) for _,child in ipairs(self.children) do if child.Name==name then return child end end end
function methods:WaitForChild(name) return assert(self:FindFirstChild(name),name) end
function methods:FindFirstChildWhichIsA(class,recursive) for _,child in ipairs(self.children) do if child:IsA(class) then return child end; if recursive then local result=child:FindFirstChildWhichIsA(class,true); if result then return result end end end end
function methods:SetAttribute(key,value) self.attributes[key]=value end
local frames=object("ScreenGui","Frames")
local party=object("Frame","Party",frames)
local modes=object("Frame","Modes",party); local chapters=object("Frame","Chapters",party); local details=object("Frame","Details",party)
local difficulty=object("Frame","Difficulty",details); local rewards=object("Frame","Rewards",details)
local controls={}
for _,entry in ipairs({{modes,"StoryMode"},{modes,"InfiniteMode"},{chapters,"Chapter1"},{chapters,"Chapter2"},{chapters,"Chapter3"},{difficulty,"Normal"},{difficulty,"Hard"},{difficulty,"Expert"}}) do
	local node=object("ImageButton",entry[2],entry[1]); object("TextLabel","Text",node); controls[entry[2]]=node
end
object("TextLabel","Coins",rewards); object("TextLabel","XP",rewards)
local playFrame=object("Frame","Play",party); local play=object("ImageButton","ImageButton",playFrame)
local exit=object("Frame","Exit",party); object("ImageButton","ImageButton",exit)
local parent=object("LocalScript","GuiAnimator"); object("ModuleScript","Notifications",parent); local teleportFolder=object("Folder","Teleport",parent); object("ModuleScript","LoadingScreen",teleportFolder)
local selection={Mode="Story",Map="Chapter1",Difficulty="Normal",Preview={Coins=100,Gems=10,TraitTokens=0},LaunchAvailable=true}
local remote=object("RemoteFunction","LobbyPartyRequest")
local starts=0; local nextResult={Ok=true}
function methods:InvokeServer(action,arg)
	if action=="Get" then return {Ok=true,Selection=selection} end
	if action=="Select" then
		selection={Mode=arg.Mode,Map=arg.Map,Difficulty=arg.Difficulty,Preview={Coins=100,Gems=10,TraitTokens=0},LaunchAvailable=arg.Mode=="Story" and arg.Map=="Chapter1" and arg.Difficulty=="Normal"}
		return {Ok=true,Selection=selection}
	end
	assert(action=="Start"); starts+=1; return nextResult
end
local storage={WaitForChild=function(_,name) assert(name=="LobbyPartyRequest"); return remote end}
local localPlayer={}; local initFailed=event(); local messages={}; local shown,closed=0,0; local delayed={}
local notifications={Show=function(_,message) table.insert(messages,message or _) end}
local loading={Show=function(name) assert(name=="Play"); shown+=1; return function() closed+=1 end end}
local env=setmetatable({game={GetService=function(_,name) if name=="Players" then return {LocalPlayer=localPlayer} elseif name=="TeleportService" then return {TeleportInitFailed=initFailed} else return storage end end},script={Parent=parent},require=function(module) if module.Name=="Notifications" then return notifications else return loading end end,task={spawn=function(fn,...) fn(...) end,wait=function() end,delay=function(seconds,fn) assert(seconds==20); table.insert(delayed,fn) end},warn=function(message) error(message) end},{__index=getfenv()})
local chunk=assert(loadstring(SOURCE)); setfenv(chunk,env); chunk().Start(frames,{Hide=function() end})
controls.Chapter2.Activated:Fire(); play.Activated:Fire(); assert(starts==0 and messages[#messages]:find("Only Chapter 1"))
controls.Chapter1.Activated:Fire(); nextResult={Ok=false,Error="offline"}; play.Activated:Fire(); assert(starts==1 and shown==1 and closed==1 and messages[#messages]=="offline")
nextResult={Ok=true,LaunchId="launch-2"}; play.Activated:Fire(); play.Activated:Fire(); controls.Chapter2.Activated:Fire(); assert(starts==2 and shown==2 and closed==1 and selection.Map=="Chapter1")
local staleOptions={GetTeleportData=function() return {LaunchId="old"} end}
initFailed:Fire(localPlayer,nil,nil,87309381238658,staleOptions); assert(closed==1)
initFailed:Fire(localPlayer,nil,nil,123); assert(closed==1)
initFailed:Fire(localPlayer,nil,nil,87309381238658); assert(closed==2 and messages[#messages]:find("Could not start"))
delayed[2](); assert(closed==2)
play.Activated:Fire(); assert(starts==3); delayed[3](); assert(closed==3 and messages[#messages]:find("timed out"))
print("Party Play handles nested button, loading screen, unsupported selection, failure and timeout")
