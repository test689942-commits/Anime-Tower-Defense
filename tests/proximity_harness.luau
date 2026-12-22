local root = {Position={X=0, Y=0, Z=0}, IsA=function(_, class) return class == "BasePart" end}
local humanoid = {Health=100}
local character = {
    FindFirstChild=function(_, name) if name == "HumanoidRootPart" then return root end end,
    FindFirstChildOfClass=function(_, class) if class == "Humanoid" then return humanoid end end,
}
local player = {Character=character}
local function pad(positionX)
    return {
        Size={X=4, Y=1, Z=4},
        CFrame={PointToObjectSpace=function(_, position) return {X=position.X-positionX, Y=position.Y, Z=position.Z} end},
        IsA=function(_, class) return class == "BasePart" end,
    }
end
local pads = {Summon=pad(0), Traits=pad(30)}
local folder = {FindFirstChild=function(_, name) return pads[name] end}
local threads = {}
local env=setmetatable({
    game={GetService=function(_, name) assert(name == "Players"); return {LocalPlayer=player} end},
    workspace={FindFirstChild=function(_, name) if name == "LobbyTeleportPoints" then return folder end end},
    Vector2={new=function(x, y) return {Magnitude=math.sqrt(x*x + y*y)} end},
    task={spawn=function(fn) table.insert(threads, coroutine.create(fn)) end, wait=function() coroutine.yield() end},
}, {__index=getfenv()})
local chunk=assert(loadstring(SOURCE)); setfenv(chunk, env)
local proximity=chunk()
local opened={}
local navigation={Show=function(name) table.insert(opened, name) end}
local frames={Parent=true}
proximity.Start(frames, navigation, "Summon")
proximity.Start(frames, navigation, "Traits")
local function step()
    for _, thread in ipairs(threads) do
        local success, reason = coroutine.resume(thread)
        assert(success, tostring(reason))
    end
end
step(); assert(#opened == 1 and opened[1] == "Summon")
root.Position.X=30; step(); assert(#opened == 2 and opened[2] == "Traits")
step(); assert(#opened == 2)
root.Position.X=50; step(); root.Position.X=30; step()
assert(#opened == 3 and opened[3] == "Traits")
humanoid.Health=0; step(); humanoid.Health=100; step()
assert(#opened == 4 and opened[4] == "Traits")
root.Position.X=0; step(); assert(#opened == 5 and opened[5] == "Summon")
print("Summon and Traits pads open independently on entry and re-entry")
