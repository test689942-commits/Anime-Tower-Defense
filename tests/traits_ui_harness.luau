local function signal()
    local callback
    return {Connect=function(_, fn) callback=fn end, Fire=function() assert(callback); callback() end}
end
local function object(class, name)
    local item={ClassName=class, Name=name, children={}, attributes={}, Activated=signal(), Visible=true, Image="", Text=""}
    function item:GetAttribute(name) return self.attributes[name] end
    function item:SetAttribute(name,value) self.attributes[name]=value end
    function item:GetFullName() return self.Name end
    function item:IsA(kind)
        return self.ClassName == kind or (kind == "GuiButton" and self.ClassName == "TextButton")
    end
    function item:GetChildren() local items={} for _, child in pairs(self.children) do table.insert(items,child) end return items end
    function item:FindFirstChild(childName) return self.children[childName] end
    function item:WaitForChild(childName) return assert(self.children[childName], childName) end
    function item:FindFirstChildOfClass(kind)
        for _, child in pairs(self.children) do if child:IsA(kind) then return child end end
    end
    return item
end
local function add(parent, class, name)
    local child=object(class, name); parent.children[name]=child; return child
end
local frame=object("ImageLabel", "Traits")
local chanceFrame=add(frame, "Frame", "TraitChangeFrame")
for _, name in ipairs({"Adept", "Swift"}) do
    local entry=add(chanceFrame, "Frame", name)
    local entryIcon=add(entry, "ImageLabel", "TraitIcon")
    entryIcon.Image = "icon-" .. name
    entryIcon.ImageRectOffset = "offset-" .. name
    entryIcon.ImageRectSize = "size-" .. name
    entryIcon.ImageColor3 = "color-" .. name
    add(entry, "TextLabel", "TraitChange")
    add(entry, "TextLabel", "TraitDescription")
    local nameLabel=add(entry, "TextLabel", "TraitName"); nameLabel.TextColor3="text-"..name
    local nameGradient=add(nameLabel, "UIGradient", "UIGradient"); nameGradient.Color="wrong-name-gradient"; nameGradient.Enabled=true
    local gradient=add(entryIcon, "UIGradient", "UIGradient"); gradient.Color="gradient-"..name; gradient.Transparency="transparency-"..name; gradient.Rotation=27; gradient.Offset="offset-"..name; gradient.Enabled=true
    local stroke=add(entry, "UIStroke", "UIStroke"); stroke.Color="stroke-"..name; stroke.Transparency=0.2; stroke.Thickness=2; stroke.Enabled=true
    local strokeGradient=add(stroke, "UIGradient", "UIGradient"); strokeGradient.Color="stroke-gradient-"..name; strokeGradient.Transparency="stroke-alpha"; strokeGradient.Offset="stroke-offset"; strokeGradient.Rotation=17; strokeGradient.Enabled=true
