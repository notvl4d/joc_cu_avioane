--!strict
local SpawnMenu = {}

function SpawnMenu.new(gui: ScreenGui)
	local panel = Instance.new("Frame")
	panel.Name = "SpawnMenu"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(1, -32, 0, 397)
	panel.BackgroundColor3 = Color3.fromRGB(18, 27, 38)
	panel.BorderSizePixel = 0
	panel.Parent = gui

	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(440, 397)
	limit.Parent = panel

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 16)
	padding.PaddingLeft = UDim.new(0, 16)
	padding.PaddingRight = UDim.new(0, 16)
	padding.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = panel

	local heading = Instance.new("TextLabel")
	heading.Size = UDim2.new(1, 0, 0, 28)
	heading.BackgroundTransparency = 1
	heading.Font = Enum.Font.GothamBold
	heading.TextColor3 = Color3.fromRGB(240, 246, 255)
	heading.TextSize = 22
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Text = "Spawn aircraft"
	heading.Parent = panel

	local balance = heading:Clone()
	balance.LayoutOrder = 1
	balance.Size = UDim2.new(1, 0, 0, 20)
	balance.Font = Enum.Font.Gotham
	balance.TextSize = 14
	balance.Parent = panel

	local aircraft = heading:Clone()
	aircraft.LayoutOrder = 3
	aircraft.Size = UDim2.new(1, 0, 0, 34)
	aircraft.TextSize = 17
	aircraft.TextWrapped = true
	aircraft.Parent = panel

	local point = Instance.new("TextButton")
	point.LayoutOrder = 4
	point.Size = UDim2.new(1, 0, 0, 38)
	point.BackgroundColor3 = Color3.fromRGB(41, 57, 75)
	point.BorderSizePixel = 0
	point.Font = Enum.Font.GothamMedium
	point.TextSize = 15
	point.TextColor3 = Color3.fromRGB(240, 246, 255)
	point.Parent = panel

	local submit = point:Clone()
	submit.LayoutOrder = 5
	submit.Text = "Spawn"
	submit.Parent = panel

	local status = balance:Clone()
	status.LayoutOrder = 6
	status.Size = UDim2.new(1, 0, 0, 42)
	status.TextWrapped = true
	status.TextYAlignment = Enum.TextYAlignment.Top
	status.Parent = panel

	return {
		Panel = panel,
		Heading = heading,
		Aircraft = aircraft,
		Status = status,
		Point = point,
		Submit = submit,
		Update = function(
			visible: boolean,
			team: string?,
			sp: number?,
			plane: string?,
			cost: number?,
			message: string,
			ready: boolean
		)
			panel.Visible = visible
			balance.Text = (team or "Unassigned") .. (if sp ~= nil then ("  ·  %d SP"):format(sp) else "")
			aircraft.Text = if plane and cost then ("%s  ·  %d SP"):format(plane, cost) else "Aircraft unavailable"
			status.Text = message
			submit.Active = ready
			submit.Selectable = ready
			submit.AutoButtonColor = ready
			submit.BackgroundColor3 = if ready then Color3.fromRGB(38, 101, 173) else Color3.fromRGB(54, 65, 77)
		end,
	}
end

return SpawnMenu
