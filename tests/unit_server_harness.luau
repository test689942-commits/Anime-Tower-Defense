-- Mock Roblox services to exercise the actual UnitServer code in the Luau CLI.
-- The runner prepends SERVER_SOURCE and CONFIG_SOURCE from the repository.
local function environment(studio, saveInStudio, dataStoreState)
    local clock, nextId = 0, 0
    local callbacks = {}
    local function event()
        local listeners = {}
        return {
            Connect = function(_, fn)
                local item = {listener = fn, active = true}
                table.insert(listeners, item)
                return {Disconnect = function() item.active = false end}
            end,
            Fire = function(_, ...) for _, item in ipairs(listeners) do if item.active then item.listener(...) end end end,
        }
    end
    local methods = {}
    local function object(class)
        local props = {ClassName = class, Name = class, Value = 0, children = {}, attributes = {}}
        return setmetatable({}, {
            __index = function(_, key) return methods[key] or props[key] end,
            __newindex = function(self, key, value)
                if key == "Parent" then
                    local old = props.Parent
                    if old and old.children then
                        local index = table.find(old.children, self)
                        if index then table.remove(old.children, index) end
                    end
                    props.Parent = value
                    if value and value.children then table.insert(value.children, self) end
                else
                    props[key] = value
                    if key == "Value" and props.Changed then props.Changed:Fire(value) end
                end
            end,
        })
    end
    function methods:IsA(class) return self.ClassName == class end
    function methods:FindFirstChild(name)
        for _, child in ipairs(self.children) do if child.Name == name then return child end end
    end
    function methods:WaitForChild(name) return self:FindFirstChild(name) end
    function methods:ClearAllChildren() for _, child in ipairs(table.clone(self.children)) do child.Parent = nil end end
    function methods:SetAttribute(name, value) self.attributes[name] = value end
    function methods:GetAttribute(name) return self.attributes[name] end
    function methods:Kick(message) self.Kicked = message end
    local players = object("Players")
    players.PlayerAdded, players.PlayerRemoving = event(), event()
    local player = object("Player"); player.Name = "TestPlayer"; player.UserId = 123; player.Parent = players
    function methods:GetPlayers() return {player} end
    local storage = object("ReplicatedStorage")
    local script = object("Script")
    for _, name in ipairs({"Config", "ModelUtil", "LobbyProfile", "ProfileStore", "Progression"}) do
        local child = object("ModuleScript"); child.Name = name; child.Parent = script
    end
    local config = assert(loadstring(CONFIG_SOURCE))()
    config.EnableStudioSaving = saveInStudio == true
    local progression = assert(loadstring(PROGRESSION_SOURCE))()
    local saved, activeProfile
    local function copy(value)
        if type(value) ~= "table" then return value end
        local result = {}
        for k, v in pairs(value) do result[k] = copy(v) end
        return result
    end
    local storeMock = {DataStoreState = dataStoreState or "Access"}
    function storeMock.New(_, template)
        local store = {}
        function store:StartSessionAsync()
            local profile = { Data = copy(saved or template), OnSave = event(), OnSessionEnd = event(), active = true }
            function profile:AddUserId() end
            function profile:Reconcile() end
            function profile:IsActive() return self.active end
            function profile:EndSession()
                if not self.active then return end
                self.OnSave:Fire()
                saved = copy(self.Data)
                self.active = false
                self.OnSessionEnd:Fire()
            end
            activeProfile = profile
            return profile
        end
        return store
    end
    local run = {IsStudio = function() return studio end}
    local http = {GenerateGUID = function() nextId += 1; return "guid-" .. nextId end}
    local services = {Players = players, ReplicatedStorage = storage, RunService = run, HttpService = http}
    local rolls = {}
    local random = { NextNumber = function(_, lower, upper)
        local fraction = table.remove(rolls, 1) or 0
        return lower + (upper - lower) * fraction
    end }
    local env = setmetatable({
        game = {GetService = function(_, name) assert(services[name], name); return services[name] end},
        workspace = {GetServerTimeNow = function() return 0 end},
        script = script,
        Instance = {new = function(class)
            local value = object(class)
            if class == "IntValue" or class == "NumberValue" then value.Changed = event() end
            return value
        end},
        Random = {new = function() return random end},
        os = {clock = function() return clock end},
        task = {delay = function(_, fn) table.insert(callbacks, fn) end, spawn = function(fn, ...) fn(...) end},
        warn = function(...) print("WARNING", ...) end,
        require = function(mod)
            if mod.Name == "Progression" then return progression end
            if mod.Name == "Config" then return config end
            if mod.Name == "ProfileStore" then return storeMock end
            return {}
        end,
    }, {__index = getfenv()})
    env.script = script:FindFirstChild("LobbyProfile")
    local profileModule = assert(loadstring(LOBBY_PROFILE_SOURCE, "LobbyProfile"))
    setfenv(profileModule, env)
    local lobbyProfile = profileModule()
    env.require = function(mod)
        if mod.Name == "Progression" then return progression end
        if mod.Name == "Config" then return config end
        if mod.Name == "ProfileStore" then return storeMock end
        if mod.Name == "LobbyProfile" then return lobbyProfile end
        return {}
    end
    env.script = script
    local fn = assert(loadstring(SERVER_SOURCE, "UnitServer")); setfenv(fn, env); fn()
    for _, cb in ipairs(callbacks) do cb() end
    local remote = assert(storage:FindFirstChild("LobbyUnitsRequest"))
    local function call(action, arg, advance)
        clock += advance or 0.25
        return remote.OnServerInvoke(player, action, arg)
    end
    return {call = call, player = player, players = players, config = config, setRolls = function(values) rolls = values end,
        leave = function() players.PlayerRemoving:Fire(player); player.Parent = nil end,
        join = function() player.Parent = players; players.PlayerAdded:Fire(player) end,
        loseSession = function() activeProfile:EndSession() end,
        getSaved = function() return copy(saved) end,
        setSaved = function(data) saved = copy(data) end}
