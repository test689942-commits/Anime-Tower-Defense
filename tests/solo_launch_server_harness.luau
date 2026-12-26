local function event()
	local listeners={}
	return {Connect=function(_,fn) table.insert(listeners,fn); return {Disconnect=function() end} end,Fire=function(_,...) for _,fn in ipairs(listeners) do fn(...) end end}
end
local function setup(studio,place)
	local clock=0
	local players={PlayerRemoving=event()}
	local storage={children={}}
	function storage:FindFirstChild(name) return self.children[name] end
	local teleport={TeleportInitFailed=event(),calls={},fails=false}
	function teleport:TeleportAsync(id,people,options)
		if self.fails then error("offline") end
		table.insert(self.calls,{Id=id,People=people,Options=options})
	end
	local nextId=0
	local services={Players=players,ReplicatedStorage=storage,TeleportService=teleport,RunService={IsStudio=function() return studio end},HttpService={GenerateGUID=function() nextId+=1; return tostring(nextId) end}}
	local config=assert(loadstring(CONFIG))()
	local selection=assert(loadstring(SELECTION))()
	local modules={PartyConfig={Name="PartyConfig"},PartySelection={Name="PartySelection"}}
	local script={WaitForChild=function(_,name) return assert(modules[name]) end}
	local delayed={}
	local env=setmetatable({game={PlaceId=place or config.LobbyPlaceId,GetService=function(_,name) return assert(services[name],name) end},script=script,require=function(mod) if mod.Name=="PartyConfig" then return config else return selection end end,os={clock=function() return clock end},task={delay=function(_,fn) table.insert(delayed,fn) end},Instance={new=function(kind)
		if kind=="TeleportOptions" then
			return {SetTeleportData=function(self,data) self.Data=data end}
		end
		assert(kind=="RemoteFunction")
		local props={ClassName=kind,attributes={}}
		return setmetatable({}, {__index=function(_,key) if key=="IsA" then return function(_,name) return name==kind end elseif key=="SetAttribute" then return function(_,name,value) props.attributes[name]=value end elseif key=="GetAttribute" then return function(_,name) return props.attributes[name] end end; return props[key] end,__newindex=function(_,key,value) props[key]=value; if key=="Parent" then value.children[props.Name]=storage:FindFirstChild(props.Name) or nil end end})
	end}}, {__index=getfenv()})
	local remote
	env.Instance.new=function(kind)
		if kind=="TeleportOptions" then return {SetTeleportData=function(self,data) self.Data=data end,GetTeleportData=function(self) return self.Data end} end
		assert(kind=="RemoteFunction")
		remote={ClassName=kind,attributes={}}
		function remote:IsA(name) return name==self.ClassName end
		function remote:SetAttribute(name,value) self.attributes[name]=value end
		function remote:GetAttribute(name) return self.attributes[name] end
		return remote
	end
	local fn=assert(loadstring(SERVER)); setfenv(fn,env); fn()
	local player={Name="Player"}; local other={Name="Other"}
	local function call(who,action,arg,step) clock+=step or 0.25; return remote.OnServerInvoke(who,action,arg) end
	return {call=call,player=player,other=other,teleport=teleport,players=players,delayed=delayed,config=config}
end
local x=setup(false); local call,p=x.call,x.player
local initial=call(p,"Get"); assert(initial.Ok and initial.Selection.LaunchAvailable and initial.Selection.PreviewOnly)
assert(not call(p,"Select",{Mode="bogus",Map="Chapter1",Difficulty="Normal"}).Ok)
local second=call(p,"Select",{Mode="Story",Map="Chapter2",Difficulty="Normal"}); assert(second.Ok and not second.Selection.LaunchAvailable)
assert(not call(p,"Start",{Map="Chapter1"}).Ok and #x.teleport.calls==0)
assert(call(p,"Select",{Mode="Infinite",Map="Chapter1",Difficulty="Normal"}).Ok)
assert(not call(p,"Start").Ok)
assert(call(p,"Select",{Mode="Story",Map="Chapter1",Difficulty="Hard"}).Ok)
assert(not call(p,"Start").Ok)
assert(call(p,"Select",{Mode="Story",Map="Chapter1",Difficulty="Normal"}).Ok)
assert(call(p,"Start",{Map="Chapter3",Mode="Infinite"}).Ok)
local callData=x.teleport.calls[1]
assert(callData.Id==87309381238658 and #callData.People==1 and callData.People[1]==p and callData.Options.ShouldReserveServer)
assert(callData.Options.Data.Map=="Chapter1" and callData.Options.Data.Mode=="Story" and callData.Options.Data.Difficulty=="Normal")
assert(not call(p,"Start").Ok and #x.teleport.calls==1)
assert(call(x.other,"Start").Ok and #x.teleport.calls==2)
x.teleport.TeleportInitFailed:Fire(p,nil,nil,x.config.GamePlaceId,callData.Options)
x.teleport.fails=true; assert(not call(p,"Start").Ok)
x.teleport.fails=false; assert(call(p,"Start").Ok)
x.teleport.TeleportInitFailed:Fire(p,nil,nil,x.config.GamePlaceId,callData.Options)
assert(not call(p,"Start").Ok)
x.players.PlayerRemoving:Fire(p); assert(call(p,"Start").Ok)
local studio=setup(true); assert(not studio.call(studio.player,"Start").Ok and #studio.teleport.calls==0)
local wrong=setup(false,123); assert(not wrong.call(wrong.player,"Start").Ok and #wrong.teleport.calls==0)
print("Solo launch validates selection and place, reserves one-player servers, handles failures and rejects unsupported modes")
