local RS = game:GetService("ReplicatedStorage")
local Preview = {}
function Preview.new(panel)
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "AircraftPreview"
	viewport.LayoutOrder = 2
	viewport.Size = UDim2.new(1, 0, 0, 105)
	viewport.BackgroundColor3 = Color3.fromRGB(28, 42, 55)
	viewport.BorderSizePixel = 0
	viewport.LightColor = Color3.fromRGB(242, 236, 215)
	viewport.Ambient = Color3.fromRGB(162, 186, 202)
	viewport.LightDirection = Vector3.new(-0.6, -1, -0.4)
	viewport.Parent = panel
	local camera = Instance.new("Camera")
	camera.FieldOfView = 36
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local current, copy
	return function(id)
		viewport.Visible = id ~= nil
		if id == current then
			return
		end
		current = id
		if copy then
			copy:Destroy()
			copy = nil
		end
		local assets = RS:FindFirstChild("Assets")
		local fleet = assets and assets:FindFirstChild("Aircraft")
		local source = fleet and id and fleet:FindFirstChild(id)
		if not source then
			return
		end
		copy = source:Clone()
		copy.Parent = viewport
		local box, size = copy:GetBoundingBox()
		local center = box.Position
		local radius = math.max(size.X, size.Z)
		camera.CFrame = CFrame.lookAt(center + Vector3.new(0.67, 0.47, -0.74) * radius * 1.35, center)
	end
end
