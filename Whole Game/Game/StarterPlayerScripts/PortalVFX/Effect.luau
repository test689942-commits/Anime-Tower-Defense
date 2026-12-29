-- Runs the effect. All times are in frames, at 30 frames per second.
local RunService = game:GetService("RunService")

local Emit = require(script.Parent.Emit)
local Night = require(script.Parent.Night)
local Rip = require(script.Parent.Rip)
local Space = require(script.Parent.Space)
local Sounds = require(script.Parent.Sounds)
local Stages = script.Parent.Stages

local FPS = 30
local LENGTH = 150
local OPEN, CLOSE, BURST = 17, 123, 134

local HEIGHT = 6.4
local TURN_SPEED = 7
local MAX_LAG = 1.2
local MAX_LEAN = 0.95

local ease = Emit.ease

local Effect = {}

-- how far the portal is open on each axis
local function getOpening(frame)
	if frame < CLOSE then
		local height = ease(OPEN - 3, OPEN + 3, frame)
		local width = 0
		if frame >= OPEN - 3 then
			local t = math.clamp((frame - OPEN) / 13, 0, 1)
			width = 0.05 + 0.95 * (1 - math.exp(-5.5 * t) * math.cos(t * 7.5))
		end
		local breathe = 1 + 0.02 * math.sin(frame * 0.35)
		return Vector2.new(math.max(width * breathe, 0), height / breathe)
	end

	local t = math.clamp((frame - CLOSE) / (BURST - CLOSE), 0, 1)
	if t < 0.25 then
		return Vector2.one * (1 + 0.09 * math.sin(t / 0.25 * math.pi / 2))
	end
	return Vector2.one * 1.09 * (1 - ((t - 0.25) / 0.75) ^ 2.2)
end

local function createStage(folder, cframe)
	local stage = {
		OPEN = OPEN,
		CLOSE = CLOSE,
		BURST = BURST,
		folder = folder,
		emitters = {},
		bursts = {},
		updates = {},
		parts = {},
	}

	-- upright parts only turn left and right, tilted parts also lean towards the camera
	function stage.addPart(name, offset, size)
		local part = Emit.part(folder, name, size)
		table.insert(stage.parts, { part = part, offset = CFrame.new(0, HEIGHT, 0) * offset })
		return part
	end
	function stage.addTiltedPart(name, offset, size)
		local part = Emit.part(folder, name, size)
		table.insert(stage.parts, { part = part, offset = offset, tilted = true })
		return part
	end

	function stage.emitDuring(emitter, from, to)
		table.insert(stage.emitters, { emitter = emitter, from = from, to = to })
	end
	function stage.emitAt(emitter, frame, count)
		table.insert(stage.bursts, { emitter = emitter, frame = frame, count = count })
	end
	function stage.onUpdate(callback)
		table.insert(stage.updates, callback)
	end

	local _, startYaw = cframe:ToOrientation()
	function stage.faceCamera()
		local yaw, lean = startYaw, 0

		local upright = CFrame.new(cframe.Position) * CFrame.Angles(0, yaw, 0)
		stage.center = upright * CFrame.new(0, HEIGHT, 0) * CFrame.Angles(lean, 0, 0)
		stage.turn, stage.lean = yaw - startYaw, -lean
		for _, item in stage.parts do
			item.part.CFrame = (if item.tilted then stage.center else upright) * item.offset
		end
	end

	return stage
end

local function build(folder, cframe)
	local stage = createStage(folder, cframe)
	local rip = Rip.new(folder)
	local space = Space.new(folder, rip)
	stage.rip = rip
	table.insert(stage.parts, { part = rip.part, offset = CFrame.identity, tilted = true })
	table.insert(stage.parts, { part = space.part, offset = CFrame.Angles(0, math.pi, 0), tilted = true })
	stage.faceCamera()

	stage.onUpdate(function(frame, t)
		stage.opening = getOpening(frame)
		rip:update(stage.opening, t)
		local eye = space.part.CFrame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position)
		if not stage.hideSpace then
			space:update(rip, t, eye, ease(CLOSE + 3, BURST, frame) * 0.85, stage.turn, stage.lean)
		end
	end)

	require(Stages.Start)(stage)
	require(Stages.Portal)(stage)
	require(Stages.Floor)(stage)
	require(Stages.Finish)(stage)
	stage.faceCamera(0)
	return stage
end

-- cframe: a point on the ground, looking away from the camera
function Effect.play(cframe, onFinished, step, looped)
	local folder = Instance.new("Folder")
	folder.Name = "PortalVFX"
	folder.Parent = workspace

	local stage = build(folder, cframe)
	local firstFrame = if step then step.from else 0
	local lastFrame = if step then step.to else LENGTH
	local startTime = os.clock() + 0.1 - firstFrame / FPS
	local hiddenBeams = {}
	local sounds = Sounds.new(cframe.Position + Vector3.new(0, HEIGHT, 0))
	local holdFrame = step and step.hold
	local releasedAt

	if step then
		for _, list in { stage.emitters, stage.bursts } do
			for i = #list, 1, -1 do
				if not step.shows(list[i].emitter) then
					table.remove(list, i)
				end
			end
		end

		for _, object in folder:GetDescendants() do
			if object:IsA("SurfaceGui") and not step.shows(object) then
				object.Enabled = false
				stage.hideSpace = true
			elseif object:IsA("Beam") and not step.shows(object) then
				if object.Parent.Name == "Edge" then
					object.Enabled = false
					stage.rip.skipLightning = true
				else
					table.insert(hiddenBeams, object)
				end
			end
		end
	end
	local connection

	local function stop()
		if not connection then
			return
		end
		connection:Disconnect()
		connection = nil
		folder:Destroy()
		sounds.stop()
		Night.stop()
		onFinished()
	end

	Night.start()
	connection = RunService.PreRender:Connect(function(dt)
		local elapsed = math.max((os.clock() - startTime) * FPS, firstFrame)
		local frame = elapsed
		if holdFrame then
			if releasedAt and elapsed >= releasedAt then
				frame = CLOSE - 1 + elapsed - releasedAt
			else
				frame = math.min(elapsed, holdFrame)
			end
		end
		local time = if holdFrame then elapsed / FPS else frame / FPS
		if frame >= lastFrame then
			if not looped then
				stop()
				return
			end
			startTime = os.clock() - firstFrame / FPS
			frame = firstFrame
			for _, item in stage.bursts do
				item.done = false
			end
		end

		stage.faceCamera()
		sounds.update(frame)
		for _, item in stage.emitters do
			item.emitter.Enabled = frame >= item.from and frame < item.to
		end
		for _, item in stage.bursts do
			if not item.done and frame >= item.frame then
				item.done = true
				item.emitter:Emit(item.count)
			end
		end
		for _, update in stage.updates do
			update(frame, time)
		end
		for _, beam in hiddenBeams do
			beam.Enabled = false
		end
	end)

	local function release()
		if holdFrame and not releasedAt then
			releasedAt = math.max((os.clock() - startTime) * FPS, holdFrame)
		end
	end

	return { stop = stop, release = release }
end

return Effect
