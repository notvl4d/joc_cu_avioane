-- Local pointer intent; simulation and aircraft position are owned by the server.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Controls = require(script.Parent.Controls)
local player = Players.LocalPlayer
local remotes = RS:WaitForChild("Remotes")
local folder = workspace:WaitForChild("Aircraft")
local current
local elapsed = 0
Run.PreSimulation:Connect(function(dt)
	local model = folder:FindFirstChild(tostring(player.UserId))
	if not model or model:GetAttribute("Pilot") ~= player.UserId or not model.PrimaryPart then
		model = nil
	end
	if model ~= current then
		current = model
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, model == nil)
		end
		if model then
			Controls.reset(model.PrimaryPart.CFrame.LookVector)
		else
			Input.MouseBehavior = Enum.MouseBehavior.Default
		end
	end
	if not current then
		return
	end
	Input.MouseBehavior = Enum.MouseBehavior.LockCenter
	elapsed += dt
	if elapsed < 1 / 24 then
		return
	end
	elapsed = 0
	local c = Controls.read(current.PrimaryPart.CFrame.Rotation)
	remotes.FlightInput:FireServer(c.pitch, c.roll, c.yaw, c.throttle, c.boost)
end)
return {}
