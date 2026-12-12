local Radar = {}
function Radar.new(gui)
	local scope = Instance.new("Frame")
	scope.Name = "Radar"
	scope.AnchorPoint = Vector2.new(1, 1)
	scope.Position = UDim2.new(1, -18, 1, -94)
	scope.Size = UDim2.fromOffset(168, 168)
	scope.BackgroundColor3 = Color3.fromRGB(13, 36, 39)
	scope.BackgroundTransparency = 0.13
	scope.Visible = false
	scope.Parent = gui
	local function label(parent, text, color, size)
		local l = Instance.new("TextLabel")
		l.Text = text
		l.Font = Enum.Font.Code
		l.TextSize = size
		l.TextColor3 = color
		l.BackgroundTransparency = 1
		l.Parent = parent
		return l
	end
	local green = Color3.fromRGB(146, 245, 190)
	for _, angle in { 0, 90 } do
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromScale(0.5, 0.5)
		line.Size = UDim2.new(1, 0, 0, 1)
		line.Rotation = angle
		line.BackgroundColor3 = Color3.fromRGB(45, 76, 71)
		line.BorderSizePixel = 0
		line.Parent = scope
	end
	local center = label(scope, "▲", green, 14)
	center.Size = UDim2.fromScale(1, 1)
	local status = label(scope, "", green, 13)
	status.Position = UDim2.fromOffset(-95, -28)
	status.Size = UDim2.fromOffset(264, 24)
	status.TextXAlignment = Enum.TextXAlignment.Right
	local dots = {}
	return function(plane, contacts)
		scope.Visible = plane ~= nil
		for _, dot in dots do
			dot.Visible = false
		end
		if not plane then
			return
		end
		status.Text = (if plane:GetAttribute("MissileWarning") then "INCOMING  " else "")
			.. (plane:GetAttribute("SelectedWeapon") or "")
			.. " ×"
			.. (plane:GetAttribute("SelectedWeaponCount") or 0)
			.. "  "
			.. (plane:GetAttribute("LockState") or "")
		for i, c in contacts do
			local dot = dots[i] or label(scope, "", green, 14)
			dots[i] = dot
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Size = UDim2.fromOffset(20, 18)
			dot.Visible = true
			dot.Text = if c.locked then "◎" elseif c.ally then "+" else "◆"
			dot.TextColor3 = if c.ally then green else Color3.fromRGB(255, 157, 92)
			dot.Position = UDim2.fromScale(0.5 + c.x / 11500, 0.5 + c.z / 11500)
		end
	end
end
return Radar
