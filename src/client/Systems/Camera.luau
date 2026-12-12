-- Chase and cockpit camera for the local player's aircraft. C toggles between them.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local SMOOTHING = 8 -- higher = chase camera follows rotation more tightly
local IDLE_VIEW = CFrame.lookAt(Vector3.new(0, 300, 600), Vector3.zero) -- shortcut: fixed view when not flying, use a base view once the map exists

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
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
	camera.CameraType = Enum.CameraType.Scriptable
	local folder = workspace:FindFirstChild("Aircraft")
	local model = folder and folder:FindFirstChild(tostring(player.UserId))
	local body = model and model:FindFirstChild("Body")
	if not (model and body and body:IsA("BasePart")) then
		camera.CFrame = IDLE_VIEW
		return
	end
	if sizedModel ~= model then
		sizedModel = model :: Model
		size = (model :: Model):GetExtentsSize()
		smoothRotation = body.CFrame.Rotation
	end

	if cockpit then
		local seat = body:FindFirstChild("Cockpit")
		camera.CFrame = if seat and seat:IsA("Attachment")
			then seat.WorldCFrame
			else body.CFrame * CFrame.new(0, size.Y * 0.3, -size.Z * 0.25)
	else
		smoothRotation = smoothRotation:Lerp(body.CFrame.Rotation, 1 - math.exp(-SMOOTHING * dt))
		camera.CFrame = CFrame.new(body.Position)
			* smoothRotation
			* CFrame.new(0, size.Y * 0.5 + 3, size.Z * 0.9 + 15)
			* CFrame.Angles(math.rad(-5), 0, 0)
	end
end)

return {}
