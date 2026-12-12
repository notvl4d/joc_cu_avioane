-- Keyboard + mouse input. The mouse acts as a spring-loaded stick: move it to deflect, it re-centres when still.
local UserInputService = game:GetService("UserInputService")

local SENSITIVITY = 0.004 -- stick travel per pixel of mouse movement
local STICK_RETURN = 1.5 -- re-centring speed, per second

local stick = Vector2.zero

UserInputService.InputChanged:Connect(function(input)
	if
		input.UserInputType == Enum.UserInputType.MouseMovement
		and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
	then
		local moved = stick + Vector2.new(input.Delta.X, -input.Delta.Y) * SENSITIVITY
		stick = Vector2.new(math.clamp(moved.X, -1, 1), math.clamp(moved.Y, -1, 1))
	end
end)

local function key(code: Enum.KeyCode): number
	return if UserInputService:IsKeyDown(code) then 1 else 0
end

local Controls = {}

function Controls.read(dt: number)
	stick *= math.exp(-STICK_RETURN * dt)
	if UserInputService:GetFocusedTextBox() then -- typing in chat
		return { pitch = stick.Y, roll = stick.X, yaw = 0, throttle = 0 }
	end
	local K = Enum.KeyCode
	return {
		pitch = math.clamp(stick.Y + key(K.Up) - key(K.Down), -1, 1),
		roll = math.clamp(stick.X + key(K.Right) - key(K.Left), -1, 1),
		yaw = key(K.D) - key(K.A),
		throttle = key(K.W) - key(K.S),
	}
end

return Controls
