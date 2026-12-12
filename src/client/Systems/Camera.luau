-- Chase and cockpit camera for the local player's aircraft. C toggles between them.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local SMOOTHING = 8 -- higher = chase camera follows rotation more tightly

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Controls = require(script.Parent.Controls)
local orbit = Vector2.zero
local cockpit = false
local smoothRotation = CFrame.identity
local sizedModel: Model? = nil
local size = Vector3.one

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.C then
		cockpit = not cockpit
	end
end)

RunService:BindToRenderStep("AircraftCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local folder = workspace:FindFirstChild("Aircraft")
	local model = folder and folder:FindFirstChild(tostring(player.UserId))
	local body = model and model:FindFirstChild("Body")
	if not (model and model:GetAttribute("Pilot") == player.UserId and body and body:IsA("BasePart")) then
		camera.CameraType = Enum.CameraType.Custom
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			camera.CameraSubject = h
		end
		sizedModel = nil
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	if sizedModel ~= model then
		sizedModel = model :: Model
		size = (model :: Model):GetExtentsSize()
		smoothRotation = body.CFrame.Rotation
	end

	for _, name in { "Engine", "Propeller", "Afterburner" } do
		local sound = body:FindFirstChild(name)
		if sound then
			local filter = sound:FindFirstChild("CabinEQ")
			if not filter then
				filter = Instance.new("EqualizerSoundEffect")
				filter.Name = "CabinEQ"
				filter.HighGain = -14
				filter.MidGain = -5
				filter.Parent = sound
			end
			filter.Enabled = cockpit
		end
	end
	if cockpit then
		local seat = body:FindFirstChild("Cockpit")
		camera.CFrame = if seat and seat:IsA("Attachment")
			then seat.WorldCFrame
			else body.CFrame * CFrame.new(0, size.Y * 0.3, -size.Z * 0.25)
	else
		local direction = Controls.direction()
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) then
			orbit += UserInputService:GetMouseDelta() * 0.004
			orbit = Vector2.new(orbit.X, math.clamp(orbit.Y, -1.3, 1.3))
		else
			orbit = Vector2.zero
		end
		local view = CFrame.lookAlong(Vector3.zero, direction) * CFrame.fromOrientation(-orbit.Y, -orbit.X, 0)
		smoothRotation = smoothRotation:Lerp(view, 1 - math.exp(-SMOOTHING * dt))
		camera.CFrame = CFrame.new(body.Position)
			* smoothRotation
			* CFrame.new(0, size.Y * 0.5 + 3, size.Z * 0.9 + 15)
			* CFrame.Angles(math.rad(-5), 0, 0)
	end
end)

return {}
