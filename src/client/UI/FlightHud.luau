--!strict
local FlightHud = {}

function FlightHud.new(gui: ScreenGui)
	local panel = Instance.new("Frame")
	panel.Name = "FlightHUD"
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 1, -24)
	panel.Size = UDim2.new(1, -32, 0, 58)
	panel.BackgroundColor3 = Color3.fromRGB(18, 27, 38)
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = gui

	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(620, 58)
	limit.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel

	local metrics = {
		{ name = "SPEED", attribute = "Airspeed", format = "%.0f m/s", scale = 1 },
		{ name = "ALTITUDE", attribute = "Altitude", format = "%.0f m", scale = 1 },
		{ name = "THROTTLE", attribute = "Throttle", format = "%.0f%%", scale = 100 },
		{ name = "G LOAD", attribute = "GForce", format = "%.1f G", scale = 1 },
		{ name = "HEALTH", attribute = "Health", format = "%.0f HP", scale = 1 },
	}

	local values: { TextLabel } = {}
	for index, metric in metrics do
		local column = Instance.new("Frame")
		column.Name = metric.attribute
		column.LayoutOrder = index
		column.Size = UDim2.fromScale(1 / #metrics, 1)
		column.BackgroundTransparency = 1
		column.Parent = panel

		local caption = Instance.new("TextLabel")
		caption.Size = UDim2.new(1, 0, 0, 18)
		caption.Position = UDim2.fromOffset(0, 6)
		caption.BackgroundTransparency = 1
		caption.Font = Enum.Font.GothamMedium
		caption.TextColor3 = Color3.fromRGB(182, 198, 215)
		caption.TextSize = 11
		caption.Text = metric.name
		caption.Parent = column

		local value = caption:Clone()
		value.Size = UDim2.new(1, 0, 0, 24)
		value.Position = UDim2.fromOffset(0, 24)
		value.Font = Enum.Font.GothamBold
		value.TextColor3 = Color3.fromRGB(240, 246, 255)
		value.TextSize = 16
		value.Text = "—"
		value.Parent = column
		values[index] = value
	end

	return function(aircraft: Model?)
		panel.Visible = aircraft ~= nil
		if not aircraft then
			return
		end
		for index, metric in metrics do
			local value = aircraft:GetAttribute(metric.attribute)
			values[index].Text = if typeof(value) == "number"
				then string.format(metric.format, value * metric.scale)
				else "—"
		end
	end
end

return FlightHud
