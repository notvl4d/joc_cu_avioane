local RS = game:GetService("ReplicatedStorage")
local Engine = {}
local function sound(body, name, looped)
	local source = RS.Assets.Sounds:FindFirstChild(name)
	if not source then
		return nil
	end
	local track = source:Clone()
	track.Looped = looped
	track.Volume = 0.5
	track.RollOffMinDistance = 25
	track.RollOffMaxDistance = 1700
	track.Parent = body
	return track
end
function Engine.install(model, spec)
	local body = model.Body
	local loop = sound(body, if spec.Propeller then "Propeller" else "Engine", true)
	local start = if not spec.Propeller then sound(body, "Start", false) else nil
	local burner = if spec.Afterburner ~= false then sound(body, "Afterburner", true) else nil
	local plumes = {}
	for _, attachment in body:GetChildren() do
		if attachment:IsA("Attachment") and attachment.Name:match("^Engine%d+$") and spec.Afterburner ~= false then
			local fire = Instance.new("ParticleEmitter")
			fire.Color = ColorSequence.new(Color3.fromRGB(105, 165, 255), Color3.fromRGB(255, 132, 52))
			fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.4), NumberSequenceKeypoint.new(1, 0) })
			fire.Transparency = NumberSequence.new(0.2, 1)
			fire.LightEmission = 1
			fire.Lifetime = NumberRange.new(0.11, 0.18)
			fire.Speed = NumberRange.new(38, 60)
			fire.EmissionDirection = Enum.NormalId.Back
			fire.Rate = 110
			fire.LockedToPart = true
			fire.Enabled = false
			fire.Parent = attachment
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(115, 170, 255)
			light.Range = 16
			light.Brightness = 2
			light.Enabled = false
			light.Parent = attachment
			table.insert(plumes, fire)
			table.insert(plumes, light)
		end
	end
	local function update()
		local running = model:GetAttribute("EngineOn")
		local boost = model:GetAttribute("Afterburner") == true and running == true
		if burner then
			if boost and not burner.IsPlaying then
				burner:Play()
			elseif not boost then
				burner:Stop()
			end
		end
		for _, fx in plumes do
			fx.Enabled = boost
		end
		if loop then
			loop.PlaybackSpeed = 0.75 + 0.52 * (model:GetAttribute("Power") or 0)
			loop.Volume = if boost then 1 elseif running then 0.55 else 0
			if running and not loop.IsPlaying then
				loop:Play()
			elseif not running then
				loop:Stop()
			end
		end
	end
	model:GetAttributeChangedSignal("Pilot"):Connect(function()
		local running = model:GetAttribute("Pilot") ~= 0
		model:SetAttribute("EngineOn", running)
		model:SetAttribute("Afterburner", false)
		model:SetAttribute("Power", 0)
		if running and start then
			start:Play()
		elseif start then
			start:Stop()
		end
		update()
	end)
	model:GetAttributeChangedSignal("Power"):Connect(update)
	model:GetAttributeChangedSignal("Afterburner"):Connect(update)
end
return Engine
