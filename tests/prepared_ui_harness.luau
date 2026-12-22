-- Executes the installer's real UI preflight and preparation block on mock Studio instances.
local guiClasses = {Frame=true, ImageButton=true, TextButton=true, ImageLabel=true, TextLabel=true, ScrollingFrame=true, CanvasGroup=true}
local methods = {}
local function object(class)
    local properties = {ClassName=class, Name=class, children={}, attrs={}, Archivable=true, ZIndex=1, LayoutOrder=0, Visible=true, Enabled=true}
    local self
    self = setmetatable({}, {
        __index = function(_, key) return methods[key] or properties[key] end,
        __newindex = function(_, key, value)
            if key == "Parent" then
                local old = properties.Parent
                if old then local i = table.find(old.children, self); if i then table.remove(old.children, i) end end
                properties.Parent = value
                if value then table.insert(value.children, self) end
            else properties[key] = value end
        end,
    })
    return self
end
function methods:IsA(class)
    return self.ClassName == class or (class == "GuiObject" and guiClasses[self.ClassName] == true)
        or (class == "GuiButton" and (self.ClassName == "TextButton" or self.ClassName == "ImageButton"))
end
function methods:GetChildren() return table.clone(self.children) end
function methods:GetDescendants()
    local all = {}
    local function visit(parent)
        for _, child in ipairs(parent.children) do table.insert(all, child); visit(child) end
    end
    visit(self); return all
end
function methods:FindFirstChild(name, recursive)
    for _, child in ipairs(self.children) do if child.Name == name then return child end end
    if recursive then for _, child in ipairs(self.children) do local found = child:FindFirstChild(name, true); if found then return found end end end
end
function methods:FindFirstAncestor(name)
    local parent = self.Parent
    while parent do
        if parent.Name == name then return parent end
        parent = parent.Parent
    end
end
function methods:FindFirstChildOfClass(class) for _, child in ipairs(self.children) do if child:IsA(class) then return child end end end
function methods:SetAttribute(name, value) self.attrs[name] = value end
function methods:GetAttribute(name) return self.attrs[name] end
function methods:Clone()
    if not self.Archivable then return nil end
    local cloned = object(self.ClassName)
    for _, key in ipairs({"Name", "Visible", "ZIndex", "LayoutOrder", "Enabled", "Archivable", "Text", "Position", "Size", "AnchorPoint", "Color"}) do
        if self[key] ~= nil then cloned[key] = self[key] end
    end
    for key, value in pairs(self.attrs) do cloned:SetAttribute(key, value) end
    for _, child in ipairs(self.children) do local copy = child:Clone(); if copy then copy.Parent = cloned end end
    return cloned
end
function methods:Destroy() self.Parent = nil end
local function child(parent, class, name)
    local item = object(class); item.Name = name; item.Parent = parent; return item
end
local starter = object("StarterGui")
local frames = child(starter, "ScreenGui", "Frames")
local buttons = child(starter, "ScreenGui", "Buttons")
local summon = child(frames, "ImageLabel", "Summon")
child(summon, "TextLabel", "BannerReset")
local texts = child(summon, "Frame", "Units_Text")
for i=1,3 do local entry = child(texts, "Frame", tostring(i)); child(entry, "TextLabel", "UnitRarity") end
local su = child(summon, "Frame", "Units"); local canvas = child(su, "CanvasGroup", "CanvasGroup")
for i=1,3 do child(canvas, "ImageLabel", i .. "_Glow") end
local settings = child(frames, "ImageLabel", "Settings")
local body = child(settings, "Frame", "Body"); local settingsScroll = child(body, "ScrollingFrame", "SettingsScroll")
local row = child(settingsScroll, "Frame", "Row_Music"); row.LayoutOrder = 1
child(row, "TextLabel", "Label"); local toggle = child(row, "ImageLabel", "Toggle"); child(toggle, "TextLabel", "TextLabel")
local units = child(frames, "ImageLabel", "Units")
local holder = child(units, "Frame", "Holder"); local scroll = child(holder, "ScrollingFrame", "ScrollingFrame")
local template = child(scroll, "Frame", "Unit"); child(template, "TextLabel", "Name"); child(template, "TextLabel", "Lvl")
local stroke = child(template, "UIStroke", "UIStroke"); child(stroke, "UIGradient", "Common")
local glow = child(template, "ImageLabel", "Glow"); child(glow, "UIGradient", "Common")
local info = child(units, "Frame", "Info"); child(info, "TextLabel", "Tier")
local unitCard = object("Frame"); child(unitCard, "UIStroke", "UIStroke"); child(unitCard, "ImageLabel", "Glow")
local rewards = child(starter, "ScreenGui", "Rewards"); local rh = child(rewards, "Frame", "Holder"); local ui = child(rh, "Frame", "UI")
local ps = child(ui, "Frame", "PossibleRewardsSection"); local pl = child(ps, "Frame", "PossibleRewards")
local rs = child(ui, "Frame", "RecievedRewardsSection"); local rl = child(rs, "Frame", "RewardsList")
local hud = child(starter, "ScreenGui", "Hud"); local tw = child(hud, "Frame", "Towers"); local hotbar = child(tw, "Frame", "Main")
for i=1,5 do child(hotbar, "ImageLabel", "Loadout" .. i) end
local env = setmetatable({
    gui=frames, buttons=buttons, starterGui=starter, rewardsGui=rewards, unitFrame=units, unitCard=unitCard, playerList=nil,
    Instance={new=object}, UDim2={fromScale=function(x,y) return {x,y} end}, UDim={new=function(a,b) return {a,b} end},
    Vector2={new=function(a,b) return {a,b} end}, Color3={fromRGB=function(r,g,b) return {r,g,b} end, new=function(r,g,b) return {r,g,b} end},
    ColorSequence={new=function(a,b) return {a,b} end}, Enum={TextXAlignment={Right=1,Left=2}, TextYAlignment={Top=1,Center=2}, Font={GothamBold=1}},
    warn=function() end,
}, {__index=getfenv()})
local function run(source)
    local fn = assert(loadstring(source)); setfenv(fn, env); return fn()
