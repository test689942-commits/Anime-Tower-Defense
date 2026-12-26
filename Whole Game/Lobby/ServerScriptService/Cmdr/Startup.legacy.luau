local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cmdr = require(ReplicatedStorage.Utils.Cmdr)

local hooks = script.Parent.Hooks

Cmdr:RegisterDefaultCommands()
Cmdr:RegisterHooksIn(hooks)