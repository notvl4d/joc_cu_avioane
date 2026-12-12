local systems = script.Parent:WaitForChild("Systems")
require(systems.Flight)
require(systems.Camera)
local input = game:GetService("UserInputService")
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
input.InputBegan:Connect(function(key, used)
	if not used and key.KeyCode == Enum.KeyCode.X then
		remotes.LeaveAircraft:FireServer()
	end
end)
