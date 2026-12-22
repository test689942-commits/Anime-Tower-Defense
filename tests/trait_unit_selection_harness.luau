local selectionModule=assert(loadstring(SOURCE))()
local views, selected={}, {}
local navigation={Show=function(name) table.insert(views, name) end}
local selection=selectionModule.new(navigation, function(unitId) table.insert(selected, unitId) end)
assert(not selection.Choose("ordinary-click") and #selected == 0)
selection.Open()
assert(views[1] == "Units")
assert(selection.Choose("copy-2"))
assert(selected[1] == "copy-2" and views[2] == "Traits")
assert(not selection.Choose("other") and #selected == 1)
selection.Open(); selection.Cancel()
assert(not selection.Choose("cancelled") and #selected == 1 and #views == 3)
print("Trait selection opens Units, returns the selected copy, and cancels cleanly")
