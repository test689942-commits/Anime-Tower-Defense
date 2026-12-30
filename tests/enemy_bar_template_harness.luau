local clones={}
local template={Clone=function()
	local clone={Name="enemyBar",IsA=function(_,class) return class=="BillboardGui" end}
	table.insert(clones,clone);return clone
end}
local function enemy()
	local old={destroyed=false,Destroy=function(self) self.destroyed=true end}
	local head={IsA=function(_,class) return class=="BasePart" end,FindFirstChild=function(_,name) assert(name=="enemyBar");return old end}
	local model={GetDescendants=function() return {} end,FindFirstChildOfClass=function() return nil end,FindFirstChild=function(_,name) assert(name=="Head");return head end}
	return model,head,old
end
local env=setmetatable({enemyBarTemplate=template},{__index=getfenv()})
local run=assert(loadstring(PREPARE.."\nreturn prepareEnemy"));setfenv(run,env);local prepare=run()
local first,head1,old1=enemy(); local second,head2,old2=enemy()
prepare(first); prepare(second)
assert(old1.destroyed and old2.destroyed and #clones==2 and clones[1]~=clones[2])
assert(clones[1].Parent==head1 and clones[1].Adornee==head1 and clones[2].Parent==head2 and clones[2].Adornee==head2)

local root={IsA=function(_,class) return class=="BasePart" end,FindFirstChild=function() return nil end}
local whale={Name="Island Whale",GetDescendants=function() return {} end,FindFirstChildOfClass=function() return nil end,
	FindFirstChild=function(_,name) if name=="HumanoidRootPart" then return root end end}
prepare(whale)
assert(#clones==3 and clones[3].Parent==root and clones[3].Adornee==root)
