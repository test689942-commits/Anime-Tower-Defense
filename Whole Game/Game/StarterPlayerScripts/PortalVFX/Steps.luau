--// Variables \\--

local Textures = require(script.Parent.Textures)

--// Functions \\--

local function partName(object)
	local part = object:FindFirstAncestorWhichIsA("BasePart")
	return part and part.Name
end

local function isOn(...)
	local names = { ... }

	return function(object)
		return table.find(names, partName(object)) ~= nil
	end
end

local function isKind(name, className)
	return function(object)
		return partName(object) == name and object:IsA(className)
	end
end

local function isTextured(name, textureName, matches)
	return function(object)
		if partName(object) ~= name or object:IsA("SurfaceGui") then
			return false
		end

		return (object.Texture == Textures[textureName].id) == matches
	end
end

local centerFlash = isKind("Center", "ParticleEmitter")
local gather = isOn("Gather")
local backBurst = isTextured("Back", "glow", false)
local tear = isOn("Tear")
local hole = isOn("Portal")
local halo = isTextured("Back", "glow", true)
local streamBeams = isKind("Center", "Beam")
local streamParticles = isOn("Stream")

--// Steps \\--

return {
	{ name = "Sky and ground beams", from = 0, to = 28, shows = function(object)
		return streamBeams(object) or streamParticles(object)
	end },
	{ name = "Center flash", from = 2, to = 30, shows = function(object)
		return centerFlash(object) or gather(object)
	end },
	{ name = "Opening burst", from = 16, to = 40, shows = function(object)
		return backBurst(object) or tear(object)
	end },
	{ name = "Space inside the portal", from = 14, to = 123, shows = function(object)
		return hole(object) or halo(object)
	end },
	{ name = "Lightning edge", from = 14, to = 123, shows = isOn("Edge") },
	{ name = "Edge smoke", from = 17, to = 125, shows = isTextured("Rim", "glow", false) },
	{ name = "Edge sparks", from = 18, to = 140, shows = isTextured("Rim", "glow", true) },
	{ name = "Flames", from = 17, to = 132, shows = isTextured("Loops", "beamSmoke", true) },
	{ name = "Light loops", from = 17, to = 132, shows = isTextured("Loops", "beamSoft", true) },
	{ name = "Floating rocks", from = 24, to = 135, shows = isOn("Rock") },
	{ name = "Specks pulled in", from = 21, to = 145, shows = isOn("Specks") },
	{ name = "Floor light and ripples", from = 0, to = 145, shows = isOn("Floor") },
	{ name = "Closing pull", from = 123, to = 145, shows = isOn("Pull") },
	{ name = "Final burst", from = 131, to = 150, shows = isOn("Ball", "Dust") },
}
