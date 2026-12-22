local guiTypes={Frame=true, ImageLabel=true, TextLabel=true, TextButton=true, ImageButton=true, ViewportFrame=true, ScrollingFrame=true}
local methods={}
local function object(class)
    local properties={ClassName=class, Name=class, children={}, attributes={}, Source=""}
    return setmetatable({}, {
        __index=function(_, key) return methods[key] or properties[key] end,
        __newindex=function(self, key, value)
            if key == "Parent" then
                local previous=properties.Parent
                if previous then local index=table.find(previous.children, self); if index then table.remove(previous.children,index) end end
                properties.Parent=value
                if value then table.insert(value.children, self) end
            else
                properties[key]=value
            end
        end,
    })
end
function methods:IsA(class)
    return self.ClassName == class or (class == "GuiObject" and guiTypes[self.ClassName])
        or (class == "GuiButton" and (self.ClassName == "TextButton" or self.ClassName == "ImageButton"))
end
function methods:FindFirstChild(name)
    for _, child in ipairs(self.children) do if child.Name == name then return child end end
end
function methods:GetChildren() return table.clone(self.children) end
function methods:FindFirstChildOfClass(class)
    for _, child in ipairs(self.children) do if child:IsA(class) then return child end end
end
function methods:SetAttribute(name, value) self.attributes[name]=value end
function methods:GetAttribute(name) return self.attributes[name] end
local function add(parent, class, name)
    local child=object(class); child.Name=name; child.Parent=parent; return child
end
local function createEnvironment()
    local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames")
    local controller=add(frames,"LocalScript","GuiAnimator"); controller.Source="old controller"
    for _, name in ipairs({"Shared", "MenuNavigation", "UISounds", "XPBars", "PlayerListCurrency", "Notifications"}) do add(controller,"ModuleScript",name) end
    local teleportModules=add(controller,"Folder","Teleport")
    add(teleportModules,"ModuleScript","SummonProximity"); add(teleportModules,"ModuleScript","TeleportController")
    add(controller,"Folder","Frames")
    local unitModules=add(controller,"Folder","UnitsSystem")
    for _, name in ipairs({"ModelUtil", "BannerPresenter", "RarityStyles", "RewardsController", "StatTierColors", "SellController", "SummonSettingsController", "Followers", "RarityMotion"}) do add(unitModules,"ModuleScript",name) end
    local inventory=add(unitModules,"ModuleScript","InventoryController"); inventory.Source="old inventory"
    local traitsController=add(unitModules,"ModuleScript","TraitsController"); traitsController.Source="old traits"
    local indicators=add(unitModules,"ModuleScript","UnitIndicators"); indicators.Source="preserve indicators"
    local unrelated=add(unitModules,"ModuleScript","Unrelated"); unrelated.Source="keep my code"
    local clientProgress=add(unitModules,"ModuleScript","Progression"); clientProgress.Source="old progress"
    local serverService=object("ServerScriptService")
    local server=add(serverService,"Script","LobbyUnitServer"); server.Source="old server"
    local profile=add(server,"ModuleScript","LobbyProfile"); profile.Source="old profile"
    local progression=add(server,"ModuleScript","Progression"); progression.Source="old progression"
    local config=add(server,"ModuleScript","Config"); config.Source="my custom config"
    add(server,"ModuleScript","ModelUtil"); add(server,"ModuleScript","ProfileStore")
    local teleport=add(serverService,"Script","LobbyTeleportServer"); teleport.Source="my teleport"
    local traits=add(frames,"ImageLabel","Traits")
    local chances=add(traits,"ScrollingFrame","TraitChangeFrame")
    for _, name in ipairs({"Adept", "Ascension", "Astral", "Aurora", "Celestial", "Ethereal", "Fortune", "Golden", "Lighting", "Powerful", "Radiant", "Range", "Swift", "Xenith"}) do
        local entry=add(chances,"Frame",name)
        add(entry,"ImageLabel","TraitIcon").Image="authored-" .. name
        add(entry,"TextLabel","TraitChange").Text="my text"
    end
    for _, name in ipairs({"UnitFrame","RerollShardButton","TraitsChangeButton"}) do add(traits,"TextButton",name) end
    local card=add(traits:FindFirstChild("UnitFrame"),"Frame","Frameunit")
    add(card,"TextLabel","Name"); add(card,"ViewportFrame","ViewportFrame")
    local stroke=add(card,"UIStroke","UIStroke"); local glow=add(card,"ImageLabel","Glow")
    add(stroke,"UIGradient","SellSelectionGradient")
    local existingGradient=add(glow,"UIGradient","CustomGradient")
    local remnant=add(traits,"TextButton","Remnant"); local remnantFrame=add(remnant,"Frame","Frame")
    local shard=add(remnantFrame,"ImageLabel","Shard"); shard.Image="original shard"
    local icon=add(traits,"ImageLabel","TraitIcon"); icon.Image="original icon"
    local text=add(traits,"TextLabel","TraitsText")
    local running=false
    local history={waypoints={}, SetWaypoint=function(self,name) table.insert(self.waypoints,name) end}
    local services={RunService={IsRunning=function() return running end},StarterGui=starter,ServerScriptService=serverService,ChangeHistoryService=history}
    local env=setmetatable({
        game={GetService=function(_, name) return assert(services[name], name) end},
        Instance={new=object}, UDim={new=function(...) return {...} end}, UDim2={fromScale=function(...) return {...} end},
        Color3={fromRGB=function(...) return {...} end}, Enum={Font={GothamBold=1}},
    }, {__index=getfenv()})
    local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
    return {run=fn, setRunning=function(value) running=value end, controller=controller, units=unitModules, inventory=inventory,
        traitController=traitsController, indicators=indicators, unrelated=unrelated, server=server, profile=profile, progression=progression,
        clientProgress=clientProgress, config=config, teleport=teleport, traits=traits, chances=chances, shard=shard,
        icon=icon, text=text, stroke=stroke, glow=glow, existingGradient=existingGradient, history=history}
