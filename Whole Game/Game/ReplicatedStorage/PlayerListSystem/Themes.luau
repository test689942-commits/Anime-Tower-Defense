--!strict
-- Gradient theme registry and color sampling helpers.
-- Add new themes to `Themes.Presets` using `define(...)`.

export type AnimStyle =
	"Wave"
	| "Bounce"
	| "Float"
	| "Pulse"
	| "Wiggle"
	| "Jitter"
	| "Swing"
	| "Ripple"
	| "None"

export type Theme = {
	Name: string,
	Colors: { Color3 },
	OutlineDarkness: number,
	AnimStyle: AnimStyle,
	Amplitude: number,
	WaveSpeed: number,
	PhaseStep: number,
	GradientSpeed: number,
	Sparkles: boolean,
}

type ThemeInput = {
	Colors: { string },
	Anim: AnimStyle?,
	Darkness: number?,
	Amplitude: number?,
	Speed: number?,
	Phase: number?,
	GradSpeed: number?,
	Sparkles: boolean?,
}

local OUTLINE_DARK = Color3.fromRGB(14, 10, 22)
local WHITE = Color3.new(1, 1, 1)

local function toColors(hexList: { string }): { Color3 }
	local out = table.create(#hexList)
	for i, hex in ipairs(hexList) do
		out[i] = Color3.fromHex(hex)
	end
	return out
end

local function define(name: string, spec: ThemeInput): Theme
	return {
		Name = name,
		Colors = toColors(spec.Colors),
		OutlineDarkness = spec.Darkness or 0.68,
		AnimStyle = spec.Anim or "Wave",
		Amplitude = if spec.Amplitude ~= nil then spec.Amplitude else 2.4,
		WaveSpeed = if spec.Speed ~= nil then spec.Speed else 4.2,
		PhaseStep = if spec.Phase ~= nil then spec.Phase else 0.54,
		GradientSpeed = if spec.GradSpeed ~= nil then spec.GradSpeed else 0.28,
		Sparkles = if spec.Sparkles ~= nil then spec.Sparkles else true,
	}
end

local Themes = {}

Themes.Presets = {
	-- Cosmic & Mythic
	CosmicNebula   = define("CosmicNebula",   { Colors = { "E8C4FF", "FF52C8", "8E54FF", "4CE8FF" }, Anim = "Float",  Speed = 3.8 }),
	Supernova      = define("Supernova",      { Colors = { "FFFFFF", "FFE066", "FF6A3D", "FF3DC8", "5CA8FF" }, Anim = "Ripple", Amplitude = 2.6, Speed = 4.4, GradSpeed = 0.34 }),
	VoidEclipse    = define("VoidEclipse",    { Colors = { "F0EAFF", "FF3B6B", "9B4DFF", "5E72FF" }, Anim = "Pulse",  Darkness = 0.72, Amplitude = 2.5, GradSpeed = 0.30 }),
	GalacticAurora = define("GalacticAurora", { Colors = { "6BFFDC", "4DA6FF", "A864FF", "FF7CE5" }, Anim = "Wave",   Speed = 4.0 }),
	StarlightGold  = define("StarlightGold",  { Colors = { "FFF9C4", "FFD859", "FF8CC6", "82C8FF" }, Anim = "Swing",  Amplitude = 2.3, Speed = 3.8, GradSpeed = 0.26 }),
	CrimsonPhoenix = define("CrimsonPhoenix", { Colors = { "FFF3B0", "FFAD33", "FF453A", "E62E8A" }, Anim = "Bounce", Darkness = 0.70, Amplitude = 2.7, Speed = 4.4, GradSpeed = 0.30 }),
	AbyssalFrost   = define("AbyssalFrost",   { Colors = { "E6FBFF", "7CEEFF", "3B9EFF", "7D6BFF" }, Anim = "Float",  Darkness = 0.70, Amplitude = 2.2, Speed = 3.5, GradSpeed = 0.24 }),
	EmeraldDragon  = define("EmeraldDragon",  { Colors = { "D4FF8A", "36F29B", "24E0D8", "64C2FF" }, Anim = "Wiggle", Darkness = 0.70, Amplitude = 2.3, Speed = 4.1 }),

	-- Color Hunt Vibrant
	HyperPop       = define("HyperPop",       { Colors = { "63C8FF", "4DFFBE", "FDFFB8", "FF47D6" }, Anim = "Wave",   Amplitude = 2.5, Speed = 4.4, GradSpeed = 0.30 }),
	NeonTwilight   = define("NeonTwilight",   { Colors = { "FFCF00", "FF3D8B", "D152FF", "00E6BE" }, Anim = "Bounce", Amplitude = 2.7, GradSpeed = 0.32 }),
	SolarBlaze     = define("SolarBlaze",     { Colors = { "FFF099", "FFC824", "FF7624", "FF3D64" }, Anim = "Ripple", Darkness = 0.70, Amplitude = 2.6 }),
	ElectricDusk   = define("ElectricDusk",   { Colors = { "FF9452", "FF3678", "C452FF", "6694FF" }, Anim = "Swing",  Speed = 4.0 }),
	CyberAurora    = define("CyberAurora",    { Colors = { "98F5E8", "5AD4FF", "D864FF", "FF6BB8" }, Anim = "Float",  Amplitude = 2.3, Speed = 3.6, GradSpeed = 0.26 }),
	TropicalPrism  = define("TropicalPrism",  { Colors = { "2CE4FF", "FFE84D", "FF7B3D", "FF3B80" }, Anim = "Pulse",  Amplitude = 2.5, Speed = 4.4, GradSpeed = 0.30 }),
	PeachHorizon   = define("PeachHorizon",   { Colors = { "FFF0BE", "FFD6A6", "FFB099", "FF88B8" }, Anim = "Wiggle", Darkness = 0.70, Amplitude = 2.2, Speed = 3.8, GradSpeed = 0.24 }),

	-- Classic Pastels & Neons
	SakuraPink     = define("SakuraPink",     { Colors = { "FFBCEB", "FF70C8", "BA7CFF", "FF98E0" }, Anim = "Wave" }),
	SunsetGold     = define("SunsetGold",     { Colors = { "FFE66C", "FF9E6C", "EA7CE2", "B48CFF" }, Anim = "Ripple", Amplitude = 2.6, Speed = 4.0, GradSpeed = 0.26 }),
	IceLavender    = define("IceLavender",    { Colors = { "94B8FF", "CCBAFF", "F2F8FF", "A8D6FF" }, Anim = "Float",  Darkness = 0.70, Amplitude = 2.2, Speed = 3.4, GradSpeed = 0.24 }),
	NeonMint       = define("NeonMint",       { Colors = { "CEFF7A", "5CEA7E", "38CC6C", "96FF92" }, Anim = "Pulse",  Darkness = 0.70, Speed = 4.4, GradSpeed = 0.30 }),
	CyberCyan      = define("CyberCyan",      { Colors = { "7AF8FF", "58B6FF", "C286FF", "6AE0FF" }, Anim = "Bounce", Amplitude = 2.6, GradSpeed = 0.30 }),
	Rainbow        = define("Rainbow",        { Colors = { "FF80A8", "FFD670", "7CF594", "74DCFF", "BA8AFF" }, Anim = "Jitter", Speed = 4.5, Phase = 0.58, GradSpeed = 0.35 }),
	Default        = define("Default",        { Colors = { "FFFFFF", "E0E6F2" }, Anim = "None", Darkness = 0.78, Amplitude = 0, Speed = 0, GradSpeed = 0, Sparkles = false }),
} :: { [string]: Theme }

Themes.Order = {
	"CosmicNebula", "Supernova", "VoidEclipse", "GalacticAurora",
	"StarlightGold", "CrimsonPhoenix", "AbyssalFrost", "EmeraldDragon",
	"HyperPop", "NeonTwilight", "SolarBlaze", "ElectricDusk",
	"CyberAurora", "TropicalPrism", "PeachHorizon",
	"SakuraPink", "SunsetGold", "IceLavender", "NeonMint", "CyberCyan", "Rainbow",
}

function Themes.Get(name: string?): Theme
	if name and Themes.Presets[name] then
		return Themes.Presets[name]
	end
	return Themes.Presets.CosmicNebula
end

function Themes.ByIndex(index: number): Theme
	local key = Themes.Order[((index - 1) % #Themes.Order) + 1]
	return Themes.Presets[key]
end

function Themes.Darken(color: Color3, amount: number): Color3
	return color:Lerp(OUTLINE_DARK, amount)
end

function Themes.Brighten(color: Color3, amount: number): Color3
	return color:Lerp(WHITE, amount)
end

function Themes.Sample(colors: { Color3 }, t: number): Color3
	local count = #colors
	if count == 0 then
		return WHITE
	elseif count == 1 then
		return colors[1]
	end
	local scaled = (t % 1) * count
	local idx = math.floor(scaled)
	return colors[(idx % count) + 1]:Lerp(colors[((idx + 1) % count) + 1], scaled - idx)
end

function Themes.ToColorSequence(colors: { Color3 }): ColorSequence
	local count = #colors
	if count <= 1 then
		return ColorSequence.new(colors[1] or WHITE)
	end
	local points = table.create(count)
	for i = 1, count do
		points[i] = ColorSequenceKeypoint.new((i - 1) / (count - 1), colors[i])
	end
	return ColorSequence.new(points)
end

return Themes