end
run(PREFLIGHT_SOURCE)
run(UI_SETUP_SOURCE)
local pity = assert(summon:FindFirstChild("LobbyPityProgress"))
local odds = assert(summon:FindFirstChild("LobbySummonOdds"))
for _, r in ipairs({"Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Omega"}) do
    assert(settingsScroll:FindFirstChild("AutoSell_"..r):FindFirstChild("AutoSellToggle"))
end
for i=1,100 do
    local card = assert(scroll:FindFirstChild("InventoryUnit"..i))
    assert(not card.Visible and card:GetAttribute("LobbyUnitSlot") == i and card:GetAttribute("LobbyGeneratedUnit"))
    assert(card:FindFirstChild("SellSelectionOverlay"):FindFirstChild("SelectedIcon"):FindFirstChild("SellIconScale"))
    assert(card:FindFirstChildOfClass("UIStroke"):FindFirstChild("SellSelectionGradient"))
    assert(card:FindFirstChild("Glow"):FindFirstChild("SellSelectionGradient"))
    assert(card:FindFirstChild("GuiAnimatorEffectScale"))
    assert(card:FindFirstChild("LobbyEquippedBadge") and not card:FindFirstChild("LobbyEquippedBadge").Visible)
end
for i=1,7 do assert(pl:FindFirstChild("LobbyPossibleSlot"..i):FindFirstChild("RewardsRevealScale")) end
for i=1,10 do assert(rl:FindFirstChild("LobbyReceivedSlot"..i):FindFirstChild("RewardsRevealScale")) end
for i=1,5 do assert(hotbar:FindFirstChild("Loadout"..i):FindFirstChild("LobbyUnitName")) end
assert(info:FindFirstChild("LobbyTraitStatus"))
local firstCard = scroll:FindFirstChild("InventoryUnit1")
local firstBadge = firstCard:FindFirstChild("LobbyEquippedBadge")
firstBadge.Text = "Designer edit"
pity.Text = "Designer edit"
run(PREFLIGHT_SOURCE); run(UI_SETUP_SOURCE)
assert(summon:FindFirstChild("LobbyPityProgress") == pity and pity.Text == "Designer edit")
assert(summon:FindFirstChild("LobbySummonOdds") == odds and scroll:FindFirstChild("InventoryUnit1") == firstCard)
assert(firstCard:FindFirstChild("LobbyEquippedBadge") == firstBadge and firstBadge.Text == "Designer edit")
assert(#scroll:GetChildren() == 101 and #pl:GetChildren() == 7 and #rl:GetChildren() == 10)
-- A foreign slot is rejected in preflight before any installation work.
local conflict = scroll:FindFirstChild("InventoryUnit100"); conflict.Parent = nil
local foreign = child(scroll, "Frame", "InventoryUnit100")
assert(not pcall(run, PREFLIGHT_SOURCE) and foreign.Parent == scroll)
print("Installer prepared-UI mock test passed: slot counts, gradients, idempotence, preserved edits and collision preflight")
