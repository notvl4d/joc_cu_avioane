local input = game:GetService("UserInputService")
local Controls = { sensitivity = 1 }
local heading, elevation = 0, 0
function Controls.reset(look)
	heading = math.atan2(-look.X, -look.Z)
	elevation = math.asin(math.clamp(look.Y, -1, 1))
end
function Controls.direction()
	return CFrame.fromOrientation(elevation, heading, 0).LookVector
end
input.InputChanged:Connect(function(event)
	if
		input.MouseBehavior == Enum.MouseBehavior.LockCenter
		and event.UserInputType == Enum.UserInputType.MouseMovement
		and not input:IsKeyDown(Enum.KeyCode.LeftAlt)
		and not input:GetFocusedTextBox()
	then
		heading -= event.Delta.X * 0.0025 * Controls.sensitivity
		elevation = math.clamp(elevation - event.Delta.Y * 0.0025 * Controls.sensitivity, -1.47, 1.47)
	end
end)
local function key(k)
	return if input:IsKeyDown(k) and not input:GetFocusedTextBox() then 1 else 0
end
function Controls.read(rotation)
	local k = Enum.KeyCode
	local target = rotation:VectorToObjectSpace(Controls.direction())
	local yaw = math.atan2(target.X, -target.Z)
	local bank = math.asin(math.clamp(-rotation.RightVector.Y, -1, 1))
	return {
		pitch = math.clamp(math.atan2(target.Y, -target.Z) * 2, -1, 1),
		roll = math.clamp(yaw * 1.6 - bank * 0.9 + key(k.D) - key(k.A), -1, 1),
		yaw = math.clamp(yaw * 2, -1, 1),
		throttle = key(k.W) - key(k.S),
		boost = key(k.LeftShift) > 0,
	}
end
input.InputBegan:Connect(function(event, used)
	if used or input.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		return
	end
	if event.KeyCode == Enum.KeyCode.LeftBracket then
		Controls.sensitivity = math.max(0.25, Controls.sensitivity - 0.25)
	elseif event.KeyCode == Enum.KeyCode.RightBracket then
		Controls.sensitivity = math.min(3, Controls.sensitivity + 0.25)
	end
end)
return Controls
