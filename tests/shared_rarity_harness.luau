local function gradient(name,color)
	return {Name=name,Color=color,Transparency="alpha-"..name,Offset="offset-"..name,Rotation=15,Enabled=true,IsA=function(_,kind) return kind=="UIGradient" end,SetAttribute=function(self,key,value) self[key]=value end}
end
local shared=gradient("Rare","shared rare"); local library={FindFirstChild=function(_,name) if name=="Rare" then return shared end end}; local assets={FindFirstChild=function(_,name) if name=="UIGradient" then return library end end}; local storage={FindFirstChild=function(_,name) if name=="Assets" then return assets end end}
local first, spare=gradient("UIGradient","old"), gradient("spare","other"); local target={GetChildren=function() return {first,spare} end,IsA=function() return false end,GetFullName=function() return "target" end}
local env=setmetatable({game={GetService=function(_,name) assert(name=="ReplicatedStorage"); return storage end},warn=function(message) error(message) end,Color3={new=function() end}},{__index=getfenv()})
local chunk=assert(loadstring(SOURCE)); setfenv(chunk,env); local styles=chunk(); styles.Apply(target,"Rare","Glow")
assert(first.Color=="shared rare" and first.Transparency=="alpha-Rare" and first.RarityBaseOffset=="offset-Rare" and first.Enabled and not spare.Enabled)
first.Color="reset"; styles.Apply(target,"Rare","Stroke"); assert(first.Color=="shared rare" and shared.Color=="shared rare")
print("Glow and stroke both use the same shared rarity gradient without modifying the source")
