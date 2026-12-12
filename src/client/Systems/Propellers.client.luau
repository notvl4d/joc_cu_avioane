local run = game:GetService("RunService")
local folder = workspace:WaitForChild("Aircraft")
local motors = {}
local function register(item)
	if item:IsA("Motor6D") and item.Name == "PropellerMotor" then
		motors[item] = item:FindFirstAncestorOfClass("Model")
	end
end
folder.DescendantAdded:Connect(register)
folder.DescendantRemoving:Connect(function(item)
	motors[item] = nil
end)
for _, item in folder:GetDescendants() do
	register(item)
end
run.PreSimulation:Connect(function(dt)
	for motor, model in motors do
		if model:GetAttribute("EngineOn") then
			motor.Transform *= CFrame.Angles(0, 0, dt * (18 + 22 * (model:GetAttribute("Power") or 0)))
		end
	end
end)
