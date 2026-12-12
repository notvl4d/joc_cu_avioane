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
local player = game:GetService("Players").LocalPlayer
local firing = false
local selectKeys = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4 }
input.InputBegan:Connect(function(event, used)
	local plane = workspace.Aircraft:FindFirstChild(tostring(player.UserId))
	if used or not plane or plane:GetAttribute("Pilot") ~= player.UserId then
		return
	end
	local k = event.KeyCode
	if event.UserInputType == Enum.UserInputType.MouseButton1 and not firing then
		firing = true
		repeat
			remotes.Fire:FireServer("Gun")
			task.wait(0.18)
		until not firing or not plane.Parent or plane:GetAttribute("Pilot") ~= player.UserId
		firing = false
	elseif k == Enum.KeyCode.F then
		remotes.Fire:FireServer("Store")
	elseif k == Enum.KeyCode.R then
		remotes.RequestLock:FireServer()
	elseif k == Enum.KeyCode.Q or k == Enum.KeyCode.E then
		remotes.Countermeasure:FireServer(if k == Enum.KeyCode.Q then "Flares" else "Chaff")
	elseif selectKeys[k] then
		remotes.SelectWeapon:FireServer(selectKeys[k])
	end
end)
input.InputEnded:Connect(function(event)
	if event.UserInputType == Enum.UserInputType.MouseButton1 then
		firing = false
	end
end)
input.WindowFocusReleased:Connect(function()
	firing = false
end)
