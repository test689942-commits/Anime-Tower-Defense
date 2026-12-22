local function gradient(name,color)
	local item={Name=name,ClassName="UIGradient",Color=color,Transparency="alpha",Offset="offset",Rotation=18,Enabled=true,attributes={}}
	function item:IsA(kind) return kind==self.ClassName end
	function item:GetAttribute(key) return self.attributes[key] end
	function item:SetAttribute(key,value) self.attributes[key]=value end
	return item
end
local function image(name)
	local item={Name=name, ClassName="ImageLabel", Visible=true, Image="original", children={}}
	function item:IsA(kind) return self.ClassName == kind end
	function item:FindFirstChild(key) return self.children[key] end
	function item:FindFirstChildOfClass(kind) for _, child in pairs(self.children) do if child:IsA(kind) then return child end end end
	function item:GetChildren() local items={} for _,child in pairs(self.children) do table.insert(items,child) end return items end
	function item:GetFullName() return self.Name end
	return item
end
local src=image("TraitIcon"); src.Image="asset"; src.ImageRectOffset="offset"; src.ImageRectSize="size"; src.ImageColor3="color"
src.children.UIGradient=gradient("UIGradient","source-color")
local entry={FindFirstChild=function(_, name) if name == "TraitIcon" then return src end end}
local list={FindFirstChild=function(_, name) if name == "Swift" then return entry end end}
local chunk=assert(loadstring(ICONS_SOURCE)); local icons=chunk()
local dest=image("TraitIcon"); dest.children.TraitIconGradient=gradient("TraitIconGradient","default"); dest.children.TraitIconGradient.Enabled=false
local original=gradient("Original", "original"); dest.children.Original=original
icons.Update(dest,"Swift",list)
assert(dest.Visible and dest.Image == "asset" and dest.ImageRectOffset == "offset" and dest.ImageColor3 == "color")
assert(dest.children.TraitIconGradient.Enabled and dest.children.TraitIconGradient.Color=="source-color" and not original.Enabled)
icons.Update(dest,nil,list); assert(not dest.Visible and dest.Image == "" and not dest.children.TraitIconGradient.Enabled and original.Enabled)
icons.Update(dest,"Missing",list); assert(not dest.Visible and dest.Image == "")
icons.Update(nil,"Swift",list)
local function object(class, name)
	local item={ClassName=class,Name=name, children={}, Visible=true}
	function item:IsA(kind) return kind == self.ClassName or (kind == "GuiObject" and self.ClassName == "Frame") end
	function item:FindFirstChild(n) return self.children[n] end
	function item:FindFirstChildOfClass(n) for _, child in pairs(self.children) do if child:IsA(n) then return child end end end
	return item
end
local hotbar=object("Frame","Main")
local cards={}
for i=1,6 do
	local slot=object("Frame","Loadout"..i); hotbar.children[slot.Name]=slot
	local card=object("Frame","Unit"); slot.children.Unit=card; cards[i]=card
	card.children.TraitIcon=image("TraitIcon"); card.children.TraitIcon.children.TraitIconGradient=gradient("TraitIconGradient","default")
	card.children.Name=object("TextLabel","Name"); card.children.Lvl=object("TextLabel","Lvl")
	card.children.ViewportFrame=object("ViewportFrame","ViewportFrame")
	card.children.UIStroke=object("UIStroke","UIStroke"); card.children.Glow=image("Glow")
end
local data={Inventory={{Id="one", Name="Hero", Level=8, Trait="Swift", Rarity="Mythic"}}, Equipped={"one"}}
local previews=0
local env=setmetatable({hotbar=hotbar, data=data, TraitIcons=icons, traitList=list,
	getUnit=function(id) for _,unit in ipairs(data.Inventory) do if unit.Id==id then return unit end end end,
	text=function(obj,value) if obj then obj.Text=value end end,
	RarityStyles={Apply=function() end}, preview=function() previews+=1 end,
}, {__index=getfenv()})
local hotbarChunk=assert(loadstring(HOTBAR_SOURCE.."\nreturn renderHotbar")); setfenv(hotbarChunk,env)
local render=hotbarChunk(); render()
assert(cards[1].Visible and cards[1].children.Name.Text=="Hero" and cards[1].children.Lvl.Text=="Lv. 8")
assert(cards[1].children.TraitIcon.Visible and cards[1].children.TraitIcon.Image=="asset" and previews==1)
assert(cards[1].children.TraitIcon.children.TraitIconGradient.Color=="source-color")
assert(not cards[2].Visible)
data.Inventory={{Id="1",Name="One",Level=1,Rarity="Common"},{Id="2",Name="Two",Level=1,Rarity="Common"},{Id="3",Name="Three",Level=1,Rarity="Common"},{Id="4",Name="Four",Level=1,Rarity="Common"},{Id="5",Name="Five",Level=1,Rarity="Common"},{Id="6",Name="Six",Level=9,Rarity="Mythic",Trait="Swift"}}
data.Equipped={"1","2","3","4","5","6"}; render()
assert(cards[6].Visible and cards[6].children.Name.Text=="Six" and cards[6].children.Lvl.Text=="Lv. 9" and cards[6].children.TraitIcon.children.TraitIconGradient.Color=="source-color")
data.Equipped={}; render(); assert(not cards[1].Visible and not cards[1].children.TraitIcon.Visible and not cards[6].Visible)
print("Trait icons and authored hotbar unit rendering passed")
