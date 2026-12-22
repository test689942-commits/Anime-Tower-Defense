local guiTypes={Frame=true, ImageLabel=true, TextLabel=true, TextButton=true, ImageButton=true, ViewportFrame=true, ScrollingFrame=true}
local methods = {}
local function newInstance(class)
    local props = {ClassName=class, Name=class, children={}, attributes={}}
    return setmetatable({}, {
        __index=function(_, key) return methods[key] or props[key] end,
        __newindex=function(self, key, value)
            if key == "Parent" then
                local previous=props.Parent
                if previous then local index=table.find(previous.children, self); if index then table.remove(previous.children, index) end end
                props.Parent = value
                if value then table.insert(value.children, self) end
            else
                props[key] = value
            end
        end,
    })
end
function methods:IsA(class)
    return self.ClassName == class or (class == "GuiObject" and guiTypes[self.ClassName])
        or (class == "GuiButton" and (self.ClassName == "TextButton" or self.ClassName == "ImageButton"))
end
function methods:SetAttribute(name, value) self.attributes[name] = value end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:FindFirstChild(name)
    for _, child in ipairs(self.children) do if child.Name == name then return child end end
end
function methods:FindFirstChildOfClass(class)
    for _, child in ipairs(self.children) do if child:IsA(class) then return child end end
end
local function add(parent, class, name)
    local child = newInstance(class); child.Name=name; child.Parent=parent; return child
end
local gui=newInstance("ScreenGui")
local traits=add(gui, "ImageLabel", "Traits")
local chances=add(traits, "ScrollingFrame", "TraitChangeFrame")
for _, name in ipairs({"Adept", "Ascension", "Astral", "Aurora", "Celestial", "Ethereal", "Fortune", "Golden", "Lighting", "Powerful", "Radiant", "Range", "Swift", "Xenith"}) do
    local entry=add(chances, "Frame", name)
    add(entry, "ImageLabel", "TraitIcon").Image="authored-" .. name
    add(entry, "TextLabel", "TraitChange").Text="custom chance"
end
for _, name in ipairs({"UnitFrame", "RerollShardButton", "TraitsChangeButton"}) do add(traits, "TextButton", name) end
local unitCard=add(traits:FindFirstChild("UnitFrame"), "Frame", "Frameunit")
add(unitCard, "TextLabel", "Name"); add(unitCard, "ViewportFrame", "ViewportFrame")
add(unitCard, "UIStroke", "UIStroke"); add(unitCard, "ImageLabel", "Glow")
local remnant=add(traits, "TextButton", "Remnant"); local remnantFrame=add(remnant, "Frame", "Frame")
local shard=add(remnantFrame, "ImageLabel", "Shard")
add(traits, "ImageLabel", "TraitIcon")
local text=add(traits, "TextLabel", "TraitsText")
local env=setmetatable({
    gui=gui, Instance={new=newInstance}, UDim={new=function(...) return {...} end},
    UDim2={fromScale=function(...) return {...} end}, Color3={fromRGB=function(...) return {...} end},
    Enum={Font={GothamBold=1}},
}, {__index=getfenv()})
local chunk=assert(loadstring(PREFLIGHT .. "\n" .. CREATE)); setfenv(chunk, env)
chunk()
assert(gui:FindFirstChild("Traits") == traits and not traits:GetAttribute("LobbyPreparedUI"))
assert(text:FindFirstChild("TraitRollScale") and shard:FindFirstChild("TraitRollScale"))
assert(not traits:FindFirstChild("StudioXP").Visible and not traits:FindFirstChild("LegacyUnlock").Visible)
local button=traits:FindFirstChild("StudioXP"); button.Text="Designer edit"
chunk()
assert(gui:FindFirstChild("Traits") == traits and traits:FindFirstChild("StudioXP") == button and button.Text == "Designer edit")
assert(chances:FindFirstChild("Adept"):FindFirstChild("TraitIcon").Image == "authored-Adept")
chances:FindFirstChild("Adept"):FindFirstChild("TraitIcon").Parent=nil
assert(not pcall(chunk))
print("Installer preserves authored Traits layout and icons, prepares utilities once and validates missing elements")