end
local chanceButton=add(frame, "TextButton", "TraitsChangeButton")
local unitButton=add(frame, "TextButton", "UnitFrame")
local card=add(unitButton, "Frame", "Frameunit")
local unitName=add(card, "TextLabel", "Name")
local viewport=add(card, "ViewportFrame", "ViewportFrame")
add(card, "UIStroke", "UIStroke"); add(card, "ImageLabel", "Glow")
local previewIcon=add(card, "ImageLabel", "TraitIcon"); local previewGradient=add(previewIcon, "UIGradient", "TraitIconGradient"); previewGradient.Enabled=false
local reroll=add(frame, "TextButton", "RerollShardButton")
local description=add(frame, "TextLabel", "TraitDescription")
local text=add(frame, "TextLabel", "TraitsText"); text.TextColor3="default-text"; text.TextStrokeColor3="default-text-stroke"; text.TextStrokeTransparency=1; local scale=add(text, "UIScale", "TraitRollScale")
local originalGradient=add(text, "UIGradient", "OriginalGradient"); originalGradient.Enabled=true
local rollGradient=add(text, "UIGradient", "TraitRollGradient"); rollGradient.Enabled=false
local remnant=add(frame, "TextButton", "Remnant"); local remnantFrame=add(remnant, "Frame", "Frame")
local shard=add(remnantFrame, "ImageLabel", "Shard"); shard.Image="default-shard"
local shardScale=add(shard, "UIScale", "TraitRollScale")
local shardOriginal=add(shard, "UIGradient", "OriginalGradient"); shardOriginal.Enabled=true
local shardGradient=add(shard, "UIGradient", "TraitIconGradient"); shardGradient.Enabled=false
local glow=add(remnantFrame, "ImageLabel", "Glow"); glow.ImageColor3="default-glow"
local glowGradient=add(glow, "UIGradient", "Common"); glowGradient.Color="default-glow-gradient"; glowGradient.Transparency="default-glow-alpha"; glowGradient.Offset="default-glow-offset"; glowGradient.Rotation=11; glowGradient.Enabled=true
local spareGlow=add(glow, "UIGradient", "Spare"); spareGlow.Enabled=true
local frameStroke=add(remnantFrame, "UIStroke", "UIStroke"); frameStroke.Color="default-stroke"; frameStroke.Enabled=true
local frameGradient=add(frameStroke, "UIGradient", "Common"); frameGradient.Color="default-frame-gradient"; frameGradient.Transparency="default-frame-alpha"; frameGradient.Offset="default-frame-offset"; frameGradient.Rotation=12; frameGradient.Enabled=true
local spareStroke=add(frameStroke, "UIGradient", "Spare"); spareStroke.Enabled=true
local tokens=add(frame, "TextLabel", "RerollShardAmount")
local studio=add(frame, "TextButton", "StudioXP")
local frames={WaitForChild=function(_, name) assert(name == "Traits"); return frame end}
local calls, notifications, styles, previews, selectionCount, rollColors={}, {}, {}, 0, 0, {}
local env=setmetatable({
    game={GetService=function(_, name)
        if name == "RunService" then return {IsStudio=function() return true end} end
        if name == "TweenService" then return {Create=function(_, obj, _, target) return {Play=function() obj.Scale=target.Scale end} end} end
        error(name)
    end},
    script={Parent={WaitForChild=function(_, name) return {Name=name} end,
        Parent={WaitForChild=function(_, name) return {Name=name} end}}},
    require=function(module)
        if module.Name == "TraitIcons" then return assert(loadstring(ICONS))() end
        if module.Name == "UnitIndicators" then return assert(loadstring(INDICATORS))() end
        if module.Name == "TraitsRarityPreview" then return {new=function() return {Apply=function(rarity) table.insert(styles, rarity) end, Clear=function() end} end} end
        if module.Name == "Notifications" then return {Show=function(...) table.insert(notifications, {...}) end} end
        error(module.Name)
    end,
    Color3={new=function() return "white" end},
    task={wait=function() table.insert(rollColors, {text.Text, text.TextColor3, rollGradient.Color, text.TextStrokeColor3, glowGradient.Color, frameStroke.Color}) end}, TweenInfo={new=function(...) return {...} end},
    Enum={EasingStyle={Back=1}, EasingDirection={Out=1}}, warn=function(message) error(message) end,
}, {__index=getfenv()})
local chunk=assert(loadstring(SOURCE)); setfenv(chunk, env)
local module=chunk()
local data={Inventory={{Id="one", Name="Unit One", Level=1, Rarity="Mythic", Trait="Swift", TraitLocked=true}}, Equipped={"one"},
    Progress={TraitTokens=5}, TraitDefinitions={Adept={Weight=24, DisplayName="Adapt", Description="+15% Damage, +10% Range"}, Swift={Weight=76, DisplayName="Swift", Description="+8% Attack Speed"}}, TraitOrder={"Adept", "Swift"}}
