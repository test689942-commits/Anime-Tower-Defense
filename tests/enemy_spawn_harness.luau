local activeEnemies={}
local created
local function template(kind)
	return {Clone=function()
		local humanoid={Health=100,MaxHealth=100}
		local root={Name=kind == "whale" and "RootPart" or "HumanoidRootPart"}
		function root:IsA(class) return class == "BasePart" end
		local model={attrs={},Name="Enemie",humanoid=humanoid,root=root,templateKind=kind}
		function model:WaitForChild(name) assert(name==root.Name); return root end
		function model:FindFirstChild(name) return name == root.Name and root or nil end
		function model:FindFirstChildOfClass(name) assert(name=="Humanoid"); return humanoid end
		function model:SetAttribute(name,value) self.attrs[name]=value end
		setmetatable(model,{__newindex=function(self,key,value)
			if key=="Parent" then
				assert(value==activeEnemies and self.attrs.MatchEnemyHealth==humanoid.MaxHealth and humanoid.Health==humanoid.MaxHealth)
			end
			rawset(self,key,value)
		end})
		created=model;return model
	end}
end
local env=setmetatable({bossTemplate=template("boss"),swarmTemplate=template("normal"),angelTemplate=template("angel"),whaleTemplate=template("whale"),AIR_HEIGHT=2,routes={{}},route={},activeEnemies=activeEnemies,
getRootHeight=function() return 2 end,prepareEnemy=function() end,
workspace={GetServerTimeNow=function() return 25 end},MatchClock={Now=function() return 25 end},EnemyRoute={GetOffsetCFrame=function() return {} end},
BOSS={Speed=2.75,WalkAnimation=""},SWARM={WalkAnimation="walk"},Enum={ModelStreamingMode={Persistent="Persistent"}}},{__index=getfenv()})
local chunk=assert(loadstring(BOSS..'\n'..SWARM..'\nreturn spawnBoss,spawnSwarmEnemy'));setfenv(chunk,env)
local boss,swarm=chunk()
local swift=swarm(1,0,0,{Name="Swift Ghoul",Speed=5.5},320)
assert(swift.Name=="Swift Ghoul" and swift.attrs.Speed==5.5 and swift.attrs.MatchEnemyHealth==320)
assert(swift.attrs.EnemyType=="Ground" and swift.attrs.RootHeight==2 and swift.attrs.EnemyAnimationGroup=="Normal")
local fly=swarm(1,0,0,{Name="Angel Fly",Speed=4.5,IsAir=true},250)
assert(fly.attrs.EnemyType=="Air" and fly.attrs.RootHeight==4 and fly.attrs.EnemyAnimationGroup=="Air" and fly.humanoid.Health==250)
local queen=boss(5360);assert(queen.attrs.MatchEnemyHealth==5360 and queen.humanoid.Health==5360 and queen.attrs.EnemyType=="Ground" and queen.attrs.EnemyAnimationGroup=="Boss")

local whale=swarm(1,0,0,{Name="Island Whale",Speed=3,IsAir=true,AnimationGroup="Mini Bosses"},2208)
assert(whale.templateKind=="whale" and whale.Name=="Island Whale" and whale.root.Name == "HumanoidRootPart")
assert(whale.attrs.EnemyType=="Air" and whale.attrs.RootHeight==4 and whale.attrs.EnemyAnimationGroup=="Mini Bosses")
assert(whale.humanoid.Health==2208 and whale.attrs.MatchEnemyHealth==2208 and whale.attrs.Speed==3)
