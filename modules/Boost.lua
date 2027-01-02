local RunService, Lighting, Players, player = app.RunService, app.Lighting, app.Players, app.player
local terrain = workspace.Terrain
local folder = Instance.new("Folder")
folder.Name = "QQDummy"
folder.Parent = workspace
local seen = setmetatable({}, { __mode = "k" })

local function colorOf(o, model)
	if not model then return o.Color end
	local plr = Players:GetPlayerFromCharacter(model)
	if not plr then return Color3.fromRGB(255, 170, 0) end
	return plr.Team and plr.TeamColor.Color or Color3.fromRGB(255, 60, 60)
end

local function dummy(o, model)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color, p.Transparency = o.Size, o.CFrame, colorOf(o, model), o.Transparency
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.Parent = o, p, p
	p.Parent = folder
	o.LocalTransparencyModifier = 1
	local conns = {}
	local function watch(prop, fn)
		table.insert(conns, o:GetPropertyChangedSignal(prop):Connect(fn))
	end
	watch("Transparency", function() p.Transparency = o.Transparency end)
	watch("Size", function() p.Size = o.Size end)
	watch("Color", function() p.Color = colorOf(o, model) end)
	table.insert(conns, o.AncestryChanged:Connect(function()
		if o:IsDescendantOf(workspace) then return end
		for _, c in ipairs(conns) do c:Disconnect() end
		p:Destroy()
		o.LocalTransparencyModifier = 0
		seen[o] = nil
	end))
end

local function characterOf(o)
	local a = o.Parent
	while a and a ~= workspace do
		if a:IsA("Model") and (a:FindFirstChildOfClass("Humanoid") or a:FindFirstChildOfClass("AnimationController")) then
			return a
		end
		a = a.Parent
	end
end

local function interactive(o)
	for _, x in ipairs({ o, o.Parent }) do
		if x:FindFirstChildWhichIsA("TouchTransmitter") or x:FindFirstChildWhichIsA("ClickDetector")
			or x:FindFirstChildWhichIsA("ProximityPrompt") then
			return true
		end
	end
	return false
end

local function isBlock(o)
	if o.ClassName == "Seat" or o.ClassName == "VehicleSeat" then return true end
	return (o.ClassName == "Part" or o.ClassName == "SpawnLocation") and o.Shape == Enum.PartType.Block
end

local function handle(o)
	if not o.Parent or seen[o] or o == folder or o:IsDescendantOf(folder) then return end
	local camera = workspace.CurrentCamera
	if camera and o:IsDescendantOf(camera) then return end
	if player.Character and o:IsDescendantOf(player.Character) then return end
	seen[o] = true
	if o:IsA("BasePart") and not o:IsA("Terrain") then
		o.Material = Enum.Material.SmoothPlastic
		o.Reflectance = 0
		o.CastShadow = false
		local shaped = not isBlock(o) or o:FindFirstChildWhichIsA("DataModelMesh") ~= nil
		if o:IsA("MeshPart") then o.TextureID = "" end
		local model = characterOf(o)
		if model then
			if o:FindFirstAncestorWhichIsA("Accessory") then
				o.LocalTransparencyModifier = 1
			else
				dummy(o, model)
			end
		elseif o.Transparency >= 1 then
			return
		elseif o.Anchored and not o.CanCollide and not interactive(o) then
			o.LocalTransparencyModifier = 1
		elseif shaped then
			dummy(o)
		end
	elseif o:IsA("DataModelMesh") or o:IsA("SurfaceAppearance") or o:IsA("Shirt") or o:IsA("Pants")
		or o:IsA("ShirtGraphic") or o:IsA("Atmosphere") or o:IsA("Clouds") or o:IsA("Sky") then
		o:Destroy()
	elseif o:IsA("Decal") then
		o.Transparency = 1
	elseif o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke")
		or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("PostEffect") or o:IsA("Light") then
		o.Enabled = false
	elseif o:IsA("Explosion") then
		o.Visible = false
	end
end

local queue, head, tail = {}, 1, 0
local function push(o)
	tail += 1
	queue[tail] = o
end

local boosted = false
local function startBoost()
	if boosted then return end
	boosted = true
	Lighting.GlobalShadows = false
	Lighting.FogEnd = 1e9
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(150, 150, 150)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
	pcall(function()
		terrain.WaterWaveSize = 0
		terrain.WaterWaveSpeed = 0
		terrain.WaterReflectance = 0
	end)
	pcall(function() terrain.Decoration = false end)
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	workspace.DescendantAdded:Connect(push)
	Lighting.DescendantAdded:Connect(push)
	for _, o in ipairs(Lighting:GetDescendants()) do push(o) end
	for _, o in ipairs(workspace:GetDescendants()) do push(o) end
end

app.frames = 0
RunService.Heartbeat:Connect(function()
	app.frames += 1
	local t = os.clock()
	while head <= tail and os.clock() - t < 0.003 do
		local o = queue[head]
		queue[head] = nil
		head += 1
		pcall(handle, o)
	end
end)


function app.enableBoost()
	if not app.cfg.boost then app.set("boost", true) end
	startBoost()
end
function app.toggleBoost()
	if app.cfg.boost then
		app.set("boost", false)
		app.notify(app.L("Đã tắt. Vào lại game để khôi phục đồ họa", "Off. Rejoin to restore graphics"))
	else
		app.enableBoost()
		app.notify(app.L("FPS Boost đã bật", "FPS Boost on"))
	end
end

local function isEffect(o)
	return o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles")
end
local muted, muteWatch = setmetatable({}, { __mode = "k" }), nil
function app.setEffects(off)
	if muteWatch then muteWatch:Disconnect() muteWatch = nil end
	local function mute(o)
		if isEffect(o) and o.Enabled then muted[o] = true o.Enabled = false end
	end
	if off then
		for _, o in ipairs(workspace:GetDescendants()) do mute(o) end
		muteWatch = workspace.DescendantAdded:Connect(mute)
	else
		for o in pairs(muted) do o.Enabled = true end
		table.clear(muted)
	end
end

local normalCap = 60
pcall(function() normalCap = getfpscap() end)
function app.applyScreen()
	local cfg = app.cfg
	if app.blackFrame then app.blackFrame.Visible = cfg.black end
	pcall(function() RunService:Set3dRenderingEnabled(not cfg.black) end)
	pcall(function() setfpscap((cfg.black and cfg.cap) and 15 or normalCap) end)
end

function app.setQuality(level)
	pcall(function()
		settings().Rendering.QualityLevel = level == 0 and Enum.QualityLevel.Automatic or Enum.QualityLevel[("Level%02d"):format(level)]
	end)
end
local flat, flatWatch = setmetatable({}, { __mode = "k" }), nil
function app.setLowTexture(on)
	if flatWatch then flatWatch:Disconnect() flatWatch = nil end
	local function lower(o)
		if flat[o] then return end
		if o:IsA("BasePart") and not o:IsA("Terrain") then
			flat[o] = { "Material", o.Material }
			o.Material = Enum.Material.SmoothPlastic
		elseif o:IsA("Decal") then
			flat[o] = { "Transparency", o.Transparency }
			o.Transparency = 1
		end
	end
	if on then
		for _, o in ipairs(workspace:GetDescendants()) do lower(o) end
		flatWatch = workspace.DescendantAdded:Connect(lower)
	else
		for o, old in pairs(flat) do pcall(function() o[old[1]] = old[2] end) end
		table.clear(flat)
	end
end
