local env = setmetatable({
    game = {GetService = function() return {} end},
    Vector2 = {new = function(x, y) return {X=x, Y=y} end},
    UDim2 = {new = function(xs, xo, ys, yo) return {X={Scale=xs, Offset=xo}, Y={Scale=ys, Offset=yo}} end},
    warn = function() end,
}, {__index=getfenv()})
local chunk = assert(loadstring(SOURCE)); setfenv(chunk, env)
local bars = chunk()
assert(bars.Fraction("0/100 XP") == 0)
assert(math.abs(bars.Fraction("Level 100 (128K/129K)") - 128/129) < 0.00001)
assert(bars.Fraction("<b>1.5m / 3M</b>") == 0.5)
assert(bars.Fraction("1,000/2,000 XP") == 0.5)
assert(bars.Fraction("200 / 100") == 1)
assert(bars.Fraction("0/0") == 0 and bars.Fraction("no XP") == 0)
local callback
local label = {Text="0/100 XP", IsA=function(_, c) return c == "TextLabel" end,
    GetPropertyChangedSignal=function(_, prop) assert(prop == "Text"); return {Connect=function(_, fn) callback=fn end} end}
local fill = {Size=env.UDim2.new(.6, 0, .8, 3), Position=env.UDim2.new(.3, 0, .2, 0), AnchorPoint=env.Vector2.new(.5, .5), IsA=function(_, c) return c == "GuiObject" end}
bars.Bind(label, fill)
assert(fill.Size.X.Scale == 0 and fill.Size.Y.Scale == .8 and fill.Size.Y.Offset == 3)
assert(math.abs(fill.Position.X.Scale) < .00001 and fill.AnchorPoint.X == 0)
label.Text = "Level 100 (128K/129K)"; callback()
assert(math.abs(fill.Size.X.Scale - 128/129) < .00001)
print("XP bars parse displayed values, update on text changes and preserve left edge and height")