local controller
controller=module.new(frames, function(action, argument)
    table.insert(calls, {action, argument})
    if action == "RerollTrait" then
        data.Inventory[1].Trait="Adept"; data.Progress.TraitTokens-=1
        controller.Update(data)
        assert(text.Text == "Swift", "Result revealed before roll animation")
        return true, {RolledTrait="Adept"}
    end
    return true, {}
end, {OpenUnitSelection=function() selectionCount+=1 end, Preview=function(view) assert(view == viewport); previews+=1 end})
controller.Update(data)
assert(unitName.Text == "Select a unit" and not viewport.Visible and not chanceFrame.Visible)
assert(shard.Image == "default-shard")
unitButton.Activated.Fire(); assert(selectionCount == 1)
controller.SelectUnit("one")
assert(unitName.Text == "Unit One" and shard.Image == "icon-Swift")
assert(shardGradient.Enabled and shardGradient.Color=="gradient-Swift" and not shardOriginal.Enabled)
assert(previewIcon.Visible and previewGradient.Enabled and previewGradient.Color=="gradient-Swift")
assert(text.TextColor3=="text-Swift" and rollGradient.Color=="gradient-Swift" and rollGradient.Enabled and not originalGradient.Enabled)
assert(text.TextStrokeColor3=="stroke-Swift" and text.TextStrokeTransparency==0.2)
assert(glowGradient.Enabled and glowGradient.Color=="gradient-Swift" and not spareGlow.Enabled and glow.ImageColor3=="white")
assert(frameStroke.Enabled and frameStroke.Color=="stroke-Swift" and frameGradient.Color=="stroke-gradient-Swift" and not spareStroke.Enabled)
frameGradient.Rotation=74; glowGradient.Rotation=75; controller.Update(data); assert(frameGradient.Rotation==74 and glowGradient.Rotation==75)
assert(styles[1] == "Mythic" and previews == 1)
controller.Update(data); assert(#styles == 1)
data.Inventory[1].Rarity = "Omega"; controller.Update(data); assert(styles[2] == "Omega" and previews == 1)
assert(tokens.Text == "5" and studio.Visible)
assert(chanceFrame.children.Adept.children.TraitChange.Text == "24.00%")
assert(chanceFrame.children.Adept.children.TraitName.Text == "Adapt")
assert(chanceFrame.children.Adept.children.TraitDescription.Text == "+15% Damage, +10% Range" and description.Text == "+8% Attack Speed")
chanceButton.Activated.Fire(); assert(chanceFrame.Visible)
chanceButton.Activated.Fire(); assert(not chanceFrame.Visible)
reroll.Activated.Fire()
assert(calls[1][1] == "RerollTrait" and calls[1][2].UnitId == "one")
assert(#rollColors == 20 and rollColors[1][1]=="Adapt" and rollColors[1][2]=="text-Adept" and rollColors[1][3]=="gradient-Adept")
assert(rollColors[2][1]=="Swift" and rollColors[2][2]=="text-Swift" and rollColors[2][3]=="gradient-Swift")
assert(rollColors[1][4]=="stroke-Adept" and rollColors[1][5]=="gradient-Adept" and rollColors[1][6]=="stroke-Adept")
assert(rollColors[2][4]=="stroke-Swift" and rollColors[2][5]=="gradient-Swift" and rollColors[2][6]=="stroke-Swift")
assert(description.Text == "+15% Damage, +10% Range")
assert(text.Text == "Adapt" and shard.Image == "icon-Adept" and scale.Scale == 1 and shardScale.Scale == 1)
assert(text.TextColor3=="text-Adept" and rollGradient.Color=="gradient-Adept" and rollGradient.Rotation==27 and rollGradient.Transparency=="transparency-Adept")
assert(tokens.Text == "4" and shard.ImageRectOffset == "offset-Adept" and shard.ImageRectSize == "size-Adept" and shard.ImageColor3 == "color-Adept")
studio.Activated.Fire(); assert(calls[2][1] == "StudioAwardXP")
data.Inventory[1].Trait = "Missing"; controller.Update(data); assert(shard.Image == "" and description.Text == "" and text.TextColor3=="default-text" and originalGradient.Enabled and not rollGradient.Enabled)
data.Inventory[1].Trait = nil; controller.Update(data); assert(shard.Image == "default-shard" and text.TextColor3=="default-text" and originalGradient.Enabled)
assert(shardOriginal.Enabled and not shardGradient.Enabled and not previewIcon.Visible)
assert(spareGlow.Enabled and spareStroke.Enabled and glowGradient.Color=="default-glow-gradient" and frameGradient.Color=="default-frame-gradient" and frameStroke.Color=="default-stroke" and text.TextStrokeColor3=="default-text-stroke")
chanceFrame.children.Swift.children.TraitIcon.children.UIGradient.Enabled=false
data.Inventory[1].Trait="Swift"; controller.Update(data); assert(text.TextColor3=="text-Swift" and not rollGradient.Enabled and not originalGradient.Enabled and not shardGradient.Enabled and not shardOriginal.Enabled)
print("Authored Traits UI handles selection, chances, rarity, automatic roll and icon animation")
