local jobs, now, active = {}, 0, {}
local resumeThread
local function signal()
	local listeners, waiters = {}, {}
	return {
		Connect = function(_, fn) table.insert(listeners, fn) end,
		Wait = function() return coroutine.yield("signal") end,
		Fire = function(_, ...)
			local waiting = waiters
			waiters = {}
			for _, fn in ipairs(listeners) do fn(...) end
			for _, thread in ipairs(waiting) do resumeThread(thread, ...) end
		end,
		AddWaiter = function(_, thread) table.insert(waiters, thread) end,
	}
end
resumeThread = function(thread, ...)
	local ok, value, event = coroutine.resume(thread, ...)
	assert(ok, value)
	if coroutine.status(thread) ~= "dead" then
		if value == "signal" then event:AddWaiter(thread)
		else table.insert(jobs, { thread, now + (value or 0) }) end
	end
end
local task = {}
function task.spawn(fn, ...) resumeThread(coroutine.create(fn), ...) end
function task.wait(seconds) return coroutine.yield(seconds or 0) end
function task.delay(seconds, fn) table.insert(jobs, {coroutine.create(fn), now + seconds}) end
local function bindable()
	local signalObject=signal()
	local wrapper={}
	function wrapper:Wait() return coroutine.yield("signal", signalObject) end
	return {Event=wrapper, Fire=function(_, ...) signalObject:Fire(...) end}
end
local function advance(seconds, kill)
	for _ = 1, math.floor(seconds * 4 + 0.5) do
		now += 0.25
		if kill then
			for _, model in ipairs(active) do if model.Parent then model:Destroy() end end
		end
		RunService.Heartbeat:Fire()
		local previous = jobs; jobs = {}
		for _, item in ipairs(previous) do
			if item[2] <= now then resumeThread(item[1]) else table.insert(jobs, item) end
		end
	end
end
local attributes = {}
local ReplicatedStorage = { SetAttribute = function(_, k,v) attributes[k] = v end, GetAttribute=function(_,k) return attributes[k] end, FindFirstChild = function(_,name) if name=="PathVisualizer" then return {} end end }
local Players = {PlayerRemoving=signal()}
local currentPlayer
function Players:GetPlayers() return currentPlayer and { currentPlayer } or {} end
RunService = { Heartbeat = signal(), IsStudio = function() return true end }
local workspace = { GetServerTimeNow = function() return now end }
local activeEnemies = {}
function activeEnemies:GetChildren() return active end
local adminHandlers = {}
local MatchAdmin = { Register = function(name, callback) adminHandlers[name] = callback end }
local distance = (SCENARIO=="timeout" or SCENARIO=="immediate" or SCENARIO=="retry") and 10000 or 20
local routes = { {Length=distance}, {Length=distance}, {Length=distance} }
local rng = { NextInteger = function(_, low) return low end, NextNumber = function() return 0 end }
local ended
local retryHandler, resetCount
resetCount = 0
local MatchResult = { Finish = function(outcome) ended=outcome end, RegisterRetry = function(callback) retryHandler=callback end }
local reset = { IsA = function(_, class) return class == "BindableFunction" end, GetAttribute = function() return true end,
	Invoke = function() resetCount += 1; return true end }
local ServerScriptService = { FindFirstChild = function(_, name)
	assert(name == "GameTowers")
	return { FindFirstChild = function(_, child) assert(child == "ResetMatch"); return reset end }
end }
local function makeEnemy()
	local obj={Parent=activeEnemies, AncestryChanged=signal(), attrs={Speed=4, StartTime=now, RootHeight=2}}
	function obj:GetAttribute(k) return self.attrs[k] end
	function obj:FindFirstChildOfClass() return {Health=100} end
	function obj:FindFirstChild() return {} end
	function obj:Destroy() if self.Parent then self.Parent=nil; self.AncestryChanged:Fire(self,nil) end end
	table.insert(active,obj)
	return obj
end
local calls, bossCalls = {}, {}
local spawnSwarmEnemy = function(path, lateral, offset, variant, health)
	table.insert(calls, { Wave=attributes.Wave, Path=path, Variant=variant.Name, Health=health, Time=now, IsAir=variant.IsAir, AnimationGroup=variant.AnimationGroup })
	return makeEnemy()
