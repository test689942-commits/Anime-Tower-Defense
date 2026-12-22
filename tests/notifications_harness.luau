local function instance(class, children)
    return {Parent=true, children=children or {}, IsA=function(_, name) return name == class or (class == "Frame" and name == "GuiObject") end,
        FindFirstChild=function(self, name) return self.children[name] end}
end
local heading, detail = instance("TextLabel"), instance("TextLabel")
local toast = instance("Frame", {Heading=heading, Detail=detail})
local gui = instance("ScreenGui", {Toast=toast})
local playerGui = instance("PlayerGui", {Notifications=gui})
local delayed = {}
local tween = {Create=function(_, obj, _, goal)
    return {Play=function() obj.Position = goal.Position end, Cancel=function() end}
end}
local env = setmetatable({
    game={GetService=function(_, name) if name == "Players" then return {LocalPlayer=instance("Player", {PlayerGui=playerGui})} else return tween end end},
    task={delay=function(_, fn) table.insert(delayed, fn) end},
    UDim2={new=function(...) return {...} end}, TweenInfo={new=function(...) return {...} end},
    Enum={EasingStyle={Quart=1, Quad=2}, EasingDirection={In=1, Out=2}}, warn=function() error("unexpected warning") end,
}, {__index=getfenv()})
local chunk=assert(loadstring(SOURCE)); setfenv(chunk, env); local notifications=chunk()
assert(notifications.FormatNumber(1000) == "1,000")
notifications.Show("Not enough Gems", "1x summon costs 100 Gems. You need 75 more.")
assert(toast.Visible and heading.Text == "Not enough Gems" and detail.Text:find("75 more", 1, true))
local old = delayed[1]
notifications.Show("Not enough Gems", "10x summon costs 1,000 Gems. You need 975 more.")
old(); assert(toast.Visible and #delayed == 2)
delayed[2](); assert(#delayed == 3); delayed[3](); assert(not toast.Visible)
toast.children.Heading = nil
notifications.Show("Not enough Gems", "1x summon costs 100 Gems. You need 75 more.")
assert(toast.Visible and detail.Text == "Not enough Gems\n1x summon costs 100 Gems. You need 75 more.")
print("Notifications reuse the prepared toast and replace stale dismissal timers")

local notificationGui = instance("ScreenGui", {Toast=toast})
notificationGui.GetAttribute = function(_, name) return name == "LobbyPreparedUI" end
local starterGui = instance("StarterGui", {Notifications=notificationGui})
local preflight = assert(loadstring(PREFLIGHT))
setfenv(preflight, setmetatable({starterGui=starterGui}, {__index=getfenv()}))
preflight()
assert(toast.children.Heading == nil)
toast.children.Detail = nil
assert(not pcall(preflight))
print("Installer accepts a headerless notification but rejects a missing detail label")