end

local x = environment(true)
local call, player = x.call, x.player
local gems = player:FindFirstChild("leaderstats"):FindFirstChild("Gems")
local initial = call("Get")
assert(initial.Ok and initial.Data.Capacity == 100 and initial.Data.Pity.Legendary == 0)
assert(initial.Banner.Featured[1].Rarity == "Legendary" and initial.Banner.Featured[2].Rarity == "Omega" and initial.Banner.Featured[3].Rarity == "Mythic")
assert(#initial.Banner.Odds == 7 and initial.Banner.Odds[1].Rarity == "Common" and initial.Banner.Odds[1].Chance == 50)
local totalOdds = 0
for _, entry in ipairs(initial.Banner.Odds) do totalOdds += entry.Chance end
assert(math.abs(totalOdds - 100) < 0.000001)
assert(not call("SetAutoSell", {Rarity="Bogus", Enabled=true}).Ok)
assert(not call("SetAutoSell", {Rarity="Common", Enabled="yes"}).Ok)
assert(not call("Summon", 3).Ok)
assert(gems.Value == 99999)
gems.Value = 25
local insufficientOne = call("Summon", 1)
assert(not insufficientOne.Ok and insufficientOne.Code == "InsufficientGems" and insufficientOne.RequiredGems == 100 and insufficientOne.CurrentGems == 25)
local insufficientTen = call("Summon", 10)
assert(not insufficientTen.Ok and insufficientTen.Code == "InsufficientGems" and insufficientTen.RequiredGems == 1000 and insufficientTen.CurrentGems == 25)
assert(gems.Value == 25 and #call("Get").Data.Inventory == 0)
gems.Value = 99999
local pull = call("Summon", 1)
assert(pull.Ok and #pull.Data.Inventory == 1 and gems.Value == 99899)
local id = pull.Summoned[1].Id
assert(pull.Summoned[1].Rarity == "Common" and pull.Data.Pity.Legendary == 1)
assert(call("Equip", id).Ok)
local equipped = player:FindFirstChild("LobbyEquippedUnits")
assert(equipped:FindFirstChild("Slot1").Value == id)
assert(not call("Sell", {id, id}).Ok)
local sold = call("Sell", {id})
assert(sold.Ok and sold.Refund == 50 and #sold.Data.Inventory == 0 and gems.Value == 99949)
assert(not equipped:FindFirstChild("Slot1"))
assert(not call("Sell", {id}).Ok)
assert(call("SetAutoSell", {Rarity="Common", Enabled=true}).Ok)
local auto = call("Summon", 10)
assert(auto.Ok and #auto.Summoned == 10 and #auto.Data.Inventory == 0 and auto.AutoSellRefund == 500)
assert(gems.Value == 99449 and auto.Data.Pity.Legendary == 11)
for _, unit in ipairs(auto.Summoned) do assert(unit.AutoSold and unit.SellRefund == 50) end
-- Six equipped copies work independently and a seventh is rejected.
local sixSlots = environment(true)
local sixPull = sixSlots.call("Summon", 10)
assert(sixPull.Ok and #sixPull.Summoned == 10)
for index=1,6 do
    local response=sixSlots.call("Equip", sixPull.Summoned[index].Id)
    assert(response.Ok and #response.Data.Equipped == index)
end
local folder=sixSlots.player:FindFirstChild("LobbyEquippedUnits")
assert(folder:FindFirstChild("Slot6").Value == sixPull.Summoned[6].Id)
local seventh=sixSlots.call("Equip", sixPull.Summoned[7].Id)
assert(not seventh.Ok and seventh.Error == "All 6 slots are occupied")
local unequip=sixSlots.call("Equip", sixPull.Summoned[3].Id)
assert(unequip.Ok and #unequip.Data.Equipped==5 and not folder:FindFirstChild("Slot6"))
assert(sixSlots.call("Equip", sixPull.Summoned[7].Id).Ok and folder:FindFirstChild("Slot6").Value==sixPull.Summoned[7].Id)
-- Six equipped units survive a saved-profile rejoin.
local sixPersistence=environment(true,true)
local sixGems=sixPersistence.player:FindFirstChild("leaderstats"):FindFirstChild("Gems")
sixGems.Value=2000
local savedSix=sixPersistence.call("Summon",10)
assert(savedSix.Ok)
for index=1,6 do assert(sixPersistence.call("Equip",savedSix.Summoned[index].Id).Ok) end
sixPersistence.leave()
assert(#sixPersistence.getSaved().Equipped==6)
sixPersistence.join()
local sixRestored=sixPersistence.call("Get")
assert(sixRestored.Ok and #sixRestored.Data.Equipped==6 and sixRestored.Data.Equipped[6]==savedSix.Summoned[6].Id)
assert(sixPersistence.player:FindFirstChild("LobbyEquippedUnits"):FindFirstChild("Slot6").Value==savedSix.Summoned[6].Id)
-- Traits and XP remain server-authoritative and pending choices cannot be bypassed.
local traits = environment(true)
local traitPull = traits.call("Summon", 1)
local traitId = traitPull.Summoned[1].Id
assert(traitPull.Data.Progress.TraitTokens == 50 and traits.player:GetAttribute("LobbyTraitTokens") == 50)
assert(not traits.call("RerollTrait", {UnitId="not-owned"}).Ok)
assert(not traits.call("SetTraitLock", {UnitId=traitId, Locked=true}).Ok)
local rolled = traits.call("RerollTrait", {UnitId=traitId})
assert(rolled.Ok and rolled.RolledTrait == "Adept" and rolled.Data.Progress.TraitTokens == 49)
assert(traits.player:GetAttribute("LobbyTraitTokens") == 49)
assert(rolled.Data.Inventory[1].Trait == "Adept" and rolled.Data.Inventory[1].PendingTrait == nil)
assert(rolled.Data.Inventory[1].EffectiveStats.Damage == 5.75)
assert(not traits.call("ResolveTrait", {UnitId=traitId, Choice="invalid"}).Ok)
local earned = traits.call("StudioAwardXP", {UnitId=traitId})
assert(earned.Ok and earned.Data.Inventory[1].Level == 2 and earned.Data.Inventory[1].XP == 150)
assert(earned.Data.Inventory[1].XPRequired == 200 and earned.Data.Progress.Level == 100 and earned.Data.Progress.XP == 250)
assert(earned.Data.Inventory[1].EffectiveStats.Damage == 6.04)

-- Deterministic no-luck draws exercise 100/1000/5000 thresholds, including overlapping pity.
for _, r in ipairs({"Legendary", "Mythic", "Omega"}) do assert(call("SetAutoSell", {Rarity=r, Enabled=true}).Ok) end
gems.Value = 1000000
local seen = {}
for spin = 12, 5000 do
    local result = call("Summon", 1)
    assert(result.Ok and #result.Data.Inventory == 0)
    local rarity = result.Summoned[1].Rarity
    if spin == 100 or spin == 1000 or spin == 5000 then seen[spin] = rarity end
end
assert(seen[100] == "Legendary" and seen[1000] == "Mythic" and seen[5000] == "Omega")
local pity = call("Get").Data.Pity
assert(pity.Legendary == 0 and pity.Mythic == 0 and pity.Omega == 0)
assert(not call("Get", nil, 0.01).Ok) -- server throttle
-- Fill the inventory, then verify a rejected purchase has no effects; auto-selling can still fit.
assert(call("SetAutoSell", {Rarity="Common", Enabled=false}).Ok)
assert(call("SetAutoSell", {Rarity="Legendary", Enabled=false}).Ok)
for _ = 1, 10 do assert(call("Summon", 10).Ok) end
local before = call("Get")
local balance, oldPity = gems.Value, before.Data.Pity.Legendary
assert(#before.Data.Inventory == 100)
local rejected = call("Summon", 1)
assert(not rejected.Ok and gems.Value == balance)
assert(call("Get").Data.Pity.Legendary == oldPity)
assert(call("SetAutoSell", {Rarity="Common", Enabled=true}).Ok)
local after = call("Summon", 1)
assert(after.Ok and after.Summoned[1].AutoSold and #after.Data.Inventory == 100 and gems.Value == balance - 50)
-- Control all four random draws to verify fractional Omega and independent F/A/S stat rolls.
local grades = environment(true)
grades.setRolls({0.99996, 0, 0.997, 0.9998})
local graded = grades.call("Summon", 1).Summoned[1]
assert(graded.Rarity == "Omega")
assert(graded.StatTiers.Damage == "F" and graded.StatTiers.Range == "A" and graded.StatTiers.SPA == "S")
assert(graded.Stats.Damage == 5 and graded.Stats.Range == 18.5 and graded.Stats.SPA == 2.94)
-- Published mode must retain the original Common pool and not expose Studio pity.
local live = environment(false)
local liveGems = live.player:FindFirstChild("leaderstats"):FindFirstChild("Gems")
liveGems.Value = 100
local published = live.call("Summon", 1)
assert(published.Ok and published.Summoned[1].Rarity == "Common" and published.Data.Pity == nil)
assert(#published.Banner.Odds == 1 and published.Banner.Odds[1].Chance == 100 and published.Banner.Odds[1].Rarity == "Common")
assert(not live.call("StudioAwardXP", {UnitId=published.Summoned[1].Id}).Ok)
assert(not live.call("RerollTrait", {UnitId=published.Summoned[1].Id}).Ok)
-- Exercise the actual integration with a session-store mock, including rejoin and lock loss.
local persistence = environment(true, true)
local pstats = persistence.player:FindFirstChild("leaderstats")
local pgems, pcoins = pstats:FindFirstChild("Gems"), pstats:FindFirstChild("Coins")
assert(pgems.Value == 0 and pcoins.Value == 0) -- isolated saving mode never grants test balances
pgems.Value, pcoins.Value = 5000, 123
local savedPull = persistence.call("Summon", 1)
local savedId = savedPull.Summoned[1].Id
assert(persistence.call("Equip", savedId).Ok)
assert(persistence.call("SetAutoSell", {Rarity="Common", Enabled=true}).Ok)
local savedAuto = persistence.call("Summon", 1)
assert(savedAuto.Ok and savedAuto.Summoned[1].AutoSold and pgems.Value == 4850)
persistence.leave()
local disk = persistence.getSaved()
assert(disk.Gems == 4850 and disk.Coins == 123 and disk.Pity.Legendary == 2 and disk.AutoSell.Common)
assert(#disk.Inventory == 1 and disk.Equipped[1] == savedId)
persistence.join()
local restored = persistence.call("Get")
assert(restored.Ok and #restored.Data.Inventory == 1 and restored.Data.Equipped[1] == savedId)
assert(restored.Data.Pity.Legendary == 2 and restored.Data.AutoSell.Common and pgems.Value == 4850 and pcoins.Value == 123)
assert(persistence.player:FindFirstChild("LobbyEquippedUnits"):FindFirstChild("Slot1").Value == savedId)
assert(persistence.call("StudioAwardXP", {UnitId=savedId}).Ok)
persistence.leave()
local pendingDisk = persistence.getSaved()
pendingDisk.Progress.TraitTokens = 3
pendingDisk.Inventory[1].Trait = "Hunter"
pendingDisk.Inventory[1].PendingTrait = "Warrior"
pendingDisk.Inventory[1].TraitLocked = true
persistence.setSaved(pendingDisk)
persistence.join()
local migratedPending = persistence.call("Get")
assert(migratedPending.Data.Inventory[1].Trait == "Hunter" and migratedPending.Data.Inventory[1].PendingTrait == nil)
assert(migratedPending.Data.Progress.TraitTokens == 4 and migratedPending.Data.Inventory[1].TraitLocked)
assert(persistence.player:GetAttribute("LobbyTraitTokens") == 4)
local newRoll = persistence.call("RerollTrait", {UnitId=savedId})
assert(newRoll.Ok and newRoll.RolledTrait == "Adept" and newRoll.Data.Progress.TraitTokens == 3)
assert(newRoll.Data.Inventory[1].TraitLocked == nil and persistence.player:GetAttribute("LobbyTraitTokens") == 3)
persistence.leave()
persistence.join()
local restoredTrait = persistence.call("Get")
assert(restoredTrait.Data.Inventory[1].Trait == "Adept")
assert(restoredTrait.Data.Inventory[1].Level == 2 and restoredTrait.Data.Inventory[1].XP == 150)
assert(restoredTrait.Data.Progress.Level == 2 and restoredTrait.Data.Progress.XP == 150 and restoredTrait.Data.Progress.TraitTokens == 3)
persistence.loseSession()
assert(persistence.player.Kicked and not persistence.call("Summon", 1).Ok)
-- Existing version-one profiles without progression fields migrate without losing units.
local legacy = environment(true, true)
legacy.player:FindFirstChild("leaderstats"):FindFirstChild("Gems").Value = 100
local legacyPull = legacy.call("Summon", 1)
assert(legacyPull.Ok)
legacy.leave()
local legacyDisk = legacy.getSaved()
legacyDisk.Progress = nil
legacyDisk.Inventory[1].XP = nil
legacy.setSaved(legacyDisk)
legacy.join()
local migrated = legacy.call("Get")
assert(migrated.Ok and migrated.Data.Inventory[1].Id == legacyPull.Summoned[1].Id)
assert(migrated.Data.Inventory[1].XP == 0 and migrated.Data.Progress.Level == 1 and migrated.Data.Progress.TraitTokens == 0)
legacy.leave()
assert(legacy.getSaved().Inventory[1].XP == 0 and legacy.getSaved().Progress.Level == 1)

-- Studio saving must fail closed instead of silently using ProfileStore's in-memory fallback.
local noApi = environment(true, true, "NoAccess")
assert(noApi.player.Kicked and not noApi.call("Get").Ok)
-- Unknown/corrupt versions must not be replaced with fresh data.
local bad = persistence.getSaved(); bad.SchemaVersion = 999; bad.Gems = 321
persistence.leave(); persistence.setSaved(bad); persistence.player.Kicked = nil; persistence.join()
assert(persistence.player.Kicked and not persistence.call("Summon", 1).Ok)
assert(persistence.getSaved().SchemaVersion == 999 and persistence.getSaved().Gems == 321)
print("UnitServer mock tests passed: validation, summon, equip, sell, auto-sell, 5000 pity pulls, grades, capacity, throttle, live mode, save/rejoin and session loss")