end
local spawnBoss = function(health)
	table.insert(bossCalls, { Wave=attributes.Wave, Health=health })
	return makeEnemy()
end
local EnemyRoute = {GetOffsetCFrame=function() return {} end}
local SWARM_WIDTH, DISTANCE_VARIATION, activeBoss = 1, 1, nil
local start, speedRemote, portalRemote
local remoteCount = 0
local Instance={new=function(class)
	if class=="BindableEvent" then return bindable() end
	assert(class=="RemoteEvent"); local value={OnServerEvent=signal(),attrs={}}
	function value:SetAttribute(k,v) self.attrs[k]=v end
	function value:GetAttribute(k) return self.attrs[k] end
	function value:IsA(c) return c=="RemoteEvent" end
	remoteCount += 1
	if remoteCount == 1 then portalRemote=value elseif remoteCount == 2 then start=value else speedRemote=value end
	return value
end}
local currentRate=0
local env=setmetatable({task=task,ReplicatedStorage=ReplicatedStorage,Players=Players,RunService=RunService,workspace=workspace,
MatchAdmin=MatchAdmin,ServerScriptService=ServerScriptService,activeEnemies=activeEnemies,routes=routes,rng=rng,MatchResult=MatchResult,MatchClock={Now=function() return now end,Wait=task.wait,Delay=task.delay,SetRate=function(rate) currentRate=rate end},spawnSwarmEnemy=spawnSwarmEnemy,spawnBoss=spawnBoss,
EnemyRoute=EnemyRoute,SWARM_WIDTH=SWARM_WIDTH,DISTANCE_VARIATION=DISTANCE_VARIATION,activeBoss=activeBoss,Instance=Instance},{__index=getfenv()})
local chunk=assert(loadstring(WAVES)); setfenv(chunk,env); chunk()
assert(attributes.MatchState=="Waiting" and attributes.BaseHealth==3 and attributes.Wave==0)
assert(currentRate==1)
local badPlayer={Parent={}}
speedRemote.OnServerEvent:Fire(badPlayer,3);speedRemote.OnServerEvent:Fire({Parent=Players},4)
assert(currentRate==1)
local player={Parent=Players,attrs={},GetAttribute=function(_,name) if name=="MatchDifficulty" then return SCENARIO=="hard" and "Hard" or SCENARIO=="extreme" and "Extreme" or "Normal" end end,SetAttribute=function(self,name,value) self.attrs[name]=value end}; currentPlayer=player; start.OnServerEvent:Fire(player); start.OnServerEvent:Fire(player)
assert(attributes.MatchState=="Playing" and attributes.WavesStarted)
now=1;speedRemote.OnServerEvent:Fire(player,3);assert(currentRate==3)
speedRemote.OnServerEvent:Fire(player,2);assert(currentRate==3)
now=1.25;speedRemote.OnServerEvent:Fire(player,2);assert(currentRate==2)
now=0
assert(#calls == 0 and attributes.Wave == 0)
portalRemote.OnServerEvent:Fire(player, 1)
assert(#calls == 0)
advance(2.25, false)
portalRemote.OnServerEvent:Fire({Parent=Players}, 1)
portalRemote.OnServerEvent:Fire(player, 99)
assert(#calls == 0 and attributes.Wave == 0)
portalRemote.OnServerEvent:Fire(player, 1)
assert(#calls == 1 and attributes.Wave == 1)
portalRemote.OnServerEvent:Fire(player, 1)
assert(#calls == 1)
if SCENARIO=="retry" then
	advance(1,false)
	assert(adminHandlers.SetBase(player, 0) and ended == "Defeat")
	local oldCount = #calls
	assert(retryHandler(player) == true and resetCount == 1)
	assert(attributes.MatchRound == 2 and attributes.MatchState == "Playing" and attributes.BaseHealth == 3 and attributes.Wave == 0)
	assert(attributes.MatchResultReady == false and player.attrs.MatchDamageDealt == 0 and player.attrs.MatchEnemiesKilled == 0)
	portalRemote.OnServerEvent:Fire(player, 1)
	portalRemote.OnServerEvent:Fire(player, 2)
	assert(#calls == oldCount)
	advance(2.25, false)
	portalRemote.OnServerEvent:Fire(player, 2)
	advance(10,false)
	assert(#calls - oldCount == 24 and attributes.Wave == 1)
	assert(retryHandler(player) == false)
	assert(adminHandlers.SetBase(player, 0))
	oldCount = #calls
	assert(retryHandler(player) == true and resetCount == 2 and attributes.MatchRound == 3)
	advance(2.25, false)
	portalRemote.OnServerEvent:Fire(player, 3)
	advance(10,false)
	assert(#calls - oldCount == 24 and attributes.Wave == 1)
elseif SCENARIO=="admin" then
	assert(adminHandlers.SetBase(player, 12)=="Base health set to 12." and attributes.BaseHealth==12)
	assert(string.find(adminHandlers.SetBase(player, -1), "whole number", 1, true))
	assert(string.find(adminHandlers.SpawnEnemy(player, "Runner", 2), "Spawned 2", 1, true))
	assert(calls[#calls].Variant == "Runner" and calls[#calls].Health == 60)
	assert(string.find(adminHandlers.SpawnEnemy(player, "Island Whale", 1), "Spawned 1", 1, true))
	assert(calls[#calls].Variant == "Island Whale" and calls[#calls].IsAir and calls[#calls].AnimationGroup == "Mini Bosses")
	assert(string.find(adminHandlers.SpawnEnemy(player, "fake", 1), "Choose Grunt", 1, true))
	assert(string.find(adminHandlers.SpawnEnemy(player, "Grunt", 100), "1 to 25", 1, true))
	assert(string.find(adminHandlers.ClearEnemies(), "Cleared", 1, true))
	assert(adminHandlers.SetBase(player, 0)=="Base health set to 0." and ended=="Defeat")
elseif SCENARIO=="hard" or SCENARIO=="extreme" then
	advance(500,true)
	local isHard=SCENARIO=="hard"
	assert(attributes.Wave==15 and ended=="Victory" and attributes.MatchDifficulty==(isHard and "Hard" or "Extreme"))
	assert(calls[1].Health==(isHard and 150 or 200))
	assert(#calls==(isHard and 1501 or 1801))
	assert(#bossCalls==1 and bossCalls[1].Health==(isHard and 8040 or 10720))
elseif SCENARIO=="win" then
	advance(450,true)
	assert(attributes.Wave==15 and attributes.MatchState=="Victory" and ended=="Victory" and attributes.BaseHealth==3)
	assert(calls[1].Health==100 and calls[1].Variant=="Grunt" and #calls==1201)
	assert(math.abs(calls[2].Time-calls[1].Time-0.25)<0.001)
	local swift, heavy, branch, laterHealth, air = false, false, false, false, false
	local whaleCount = 0
	for _, entry in ipairs(calls) do
		if entry.Variant=="Island Whale" then
			whaleCount += 1
			assert(entry.Wave == 8 and entry.Health == 2208 and entry.IsAir and entry.AnimationGroup == "Mini Bosses")
		end
		if entry.Variant=="Runner" and entry.Wave>=4 and entry.Health==82 then swift=true end
		if entry.Variant=="Brute" and entry.Wave>=8 and entry.Health==736 then heavy=true end
		if entry.Path==2 and entry.Time>=60 then branch=true end
		if entry.Variant=="Angel Fly" then assert(entry.Wave>=8); air=true end
		if entry.Wave==15 and entry.Variant=="Grunt" and entry.Health==268 then laterHealth=true end
	end
	assert(swift and heavy and branch and laterHealth and air and whaleCount == 1)
	assert(#bossCalls==1 and bossCalls[1].Wave==15 and bossCalls[1].Health==5360)
elseif SCENARIO=="immediate" then
	advance(6,false)
	assert(attributes.Wave==1 and #calls==24)
	for i=1,24 do active[i]:Destroy() end
	assert(attributes.Wave==2 and #calls==25)
elseif SCENARIO=="timeout" then
	advance(35.5,false); assert(attributes.Wave==1 and active[1].Parent)
	advance(0.25,false); assert(attributes.Wave==2 and active[1].Parent)
	advance(900,false); assert(attributes.Wave==15 and not ended)
	for _, model in ipairs(active) do model:Destroy() end
	assert(ended=="Victory")
else
	advance(20,false)
	assert(attributes.MatchState=="Defeat" and ended=="Defeat" and attributes.BaseHealth==0)
end