end
local test=createEnvironment()
test.run()
assert(test.controller.Source:find('Start%(') and test.inventory.Source:find('TraitUnitSelection',1,true))
assert(test.traitController.Source:find('TraitChangeFrame',1,true) and test.server.Source:find('RolledTrait',1,true))
assert(test.profile.Source:find('pendingCount',1,true) and test.progression.Source:find('Xenith',1,true))
assert(test.clientProgress.Source == test.progression.Source)
assert(test.config.Source == "my custom config" and test.teleport.Source == "my teleport" and test.unrelated.Source == "keep my code")
assert(test.indicators.Source == "preserve indicators" and test.units:FindFirstChild("TraitUnitSelection"))
assert(test.chances:FindFirstChild("Adept"):FindFirstChild("TraitIcon").Image == "authored-Adept")
assert(test.shard.Image == "original shard" and test.icon.Image == "original icon")
assert(test.text:FindFirstChild("TraitRollScale") and test.shard:FindFirstChild("TraitRollScale"))
assert(test.stroke:FindFirstChild("LobbyRarityGradient") and test.glow:FindFirstChildOfClass("UIGradient") == test.existingGradient)
local studioButton=test.traits:FindFirstChild("StudioXP"); local selection=test.units:FindFirstChild("TraitUnitSelection")
studioButton.Text="Designer edit"
test.run()
assert(test.traits:FindFirstChild("StudioXP") == studioButton and studioButton.Text == "Designer edit")
assert(test.units:FindFirstChild("TraitUnitSelection") == selection and #test.history.waypoints == 4)
local invalid=createEnvironment()
invalid.chances:FindFirstChild("Adept"):FindFirstChild("TraitIcon").Parent=nil
assert(not pcall(invalid.run))
assert(invalid.controller.Source == "old controller" and invalid.server.Source == "old server")
assert(not invalid.traits:FindFirstChild("StudioXP") and not invalid.text:FindFirstChild("TraitRollScale"))
local live=createEnvironment(); live.setRunning(true)
assert(not pcall(live.run) and live.controller.Source == "old controller" and #live.history.waypoints == 0)
local incomplete=createEnvironment(); incomplete.progression.Parent=nil
assert(not pcall(incomplete.run) and incomplete.server.Source == "old server" and not incomplete.traits:FindFirstChild("StudioXP"))
local collision=createEnvironment()
local foreign=add(collision.traits,"TextButton","StudioXP"); foreign.Text="Do not overwrite"
assert(not pcall(collision.run) and foreign.Text == "Do not overwrite" and collision.controller.Source == "old controller")
local missing=createEnvironment(); missing.indicators.Parent=nil; missing.run()
assert(missing.units:FindFirstChild("UnitIndicators").Source:find("EquippedSlot",1,true))
print("Incremental patch preserves unrelated Studio scripts, UI and config; validates first and is idempotent")
