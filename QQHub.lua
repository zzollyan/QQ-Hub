if shared.QQHub then return end
shared.QQHub = true
if not game:IsLoaded() then game.Loaded:Wait() end

local BASE_URL = "https://raw.githubusercontent.com/zzollyan/QQ-Hub/main/"

local ASSET_IDS = { ["banner.jpg"] = "", ["logo.png"] = "", ["avatar.png"] = "" }

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")
local player = Players.LocalPlayer
local terrain = workspace.Terrain

local FILE = "qqhub_config.json"
local MACRO = "qqhub_macro_" .. game.PlaceId .. ".json"
local cfg = { boost = false, black = false, cap = true, afk = true, rejoin = true, auto = true, play = false, loop = false, retry = true, esp = false, delay = 10, gap = 20, lang = "en", slot = 1, replay = false, nextStage = false, start = false, skip = false, claim = false, clicker = false, repeatClick = false, farm = false, range = 100, every = 2, hideRewards = false, notify = true, perf = 1, smart = false, focus = false, lobby = false, maxUnits = 4, spacing = 4, sellWave = 0, abilityEvery = 5 }

local function load(file)
	local ok, data = pcall(function()
		if isfile(file) then return HttpService:JSONDecode(readfile(file)) end
	end)
	return ok and data or nil
end
local function store(file, data)
	return pcall(function() writefile(file, HttpService:JSONEncode(data)) end)
end
for k, v in pairs(load(FILE) or {}) do cfg[k] = v end
local function macroFile()
	return "qqhub_macro_" .. game.GameId .. "_" .. cfg.slot .. ".json"
end
local legacyMacro = MACRO
MACRO = macroFile()
local macro = load(MACRO) or (cfg.slot == 1 and load(legacyMacro)) or {}
local spawned = {}

local queueTp = queue_on_teleport
	or (syn and syn.queue_on_teleport)
	or (fluxus and fluxus.queue_on_teleport)
local queued = false
player.OnTeleport:Connect(function(state)
	if state == Enum.TeleportState.Failed then queued = false return end
	if queued or not cfg.auto or not queueTp then return end
	queued = true
	queueTp('loadstring(game:HttpGet("' .. BASE_URL .. 'QQHub.lua"))()')
end)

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

local frames = 0
RunService.Heartbeat:Connect(function()
	frames += 1
	local t = os.clock()
	while head <= tail and os.clock() - t < 0.003 do
		local o = queue[head]
		queue[head] = nil
		head += 1
		pcall(handle, o)
	end
end)

local function positionOf(i)
	if i:IsA("BasePart") or i:IsA("Model") then
		local p = i:GetPivot().Position
		return { p.X, p.Y, p.Z }
	end
end

local function encode(v, depth)
	local t = typeof(v)
	if t == "number" or t == "boolean" then return v end
	if t == "string" then
		local unit = spawned[v]
		if unit and unit.Parent then
			local path, cur = {}, unit.Parent
			while cur and cur ~= game do
				table.insert(path, 1, cur.Name)
				cur = cur.Parent
			end
			return { t = "u", p = path, x = positionOf(unit) }
		end
		if utf8.len(v) then return v end
		return { t = "s", c = { string.byte(v, 1, -1) } }
	end
	if t == "buffer" then
		return { t = "b", c = { string.byte(buffer.tostring(v), 1, -1) } }
	end
	if t == "Instance" then
		local path, cur = {}, v
		while cur and cur ~= game do
			table.insert(path, 1, cur.Name)
			cur = cur.Parent
		end
		if cur then return { t = "i", p = path, x = positionOf(v) } end
	elseif t == "Vector3" then
		return { t = "v", c = { v.X, v.Y, v.Z } }
	elseif t == "Vector2" then
		return { t = "v2", c = { v.X, v.Y } }
	elseif t == "CFrame" then
		return { t = "cf", c = { v:GetComponents() } }
	elseif t == "Color3" then
		return { t = "c", c = { v.R, v.G, v.B } }
	elseif t == "EnumItem" then
		return { t = "e", e = tostring(v.EnumType), n = v.Name }
	elseif t == "table" and depth < 6 then
		local list = {}
		for k, x in pairs(v) do
			table.insert(list, { encode(k, depth + 1), encode(x, depth + 1) })
		end
		return { t = "t", l = list }
	end
	return { t = "n" }
end

local function find(data)
	local cur = game
	for index, name in ipairs(data.p) do
		local found, best = nil, math.huge
		if index == #data.p and data.x then
			local target = Vector3.new(table.unpack(data.x))
			for _, child in ipairs(cur:GetChildren()) do
				local p = child.Name == name and positionOf(child)
				if p then
					local d = (Vector3.new(table.unpack(p)) - target).Magnitude
					if d < best then found, best = child, d end
				end
			end
		else
			found = cur:FindFirstChild(name)
		end
		if not found then return end
		cur = found
	end
	return cur
end

local function decode(v)
	if type(v) ~= "table" then return v end
	if v.t == "i" then
		local limit = os.clock() + 15
		repeat
			local found = find(v)
			if found then return found end
			task.wait(0.25)
		until os.clock() > limit
		error("missing")
	elseif v.t == "u" then
		local target = Vector3.new(table.unpack(v.x))
		local limit = os.clock() + 15
		repeat
			local parent = find({ p = v.p })
			local found, best = nil, 8
			for _, child in ipairs(parent and parent:GetChildren() or {}) do
				local p = child:IsA("Model") and positionOf(child)
				if p then
					local d = (Vector3.new(table.unpack(p)) - target).Magnitude
					if d < best then found, best = child, d end
				end
			end
			if found then return found.Name end
			task.wait(0.25)
		until os.clock() > limit
		error("missing unit")
	elseif v.t == "s" or v.t == "b" then
		local parts = {}
		for i, byte in ipairs(v.c) do parts[i] = string.char(byte) end
		local joined = table.concat(parts)
		if v.t == "b" then return buffer.fromstring(joined) end
		return joined
	elseif v.t == "v" then
		return Vector3.new(table.unpack(v.c))
	elseif v.t == "v2" then
		return Vector2.new(table.unpack(v.c))
	elseif v.t == "cf" then
		return CFrame.new(table.unpack(v.c))
	elseif v.t == "c" then
		return Color3.new(table.unpack(v.c))
	elseif v.t == "e" then
		return Enum[v.e][v.n]
	elseif v.t == "t" then
		local out = {}
		for _, pair in ipairs(v.l) do
			out[decode(pair[1])] = decode(pair[2])
		end
		return out
	end
	return nil
end

local recording, recordStart = false, 0
local status = "Sẵn sàng"
local history = {}
local hooked = false

local learnHandler
local smartReset = function() end
local function capture(remote, time, args)
	if learnHandler then learnHandler(remote, args) return end
	if not recording then return end
	local entry = { d = time - recordStart, r = encode(remote, 0), n = args.n, a = {} }
	for i = 1, args.n do entry.a[i] = encode(args[i], 0) end
	table.insert(macro, entry)
	table.insert(history, 1, #macro .. ". " .. remote.Name)
	history[9] = nil
	status = "Đang ghi: " .. #macro .. " lệnh"
end

local function watched(self)
	return (recording or learnHandler ~= nil) and not checkcaller() and typeof(self) == "Instance"
end

if checkcaller then
	local wrap = newcclosure or function(f) return f end
	if hookmetamethod and getnamecallmethod then
		pcall(function()
			local old
			old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local method = getnamecallmethod()
				if (method == "FireServer" or method == "fireServer" or method == "InvokeServer" or method == "invokeServer") and watched(self) then
					local class = self.ClassName
					if class == "RemoteEvent" or class == "UnreliableRemoteEvent" or class == "RemoteFunction" then
						task.defer(capture, self, os.clock(), table.pack(...))
						if setnamecallmethod then setnamecallmethod(method) end
					end
				end
				return old(self, ...)
			end))
			hooked = true
		end)
	end
	if hookfunction then
		local done = {}
		for class, method in pairs({ RemoteEvent = "FireServer", UnreliableRemoteEvent = "FireServer", RemoteFunction = "InvokeServer" }) do
			pcall(function()
				local target = Instance.new(class)[method]
				if done[target] then return end
				done[target] = true
				local old
				old = hookfunction(target, wrap(function(self, ...)
					if watched(self) then
						task.defer(capture, self, os.clock(), table.pack(...))
					end
					return old(self, ...)
				end))
				hooked = true
			end)
		end
	end
end

local token = 0
local spawnWatch
local function watchSpawns(on)
	if spawnWatch then
		spawnWatch:Disconnect()
		spawnWatch = nil
	end
	if not on then return end
	spawned = {}
	spawnWatch = workspace.DescendantAdded:Connect(function(o)
		if o:IsA("Model") and #o.Name >= 8 and o.Name:find("%d") then
			spawned[o.Name] = o
		end
	end)
end
local function stop()
	token += 1
	if recording then
		recording = false
		watchSpawns(false)
		status = store(MACRO, macro) and ("Đã lưu " .. #macro .. " lệnh") or "Không lưu được file"
	else
		status = "Đã dừng"
	end
end

local function record()
	if not hooked then status = "Executor không hỗ trợ ghi macro" return end
	token += 1
	macro = {}
	history = {}
	recordStart = os.clock()
	recording = true
	watchSpawns(true)
	status = "Đang ghi: 0 lệnh"
end

local function play()
	if recording then return end
	if #macro == 0 then status = "Chưa có macro" return end
	token += 1
	local mine = token
	task.spawn(function()
		repeat
			local start = os.clock()
			for index, entry in ipairs(macro) do
				while os.clock() - start < entry.d do
					if token ~= mine then return end
					task.wait()
				end
				if token ~= mine then return end
				status = "Đang phát: " .. index .. "/" .. #macro
				task.spawn(function()
					local ok = pcall(function()
						local remote = decode(entry.r)
						local args = {}
						for i = 1, entry.n do args[i] = decode(entry.a[i]) end
						if token ~= mine then return end
						if remote.ClassName == "RemoteFunction" then
							for _ = 1, 30 do
								local result = remote:InvokeServer(table.unpack(args, 1, entry.n))
								if result ~= false or not cfg.retry or token ~= mine then break end
								task.wait(1)
							end
						else
							remote:FireServer(table.unpack(args, 1, entry.n))
						end
					end)
					if not ok then status = "Lỗi ở lệnh " .. index end
				end)
			end
			local resume = os.clock() + cfg.gap
			while os.clock() < resume do
				if token ~= mine then return end
				task.wait(0.5)
			end
		until not cfg.loop
		status = "Đã phát xong"
	end)
end

local VERSION = "v0.7"
local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(14, 4, 38)
local SIDE = Color3.fromRGB(20, 4, 56)
local CARD = Color3.fromRGB(32, 8, 80)
local PURPLE = Color3.fromRGB(132, 40, 236)
local NEON = Color3.fromRGB(170, 80, 255)
local LIGHT = Color3.fromRGB(205, 165, 255)
local GREEN = Color3.fromRGB(70, 235, 130)
local RED = Color3.fromRGB(255, 110, 130)
local CENTER = Enum.TextXAlignment.Center

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	i.Parent = parent
	return i
end
local function tween(i, time, goal, style)
	local t = TweenService:Create(i, TweenInfo.new(time, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end
local function round(i, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 18) }, i)
	return i
end
local function stroke(i, transparency, thickness)
	return make("UIStroke", { Color = NEON, Thickness = thickness or 2, Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i)
end
local function box(parent, x, y, w, h, color, r, z)
	return round(make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or CARD, BorderSizePixel = 0, ZIndex = z or 1 }, parent), r)
end
local function text(parent, value, x, y, w, h, size, color, align, z)
	return make("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = value, TextSize = size, TextColor3 = color or WHITE, Font = Enum.Font.GothamBold, TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z or 2 }, parent)
end
local function gradient(i, top, bottom, rotation)
	i.BackgroundColor3 = WHITE
	make("UIGradient", { Rotation = rotation or 90, Color = ColorSequence.new(top, bottom) }, i)
	return i
end
local function glass(parent, x, y, w, h, r, z)
	local f = box(parent, x, y, w, h, CARD, r, z)
	gradient(f, Color3.fromRGB(48, 12, 112), Color3.fromRGB(20, 4, 54))
	f.BackgroundTransparency = 0.06
	stroke(f, 0.1)
	return f
end
local function hover(b, target)
	local glow = target:FindFirstChildOfClass("UIStroke") or stroke(target, 1)
	local rest = glow.Transparency
	local zoom = make("UIScale", {}, b)
	b.MouseEnter:Connect(function() tween(glow, 0.2, { Thickness = 5, Transparency = 0 }) end)
	b.MouseLeave:Connect(function() tween(glow, 0.2, { Thickness = 2, Transparency = rest }) end)
	if b:IsA("GuiButton") then
		b.Activated:Connect(function()
			zoom.Scale = 0.94
			tween(zoom, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
	end
end
local function button(parent, value, x, y, w, h, color, r, z)
	local b = round(make("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or PURPLE, BorderSizePixel = 0, Text = value, TextSize = 26, TextColor3 = WHITE, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = z or 2 }, parent), r)
	stroke(b, 0.35)
	hover(b, b)
	return b
end

local imageReport = {}
local function isImage(data)
	if type(data) ~= "string" or #data < 1000 then return false end
	return data:sub(2, 4) == "PNG" or (string.byte(data, 1) == 255 and string.byte(data, 2) == 216)
end
local function fetch(name)
	if ASSET_IDS[name] ~= "" then return "rbxassetid://" .. ASSET_IDS[name] end
	local getAsset = getcustomasset or getsynasset
	if not getAsset then return nil, "executor không có getcustomasset" end
	if not writefile or not isfile then return nil, "executor không ghi được file" end
	pcall(function()
		if not isfolder("QQ-Hub") then makefolder("QQ-Hub") end
		if not isfolder("QQ-Hub/assets") then makefolder("QQ-Hub/assets") end
	end)
	local path = "QQ-Hub/assets/v4_" .. name
	local ok, cached = pcall(function() return isfile(path) and isImage(readfile(path)) end)
	if not (ok and cached) then
		local problem = "không tải được từ GitHub"
		for _, url in ipairs({ BASE_URL .. "assets/" .. name, BASE_URL .. name }) do
			local got, data = pcall(function() return game:HttpGet(url) end)
			if got and isImage(data) then
				local wrote, err = pcall(writefile, path, data)
				problem = not wrote and ("lỗi ghi file: " .. tostring(err)) or nil
				break
			end
			problem = got and "GitHub không trả về ảnh" or tostring(data)
		end
		if problem then return nil, problem end
	end
	local made, id = pcall(getAsset, path)
	if not made then return nil, "getcustomasset lỗi: " .. tostring(id) end
	return id
end
local function picture(parent, name, x, y, w, h, r, z)
	local label = round(make("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, ZIndex = z or 2 }, parent), r)
	task.spawn(function()
		local id, problem = fetch(name)
		if not id then
			imageReport[name] = problem
			return
		end
		label.Image = id
		for _ = 1, 20 do
			if label.IsLoaded then
				imageReport[name] = "OK"
				return
			end
			task.wait(0.5)
		end
		imageReport[name] = "đã tải nhưng Roblox không hiển thị"
	end)
	return label
end

local gui = make("ScreenGui", { Name = "QQHubGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
if not pcall(function() gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) then
	gui.Parent = player:WaitForChild("PlayerGui")
end
local espFolder = make("Folder", {}, gui)
local blackFrame = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 1 }, gui)
local blackInfo = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = LIGHT, Font = Enum.Font.Code, TextSize = 18, Text = "" }, blackFrame)

local main = box(gui, 0, 0, 1672, 941, DARK, 28, 2)
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Active = true
stroke(main, 0, 3)
local scale = make("UIScale", {}, main)

local shown, maximized = true, false
local function fit()
	local v = workspace.CurrentCamera.ViewportSize
	local ratio = maximized and 1 or 0.9
	return math.min(v.X * ratio / 1672, v.Y * ratio / 941)
end
local veil = box(main, 0, 0, 1672, 941, DARK, 28, 20)
veil.Visible = false
scale.Scale = fit()
local function fadeIn()
	veil.Visible = true
	veil.BackgroundTransparency = 0
	tween(veil, 0.5, { BackgroundTransparency = 1 }).Completed:Connect(function() veil.Visible = false end)
end
local function setShown(value)
	shown = value
	if shown then
		main.Visible = true
		fadeIn()
		tween(scale, 0.35, { Scale = fit() }, Enum.EasingStyle.Back)
	else
		tween(scale, 0.2, { Scale = 0 }).Completed:Connect(function()
			if not shown then main.Visible = false end
		end)
	end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	if shown then scale.Scale = fit() end
end)

local toast = box(main, 536, 778, 600, 64, PURPLE, 20, 15)
stroke(toast)
toast.Visible = false
local toastText = text(toast, "", 16, 0, 568, 64, 24, WHITE, CENTER)
local toastId = 0
local function notify(message)
	if not cfg.notify then return end
	toastId += 1
	local mine = toastId
	toastText.Text = message
	toast.Position = UDim2.fromOffset(536, 830)
	toast.Visible = true
	tween(toast, 0.3, { Position = UDim2.fromOffset(536, 778) })
	task.delay(3, function()
		if mine == toastId then toast.Visible = false end
	end)
end

local function buildHeader()
	local hero = box(main, 270, 2, 1400, 450, CARD, 0)
	gradient(hero, Color3.fromRGB(36, 8, 98), Color3.fromRGB(118, 58, 208), 20)
	box(main, 700, 30, 180, 180, Color3.fromRGB(218, 194, 255), 90).BackgroundTransparency = 0.55
	text(main, "👑", 330, 190, 90, 70, 58, WHITE, nil, 1)
	local title = text(main, "QQ HUB", 390, 232, 520, 130, 118, WHITE, nil, 1)
	title.Font = Enum.Font.FredokaOne
	make("UIStroke", { Color = PURPLE, Thickness = 6 }, title)
	text(main, "Đơn giản • Mạnh mẽ • Đa năng", 404, 376, 500, 40, 30, WHITE, nil, 1)
	picture(main, "banner.jpg", 270, 2, 1400, 450, 0, 2)
	local slogan = box(main, 392, 366, 410, 58, DARK, 29, 3)
	slogan.Rotation = -4
	text(slogan, "Đơn giản • Mạnh mẽ • Đa năng", 0, 0, 410, 58, 24, WHITE, CENTER)

	local hello = box(main, 300, 30, 540, 134, DARK, 67, 3)
	hello.BackgroundTransparency = 0
	local ring = box(main, 306, 34, 126, 126, PURPLE, 63, 3)
	stroke(ring, 0, 4)
	make("ImageLabel", { Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(116, 116), BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150", ZIndex = 1 }, ring)
	picture(ring, "avatar.png", 5, 5, 116, 116, 58, 2)
	text(main, "Chào bạn!", 450, 48, 360, 30, 24, WHITE, nil, 4)
	text(main, player.DisplayName .. "  👑", 450, 82, 370, 36, 30, WHITE, nil, 4)
	text(main, "Cùng QQ Hub chinh phục mọi tựa game! ⭐", 450, 122, 380, 26, 18, LIGHT, nil, 4)

	local controls = box(main, 1436, 20, 214, 50, DARK, 25, 3)
	stroke(controls, 0.2)
	local function control(value, x, fn)
		local b = button(main, value, x, 22, 62, 46, DARK, 22, 7)
		b.BackgroundTransparency = 1
		b:FindFirstChildOfClass("UIStroke").Transparency = 1
		b.Activated:Connect(fn)
		return b
	end
	control("–", 1444, function() setShown(false) end)
	local max = control("", 1512, function()
		maximized = not maximized
		main.Position = UDim2.fromScale(0.5, 0.5)
		tween(scale, 0.3, { Scale = fit() })
	end)
	local square = box(max, 20, 12, 22, 22, DARK, 4, 8)
	square.BackgroundTransparency = 1
	stroke(square).Color = WHITE
	control("X", 1580, function() setShown(false) end)
	local badge = box(main, 1436, 86, 214, 54, DARK, 27, 3)
	stroke(badge)
	text(badge, "👑 QQ Hub " .. VERSION, 0, 0, 214, 54, 21, LIGHT, CENTER)
end

local askExit = function() end
local highlight
local function buildSidebar(onSelect)
	local side = box(main, 2, 2, 268, 937, SIDE, 26, 3)
	gradient(side, Color3.fromRGB(24, 4, 66), Color3.fromRGB(12, 2, 36))
	local word = text(main, "QQ", 14, 40, 244, 120, 110, WHITE, CENTER, 4)
	word.Font = Enum.Font.FredokaOne
	make("UIStroke", { Color = PURPLE, Thickness = 6 }, word)
	text(main, "HUB", 14, 160, 244, 66, 62, LIGHT, CENTER, 4).Font = Enum.Font.FredokaOne
	picture(main, "logo.png", 6, 36, 260, 212, 16, 5)

	highlight = box(main, 20, 309, 230, 66, PURPLE, 18, 4)
	stroke(highlight, 0, 3)
	for _, item in ipairs({ { "🏠", "Trang Chủ", "home", 309 }, { "⭐", "Tính Năng", "features", 377 }, { "⚙️", "Cài Đặt", "settings", 445 }, { "ℹ️", "Thông Tin", "info", 513 }, { "🚪", "Thoát", false, 581 } }) do
		local y = item[4]
		text(main, item[1], 34, y, 54, 66, 34, WHITE, CENTER, 6)
		text(main, item[2], 98, y, 150, 66, 27, WHITE, nil, 6)
		local b = button(main, "", 20, y, 230, 66, PURPLE, 18, 7)
		b.BackgroundTransparency = 1
		b:FindFirstChildOfClass("UIStroke").Transparency = 1
		b.Activated:Connect(function()
			if item[3] then onSelect(item[3]) else askExit() end
		end)
	end

	local mascot = box(main, 74, 674, 124, 124, PURPLE, 62, 4)
	stroke(mascot, 0, 4)
	text(mascot, "🐱", 0, 0, 124, 124, 60, WHITE, CENTER, 1)
	picture(mascot, "avatar.png", 4, 4, 116, 116, 58, 2)
	local foot = glass(main, 20, 816, 230, 100, 20, 4)
	text(foot, "👑 QQ Hub", 0, 16, 230, 36, 28, WHITE, CENTER)
	text(foot, "Play Better · Enjoy More", 0, 58, 230, 26, 17, LIGHT, CENTER)
end

local stateText, uptimeText
local function buildInfoPanel()
	local hub = glass(main, 1283, 238, 368, 322, 20, 3)
	hub.BackgroundTransparency = 0
	text(hub, "⭐  Thông Tin Hub", 22, 14, 320, 36, 26)
	for i, row in ipairs({ { "👑", "Phiên bản" }, { "⚡", "Trạng thái" }, { "🕒", "Thời gian hoạt động" } }) do
		local y = 58 + (i - 1) * 46
		box(hub, 18, y, 332, 2, NEON, 1).BackgroundTransparency = 0.6
		text(hub, row[1], 22, y + 8, 34, 32, 24)
		text(hub, row[2], 66, y + 8, 180, 32, 18, LIGHT)
	end
	text(hub, VERSION, 240, 66, 108, 32, 20, WHITE, Enum.TextXAlignment.Right)
	stateText = text(hub, "● Sẵn sàng", 220, 112, 128, 32, 18, GREEN, Enum.TextXAlignment.Right)
	uptimeText = text(hub, "00:00:00", 250, 158, 98, 32, 19, WHITE, Enum.TextXAlignment.Right)

	local quote = glass(main, 1295, 448, 344, 102, 18, 4)
	quote:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new(PURPLE, CARD)
	text(quote, "❝ QQ Hub ❞", 22, 10, 260, 30, 21)
	text(quote, "Mang đến trải nghiệm tốt nhất", 38, 42, 300, 24, 18)
	text(quote, "cho bạn!", 38, 68, 260, 24, 18)
	text(quote, "👑", 290, 8, 40, 40, 30)

	local news = glass(main, 1286, 574, 364, 276, 20, 3)
	text(news, "📢  Thông Báo", 22, 12, 320, 36, 26)
	local note = box(news, 20, 58, 324, 112, DARK, 14, 2)
	stroke(note, 0.4)
	text(note, "⭐ QQ Hub " .. VERSION .. " đã ra mắt!", 14, 10, 300, 28, 19)
	text(note, "Giao diện Purple Neon hoàn toàn mới", 14, 44, 300, 24, 16)
	text(note, "📅 27/12/2026", 14, 76, 300, 24, 16, LIGHT)
	local fun = text(news, "Have Fun!", 20, 184, 324, 72, 52, LIGHT, CENTER)
	fun.Font = Enum.Font.FredokaOne
	fun.Rotation = -8
	make("UIStroke", { Color = PURPLE, Thickness = 3 }, fun)

	local bar = glass(main, 290, 863, 1360, 54, 18, 3)
	text(bar, "👑   QQ Hub – Better Experience, Greater Fun!", 24, 0, 640, 54, 23, LIGHT)
	local line = box(bar, 680, 26, 600, 3, NEON, 2, 2)
	make("UIGradient", { Transparency = NumberSequence.new(0, 1) }, line)
	text(bar, "⭐", 1310, 0, 40, 54, 26)
end

local homePage
local pages = {}
local navY = { home = 309, features = 377, autoplay = 377, smart = 377, macro = 377, teleport = 377, items = 377, settings = 445, info = 513 }
local function show(name)
	homePage.Visible = name == "home"
	for key, p in pairs(pages) do p.Visible = key == name end
	tween(highlight, 0.3, { Position = UDim2.fromOffset(20, navY[name]) })
	local page = pages[name] or homePage
	local rest = page == homePage and UDim2.fromOffset(0, 0) or UDim2.fromOffset(290, 172)
	page.Position = rest + UDim2.fromOffset(40, 0)
	tween(page, 0.35, { Position = rest })
end

local function drawCursor(art)
	for _, c in ipairs({ { 14, 12, 1, 1 }, { 128, 12, -1, 1 }, { 14, 104, 1, -1 }, { 128, 104, -1, -1 } }) do
		box(art, c[3] == 1 and c[1] or c[1] - 30, c[4] == 1 and c[2] or c[2] - 6, 30, 6, LIGHT, 3, 2)
		box(art, c[3] == 1 and c[1] or c[1] - 6, c[4] == 1 and c[2] or c[2] - 30, 6, 30, LIGHT, 3, 2)
	end
	text(art, "➤", 30, 18, 80, 80, 66, WHITE, CENTER, 3).Rotation = -125
	local clock = box(art, 88, 68, 42, 42, DARK, 21, 4)
	stroke(clock, 0, 4)
	box(clock, 19, 9, 4, 15, WHITE, 2, 2)
	box(clock, 19, 20, 13, 4, WHITE, 2, 2)
end
local function drawGauge(art)
	for i = 0, 16 do
		local a = math.rad(180 + i * 11.25)
		box(art, 71 + math.floor(58 * math.cos(a)) - 6, 72 + math.floor(58 * math.sin(a)) - 6, 12, 12, i > 11 and NEON or LIGHT, 6, 2)
	end
	local needle = box(art, 66, 48, 48, 7, WHITE, 3, 3)
	needle.Rotation = -35
	box(art, 61, 62, 20, 20, WHITE, 10, 3)
	text(art, "FPS", 0, 82, 142, 34, 34, WHITE, CENTER, 3)
end

local function featureCard(x, w, data)
	local card = glass(homePage, x, 452, w, 396, 22, 3)
	text(card, data.icon, 18, 18, 52, 52, 40, WHITE, CENTER)
	text(card, data.name, 76, 18, w - 222, 52, 29)
	local tag = box(card, w - 142, 28, 128, 34, data.tagColor, 17, 2)
	text(tag, data.tag, 0, 0, 128, 34, 17, WHITE, CENTER)
	text(card, data.line1, 30, 78, w - 40, 26, 19, LIGHT)
	text(card, data.line2, 30, 104, w - 40, 26, 19, LIGHT)
	local art = box(card, 28, 148, 142, 122, DARK, 20, 2)
	art.BackgroundTransparency = 0.3
	data.draw(art)
	for i, value in ipairs(data.bullets) do
		local y = 150 + (i - 1) * 42
		local dot = box(card, 190, y + 3, 28, 28, PURPLE, 14, 2)
		text(dot, "✓", 0, 0, 28, 28, 19, WHITE, CENTER)
		text(card, value, 226, y, w - 232, 34, 18)
	end
	local action = button(card, data.action, 44, 306, w - 88, 64, PURPLE, 32, 3)
	gradient(action, Color3.fromRGB(170, 66, 255), Color3.fromRGB(92, 20, 200))
	hover(card, card)
	card.Position = UDim2.fromOffset(x, 520)
	tween(card, 0.6, { Position = UDim2.fromOffset(x, 452) })
	return action
end

local boostButtons = {}
local function paintBoost()
	for _, entry in ipairs(boostButtons) do
		entry[1].Text = cfg.boost and "✓ FPS Boost: BẬT" or entry[2]
	end
end
local function enableBoost()
	cfg.boost = true
	store(FILE, cfg)
	startBoost()
	paintBoost()
end
local function toggleBoost()
	if cfg.boost then
		cfg.boost = false
		store(FILE, cfg)
		paintBoost()
		notify("Đã tắt. Vào lại game để khôi phục đồ họa")
	else
		enableBoost()
		notify("FPS Boost đã bật")
	end
end

local function buildHome()
	homePage = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, main)
	featureCard(290, 488, { icon = "▶", name = "Universal Macro", tag = "🔥 HOT", tagColor = Color3.fromRGB(200, 34, 110), line1 = "Ghi macro và tự động lặp lại thao tác", line2 = "cho các tựa game thủ thành trên Roblox!", draw = drawCursor, bullets = { "Game thủ thành", "Ghi macro dễ dàng", "Chỉnh thời gian" }, action = "▶   Bắt Đầu Sử Dụng   ›" }).Activated:Connect(function() show("macro") end)
	local boost = featureCard(796, 474, { icon = "⚡", name = "FPS Boost", tag = "⭐ Độc Quyền", tagColor = Color3.fromRGB(128, 90, 22), line1 = "Tối ưu hiệu suất, tăng FPS", line2 = "cho game chạy mượt hơn!", draw = drawGauge, bullets = { "Giảm lag, tăng FPS", "Tối ưu đồ họa", "Treo máy mượt hơn" }, action = "🚀   Bật FPS Boost   ›" })
	table.insert(boostButtons, { boost, boost.Text })
	boost.Activated:Connect(toggleBoost)
end

local function panel(name, heading)
	local p = glass(main, 290, 172, 1360, 678, 22, 10)
	p.BackgroundTransparency = 0.04
	p.Active = true
	p.Visible = false
	pages[name] = p
	text(p, heading, 30, 16, 800, 48, 34)
	return p
end
local function scroller(parent, x, y, w, h)
	local s = make("ScrollingFrame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 2 }, parent)
	make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }, s)
	return s
end

local function buildFeatures()
	local p = panel("features", "⭐ Tính Năng")
	for i, f in ipairs({ { "▶  Universal Macro", "macro" }, { "🚀  FPS Boost", "boost" }, { "👁  ESP người chơi", "esp" }, { "💎  Teleport", "teleport" }, { "📦  Thông số vật phẩm", "items" }, { "⚙️  Cài đặt treo máy", "settings" }, { "🎮  Tự Động Chơi", "autoplay" }, { "🧠  Auto Play Thông Minh", "smart" } }) do
		local b = button(p, f[1], 30 + ((i - 1) % 2) * 660, 90 + ((i - 1) // 2) * 130, 640, 110, CARD)
		b.TextSize = 32
		local function paint()
			if f[2] == "esp" then b.Text = f[1] .. (cfg.esp and ": BẬT" or ": TẮT") end
		end
		paint()
		if f[2] == "boost" then table.insert(boostButtons, { b, f[1] }) end
		b.Activated:Connect(function()
			if f[2] == "boost" then
				toggleBoost()
			elseif f[2] == "esp" then
				cfg.esp = not cfg.esp
				store(FILE, cfg)
				paint()
				notify("ESP: " .. (cfg.esp and "BẬT" or "TẮT"))
			else
				show(f[2])
			end
		end)
	end
end

local painters = {}
local normalCap = 60
pcall(function() normalCap = getfpscap() end)
local function apply()
	blackFrame.Visible = cfg.black
	pcall(function() RunService:Set3dRenderingEnabled(not cfg.black) end)
	pcall(function() setfpscap((cfg.black and cfg.cap) and 15 or cfg.perf == 3 and 30 or normalCap) end)
end
local function toggle(parent, key, caption, x, y)
	local b = button(parent, "", x, y, 640, 84, CARD)
	text(b, caption, 28, 0, 480, 84, 26, WHITE, nil, 3)
	local track = box(b, 526, 20, 92, 44, DARK, 22, 3)
	local knob = box(track, 4, 4, 36, 36, WHITE, 18, 4)
	local function paint()
		tween(track, 0.25, { BackgroundColor3 = cfg[key] and PURPLE or DARK })
		tween(knob, 0.25, { Position = UDim2.fromOffset(cfg[key] and 52 or 4, 4) })
	end
	b.Activated:Connect(function()
		cfg[key] = not cfg[key]
		paint()
		apply()
		store(FILE, cfg)
	end)
	table.insert(painters, paint)
	paint()
end
local function cycle(parent, key, caption, values, x, y)
	local b = button(parent, caption .. ": " .. cfg[key] .. " giây", x, y, 640, 84, CARD)
	b.Activated:Connect(function()
		cfg[key] = values[((table.find(values, cfg[key]) or 0) % #values) + 1]
		b.Text = caption .. ": " .. cfg[key] .. " giây"
		store(FILE, cfg)
	end)
end

local switchLanguage
local function buildSettings()
	local p = panel("settings", "⚙️ Cài Đặt")
	text(p, "Tùy chỉnh trải nghiệm theo ý của bạn!", 330, 24, 700, 34, 20, LIGHT)
	local repaint = {}
	local function segment(caption, y, options, current, pick)
		local row = box(p, 30, y, 1300, 84, DARK, 16, 2)
		stroke(row, 0.4)
		text(row, caption, 28, 0, 500, 84, 26)
		local buttons = {}
		local function paint()
			for i, b in ipairs(buttons) do
				tween(b, 0.2, { BackgroundColor3 = i == current() and PURPLE or CARD })
			end
		end
		for i, value in ipairs(options) do
			buttons[i] = button(row, value, 1288 - (#options - i + 1) * 222, 14, 210, 56, CARD, 28, 3)
			buttons[i].Activated:Connect(function()
				pick(i)
				paint()
			end)
		end
		table.insert(repaint, paint)
		paint()
	end
	segment("🌐 Ngôn ngữ giao diện", 74, { "English", "Tiếng Việt" }, function() return cfg.lang == "vi" and 2 or 1 end, function(i)
		if (i == 2) ~= (cfg.lang == "vi") then switchLanguage() end
	end)
	segment("⚡ Ưu tiên hiệu suất", 170, { "Thấp", "Trung Bình", "Cao" }, function() return cfg.perf end, function(i)
		cfg.perf = i
		if i > 1 then
			enableBoost()
		elseif cfg.boost then
			toggleBoost()
		end
		apply()
		store(FILE, cfg)
	end)
	toggle(p, "black", "Màn hình đen", 30, 270)
	toggle(p, "cap", "Giới hạn 15 FPS khi treo", 690, 270)
	toggle(p, "afk", "Chống AFK", 30, 366)
	toggle(p, "rejoin", "Tự vào lại khi bị kick", 690, 366)
	toggle(p, "auto", "Tự chạy khi chuyển server", 30, 462)
	toggle(p, "notify", "Hiển thị thông báo", 690, 462)
	button(p, "🔄 Khôi Phục Mặc Định", 30, 566, 640, 84, CARD).Activated:Connect(function()
		cfg.black, cfg.cap, cfg.afk, cfg.rejoin, cfg.auto, cfg.notify, cfg.perf = false, true, true, true, true, true, 1
		if cfg.lang == "vi" then switchLanguage() end
		if cfg.boost then toggleBoost() end
		for _, paint in ipairs(painters) do paint() end
		for _, paint in ipairs(repaint) do paint() end
		apply()
		store(FILE, cfg)
	end)
	button(p, "💾 Lưu Cài Đặt", 690, 566, 640, 84).Activated:Connect(function()
		notify(store(FILE, cfg) and "Đã lưu cài đặt" or "Không ghi được file")
	end)
end

local macroStatus, historyText
local function buildMacro()
	local p = panel("macro", "▶ Universal Macro")
	macroStatus = text(p, status, 30, 70, 1300, 36, 26, LIGHT)
	button(p, "⏺  Ghi macro", 30, 116, 420, 84).Activated:Connect(record)
	button(p, "▶  Phát macro", 470, 116, 420, 84).Activated:Connect(play)
	button(p, "⏹  Dừng và lưu", 910, 116, 420, 84).Activated:Connect(stop)
	toggle(p, "loop", "Lặp lại", 30, 220)
	toggle(p, "play", "Tự phát khi vào game", 690, 220)
	cycle(p, "delay", "Chờ trước khi tự phát", { 5, 10, 20, 30, 60 }, 30, 320)
	cycle(p, "gap", "Nghỉ giữa các vòng", { 10, 20, 40, 60, 120 }, 690, 320)
	toggle(p, "retry", "Thử lại lệnh bị từ chối", 30, 420)
	local slot = button(p, "Ô macro: " .. cfg.slot, 1010, 24, 320, 64, CARD)
	slot.Activated:Connect(function()
		if recording then return end
		token += 1
		cfg.slot = cfg.slot % 5 + 1
		MACRO = macroFile()
		macro = load(MACRO) or {}
		history = {}
		slot.Text = "Ô macro: " .. cfg.slot
		status = #macro > 0 and ("Đã lưu " .. #macro .. " lệnh") or "Chưa có macro"
		store(FILE, cfg)
	end)
	text(p, hooked and "Hook: sẵn sàng ghi" or "Hook: executor không hỗ trợ", 690, 420, 640, 84, 26, hooked and GREEN or RED, CENTER)
	historyText = text(p, "", 30, 515, 1300, 150, 20, LIGHT)
	historyText.TextWrapped = true
	historyText.TextYAlignment = Enum.TextYAlignment.Top
end

local function buildTeleport()
	local list = scroller(panel("teleport", "💎 Teleport"), 30, 80, 1300, 580)
	local function add(target)
		if target == player then return end
		local b = button(list, target.DisplayName .. " (@" .. target.Name .. ")", 0, 0, 1270, 68, CARD)
		b.Name = tostring(target.UserId)
		b.Activated:Connect(function()
			local mine = player.Character
			local other = target.Character
			if mine and other then
				mine:PivotTo(other:GetPivot() * CFrame.new(0, 0, 4))
				notify("Đã dịch chuyển tới " .. target.DisplayName)
			else
				notify("Chưa tải được nhân vật")
			end
		end)
	end
	for _, p in ipairs(Players:GetPlayers()) do add(p) end
	Players.PlayerAdded:Connect(add)
	Players.PlayerRemoving:Connect(function(p)
		local b = list:FindFirstChild(tostring(p.UserId))
		if b then b:Destroy() end
	end)
end

local function describe(root)
	local lines = {}
	local function add(name, value)
		if #lines < 40 then table.insert(lines, name .. ": " .. tostring(value)) end
	end
	for k, v in pairs(root:GetAttributes()) do add(k, v) end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("ValueBase") then add(d.Name, d.Value) end
		if #lines >= 40 then break end
	end
	return #lines > 0 and table.concat(lines, "\n") or "Không có thông số công khai"
end

local itemInfo, statInfo, selected
local function buildItems()
	local p = panel("items", "📦 Thông Số Vật Phẩm")
	local function output(x)
		local s = scroller(p, x, 180, 640, 480)
		return make("TextLabel", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, TextColor3 = WHITE, Font = Enum.Font.Code, TextSize = 24, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, s)
	end
	itemInfo, statInfo = output(30), output(690)
	itemInfo.Text = "Chưa chọn vật phẩm"
	local picking = false
	button(p, "Chọn vật phẩm", 30, 86, 640, 72).Activated:Connect(function()
		picking = true
		setShown(false)
	end)
	local function choose(position)
		if not picking then return end
		local ray = workspace.CurrentCamera:ScreenPointToRay(position.X, position.Y)
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000)
		if not hit then return end
		selected = hit.Instance:FindFirstAncestorWhichIsA("Model") or hit.Instance
		picking = false
		setShown(true)
	end
	UIS.TouchTapInWorld:Connect(function(position, processed)
		if not processed then choose(position) end
	end)
	UIS.InputBegan:Connect(function(input, processed)
		if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			choose(input.Position)
		end
	end)
end

local function readJson(file)
	return load(file) or {}
end
local BUTTONS = "qqhub_buttons_" .. game.GameId .. ".json"
local savedButtons = readJson(BUTTONS)
local gameName = "PlaceId " .. game.PlaceId
task.spawn(function()
	local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
	if ok and info then gameName = info.Name end
end)

local function words(list)
	local out = {}
	for _, w in ipairs(list) do out[w] = true end
	return out
end
local KEYWORDS = {
	replay = words({ "replay", "retry", "play again", "try again", "replay stage", "retry stage", "replay act", "retry act", "restart" }),
	nextStage = words({ "next", "next stage", "next map", "next level", "next act", "next wave", "continue" }),
	start = words({ "start", "vote start", "start game", "ready" }),
	skip = words({ "skip", "skip wave", "vote skip", "vote to skip", "skip vote" }),
	claim = words({ "claim", "claim all", "collect", "collect all" }),
	lobby = words({ "lobby", "return to lobby", "back to lobby", "return" }),
}
local CLOSE = words({ "close", "ok", "okay", "x", "claim", "continue", "collect" })
local REWARD_NAMES = { "endgift", "gift", "reward", "obtain", "showitem", "loot" }

local function clean(value)
	value = value:lower():gsub("<[^>]->", " "):gsub("%b()", " "):gsub("%b[]", " "):gsub("[%d%p]", " ")
	return (value:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end
local function isText(o)
	return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
end
local function onScreen(o)
	if o:IsA("GuiObject") and o.AbsoluteSize.X <= 0 then return false end
	while o and not o:IsA("LayerCollector") do
		if o:IsA("GuiObject") and not o.Visible then return false end
		o = o.Parent
	end
	return o ~= nil and o.Enabled
end
-- chữ có thể nằm trong nút, hoặc nằm cạnh một nút trong suốt
local function clickable(o)
	local current = o
	for _ = 1, 3 do
		if not current or current:IsA("LayerCollector") then break end
		if current:IsA("GuiButton") then return current end
		current = current.Parent
	end
	for _, sibling in ipairs(o.Parent:GetChildren()) do
		if sibling:IsA("GuiButton") then return sibling end
	end
	return o
end
local function context(o, word)
	local current = o.Parent
	for _ = 1, 3 do
		if not current or current:IsA("LayerCollector") then break end
		for _, d in ipairs(current:GetDescendants()) do
			if isText(d) and clean(d.Text):find(word, 1, true) then return true end
		end
		current = current.Parent
	end
	return false
end

-- 3 cách bấm, đổi lần lượt cho tới khi nút biến mất
local function tapSignals(b)
	if not b:IsA("GuiButton") or not getconnections then return false end
	for _, name in ipairs({ "Activated", "MouseButton1Click", "MouseButton1Down", "MouseButton1Up" }) do
		local ok, list = pcall(getconnections, b[name])
		if ok and #list > 0 then
			if firesignal then
				pcall(firesignal, b[name])
			else
				for _, c in ipairs(list) do pcall(function() c:Fire() end) end
			end
			return true
		end
	end
	return false
end
local function tapScreen(b)
	if shown then return end
	pcall(function()
		local input = game:GetService("VirtualInputManager")
		local at = b.AbsolutePosition + b.AbsoluteSize / 2
		local screen = b:FindFirstAncestorWhichIsA("ScreenGui")
		local inset = (screen and screen.IgnoreGuiInset) and 0 or GuiService:GetGuiInset().Y
		input:SendMouseButtonEvent(at.X, at.Y + inset, 0, true, game, 0)
		task.wait(0.05)
		input:SendMouseButtonEvent(at.X, at.Y + inset, 0, false, game, 0)
	end)
end
local function tapKey(b)
	if not b:IsA("GuiButton") then return end
	pcall(function()
		local input = game:GetService("VirtualInputManager")
		GuiService.SelectedObject = b
		input:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
		input:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
		task.wait(0.1)
		GuiService.SelectedObject = nil
	end)
end
local function press(b, attempt)
	local method = attempt % 3
	if method == 0 then
		if not tapSignals(b) then tapScreen(b) end
	elseif method == 1 then
		tapScreen(b)
	else
		tapKey(b)
	end
end

local function pathOf(o, root)
	local path = {}
	while o and o ~= root do
		table.insert(path, 1, o.Name)
		o = o.Parent
	end
	return path
end
local function follow(path, root)
	for _, name in ipairs(path) do
		root = root and root:FindFirstChild(name)
	end
	return root
end

local function restartMacro()
	if recording or not cfg.play or #macro == 0 then return end
	token += 1
	local mine = token
	status = "Tự phát sau " .. cfg.delay .. " giây"
	task.delay(cfg.delay, function()
		if token == mine and cfg.play then play() end
	end)
end

local presses = setmetatable({}, { __mode = "k" })
local function hideRewards(root)
	local width = workspace.CurrentCamera.ViewportSize.X
	for _, o in ipairs(root:GetDescendants()) do
		if o:IsA("GuiObject") and not o:IsA("GuiButton") and o.Visible and o.AbsoluteSize.X > width * 0.25 and onScreen(o) then
			local name = o.Name:lower():gsub("[^%a]", "")
			local match = false
			for _, pattern in ipairs(REWARD_NAMES) do
				if name:find(pattern, 1, true) then match = true break end
			end
			if match then
				local closer, keep = nil, false
				for _, d in ipairs(o:GetDescendants()) do
					if isText(d) then
						local caption = clean(d.Text)
						if KEYWORDS.replay[caption] or KEYWORDS.nextStage[caption] and caption ~= "continue" then keep = true end
						if CLOSE[caption] and onScreen(d) then closer = clickable(d) end
					end
				end
				-- bảng kết quả có nút Retry/Next thì không được ẩn
				if not keep then
					if closer then tapSignals(closer) end
					o.Visible = false
				end
			end
		end
	end
end

local function autoClick()
	local root = player:FindFirstChildOfClass("PlayerGui")
	if not root then return end
	if cfg.hideRewards then hideRewards(root) end
	local targets = {}
	for _, o in ipairs(root:GetDescendants()) do
		if isText(o) and not o:IsDescendantOf(gui) then
			local caption = clean(o.Text)
			if caption ~= "" and #caption <= 20 then
				local kind
				for key, list in pairs(KEYWORDS) do
					if cfg[key] and list[caption] then kind = key break end
				end
				if not kind and caption == "yes" then
					if cfg.skip and context(o, "skip") then kind = "skip" elseif cfg.start and context(o, "start") then kind = "start" end
				end
				if kind and onScreen(o) then targets[clickable(o)] = kind end
			end
		end
	end
	-- có nút Next thì ưu tiên Next hơn Retry
	for _, kind in pairs(targets) do
		if kind == "nextStage" then
			for b, other in pairs(targets) do
				if other == "replay" then targets[b] = nil end
			end
			break
		end
	end
	local ended, lobbyShown = false, false
	for _, kind in pairs(targets) do
		if kind == "replay" or kind == "nextStage" then ended = true end
		if kind == "lobby" then lobbyShown = true end
	end
	for b, kind in pairs(targets) do
		if kind == "lobby" and not ended then targets[b] = nil end
		if (kind == "replay" or kind == "nextStage") and lobbyShown then targets[b] = nil end
	end
	if cfg.clicker then
		for _, path in ipairs(savedButtons) do
			local b = follow(path, root)
			if b and b:IsA("GuiButton") and onScreen(b) then targets[b] = targets[b] or "custom" end
		end
	end
	for b in pairs(presses) do
		if not targets[b] then presses[b] = nil end
	end
	for b, kind in pairs(targets) do
		local state = presses[b] or { n = 0, at = 0 }
		presses[b] = state
		local wait = kind == "custom" and cfg.every or 1.5
		local allowed = state.n == 0 or (kind == "custom" and cfg.repeatClick) or (kind ~= "custom" and state.n < 9)
		if allowed and os.clock() - state.at >= wait then
			press(b, state.n)
			if state.n == 0 and (kind == "replay" or kind == "nextStage") then
				restartMacro()
				smartReset()
			end
			state.n += 1
			state.at = os.clock()
		end
	end
end

local function scanButtons()
	local root = player:FindFirstChildOfClass("PlayerGui")
	local lines = {}
	for _, o in ipairs(root:GetDescendants()) do
		if not o:IsDescendantOf(gui) and (isText(o) or o:IsA("ImageButton")) and onScreen(o) then
			table.insert(lines, o.ClassName .. " | " .. (isText(o) and o.Text or "") .. " | " .. table.concat(pathOf(o, root), "."))
		end
	end
	local file = "qqhub_scan_" .. game.GameId .. ".txt"
	local ok = pcall(function() writefile(file, table.concat(lines, "\n")) end)
	pcall(function() setclipboard(table.concat(lines, "\n")) end)
	return ok, #lines
end

local mobs = setmetatable({}, { __mode = "k" })
local mobWatch = false
local function watchMobs()
	if mobWatch then return end
	mobWatch = true
	local function add(o)
		if o:IsA("Humanoid") then mobs[o] = true end
	end
	workspace.DescendantAdded:Connect(add)
	for _, o in ipairs(workspace:GetDescendants()) do add(o) end
end
local function farm()
	watchMobs()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end
	local target, best = nil, cfg.range
	for mob in pairs(mobs) do
		local model = mob.Parent
		if model and mob.Health > 0 and model:IsDescendantOf(workspace) and not Players:GetPlayerFromCharacter(model) then
			local d = (model:GetPivot().Position - root.Position).Magnitude
			if d < best then target, best = model, d end
		end
	end
	if not target then return end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool then
		local backpack = player:FindFirstChildOfClass("Backpack")
		tool = backpack and backpack:FindFirstChildOfClass("Tool")
		if tool then humanoid:EquipTool(tool) end
	end
	local goal = target:GetPivot().Position
	if best > 6 then humanoid:MoveTo(goal) end
	if best <= 10 and tool then tool:Activate() end
end

task.spawn(function()
	while task.wait(0.4) do
		if cfg.replay or cfg.nextStage or cfg.start or cfg.skip or cfg.claim or cfg.clicker or cfg.hideRewards or cfg.lobby then pcall(autoClick) end
		if cfg.farm then pcall(farm) end
	end
end)

local gameText
local function buildAutoPlay()
	local p = panel("autoplay", "🎮 Tự Động Chơi")
	gameText = text(p, "", 420, 20, 900, 40, 22, LIGHT, Enum.TextXAlignment.Right)
	local list = scroller(p, 26, 76, 1310, 590)
	list:FindFirstChildOfClass("UIListLayout"):Destroy()
	toggle(list, "replay", "Tự chơi lại", 0, 0)
	toggle(list, "nextStage", "Tự qua màn", 650, 0)
	toggle(list, "start", "Tự bắt đầu", 0, 96)
	toggle(list, "skip", "Tự vote skip", 650, 96)
	toggle(list, "claim", "Tự nhận thưởng", 0, 192)
	toggle(list, "farm", "Tự đánh quái gần nhất", 650, 192)
	toggle(list, "clicker", "Tự bấm nút đã chọn", 0, 288)
	toggle(list, "repeatClick", "Bấm lặp lại", 650, 288)
	cycle(list, "every", "Khoảng cách bấm lặp", { 1, 2, 5, 10, 30 }, 0, 384)
	local reach = button(list, "Tầm đánh: " .. cfg.range, 650, 384, 640, 84, CARD)
	reach.Activated:Connect(function()
		local values = { 30, 60, 100, 200, 500 }
		cfg.range = values[((table.find(values, cfg.range) or 0) % #values) + 1]
		reach.Text = "Tầm đánh: " .. cfg.range
		store(FILE, cfg)
	end)
	button(list, "🏰 Bật chế độ treo thủ thành", 0, 576, 1290, 84).Activated:Connect(function()
		cfg.replay, cfg.start, cfg.skip, cfg.play, cfg.loop = true, true, true, true, false
		store(FILE, cfg)
		for _, paint in ipairs(painters) do paint() end
		if #macro == 0 then
			notify("Hãy ghi macro trước")
		else
			restartMacro()
			notify("Đã bật chế độ treo thủ thành")
		end
		setShown(false)
	end)
	toggle(list, "hideRewards", "Ẩn bảng quà cuối trận", 0, 672)
	button(list, "🔍 Quét nút trên màn hình", 650, 672, 640, 84, CARD).Activated:Connect(function()
		setShown(false)
		task.delay(1, function()
			local ok, count = scanButtons()
			setShown(true)
			notify(ok and ("Đã lưu file quét: " .. count) or "Không ghi được file")
		end)
	end)
	local picking = false
	local count
	button(list, "➕ Thêm nút trong game", 0, 480, 640, 84).Activated:Connect(function()
		setShown(false)
		notify("Chạm vào nút trong game")
		task.delay(0.4, function() picking = true end)
	end)
	count = button(list, "Xóa nút đã chọn: " .. #savedButtons, 650, 480, 640, 84, CARD)
	count.Activated:Connect(function()
		savedButtons = {}
		store(BUTTONS, savedButtons)
		count.Text = "Xóa nút đã chọn: 0"
	end)
	UIS.InputBegan:Connect(function(input)
		if not picking then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local root = player:FindFirstChildOfClass("PlayerGui")
		for _, o in ipairs(root:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)) do
			local b = o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton")
			if b then
				picking = false
				table.insert(savedButtons, pathOf(b, root))
				store(BUTTONS, savedButtons)
				count.Text = "Xóa nút đã chọn: " .. #savedButtons
				setShown(true)
				notify("Đã thêm nút: " .. b.Name)
				return
			end
		end
	end)
end

local function cycle2(parent, key, caption, values, x, y)
	local b = button(parent, caption .. cfg[key], x, y, 640, 84, CARD)
	b.Activated:Connect(function()
		cfg[key] = values[((table.find(values, cfg[key]) or 0) % #values) + 1]
		b.Text = caption .. cfg[key]
		store(FILE, cfg)
	end)
end

local function buildSmart()
	local FILE_AUTO = "qqhub_auto_" .. game.GameId .. ".json"
	local T = load(FILE_AUTO) or {}
	T.place = T.place or {}
	local function keep() store(FILE_AUTO, T) end

	local function encodeLearn(v, depth)
		if typeof(v) == "Instance" and v:IsA("Model") and v:IsDescendantOf(workspace) then
			local e = encode(v, 0)
			e.unit = true
			return e
		elseif typeof(v) == "table" and depth < 6 then
			local list = {}
			for k, x in pairs(v) do table.insert(list, { encode(k, 1), encodeLearn(x, depth + 1) }) end
			return { t = "t", l = list }
		end
		return encode(v, depth)
	end
	local function search(node, match)
		if type(node) ~= "table" then return end
		if match(node) then return node end
		if node.t == "t" then
			for _, pair in ipairs(node.l) do
				local found = search(pair[2], match)
				if found then return found end
			end
		end
	end
	local function find1(template, match)
		for i = 1, template.n do
			local found = search(template.a[i], match)
			if found then return found end
		end
	end
	local function isPosition(node)
		return (node.t == "cf" or node.t == "v") and math.abs(node.c[1]) + math.abs(node.c[2]) + math.abs(node.c[3]) > 5
	end
	local function isUnit(node)
		return node.t == "u" or node.unit == true
	end

	local function send(template, position, unit)
		local spot = position and find1(template, isPosition)
		local function build(node)
			if type(node) ~= "table" then return node end
			if node == spot then
				if node.t == "v" then return position end
				local original = CFrame.new(table.unpack(node.c))
				return original - original.Position + position
			end
			if unit and node.t == "u" then return unit.Name end
			if unit and node.unit then return unit end
			if node.t == "t" then
				local out = {}
				for _, pair in ipairs(node.l) do out[build(pair[1])] = build(pair[2]) end
				return out
			end
			return decode(node)
		end
		task.spawn(function()
			pcall(function()
				local remote = decode(template.r)
				local args = {}
				for i = 1, template.n do args[i] = build(template.a[i]) end
				if remote.ClassName == "RemoteFunction" then
					remote:InvokeServer(table.unpack(args, 1, template.n))
				else
					remote:FireServer(table.unpack(args, 1, template.n))
				end
			end)
		end)
	end

	local function units()
		local template = T.upgrade or T.sell or T.ability
		local node = template and find1(template, isUnit)
		if not node then return end
		local path = table.clone(node.p)
		if node.unit then table.remove(path) end
		local parent = find({ p = path })
		if not parent then return {} end
		local list = {}
		for _, child in ipairs(parent:GetChildren()) do
			if child:IsA("Model") then table.insert(list, child) end
		end
		return list
	end

	local offsets = { { 0, 0 } }
	for ring = 1, 6 do
		for x = -ring, ring do
			for z = -ring, ring do
				if math.max(math.abs(x), math.abs(z)) == ring then table.insert(offsets, { x, z }) end
			end
		end
	end

	local attempts, turn, upgradeTurn, abilityAt = 0, 0, 0, 0
	smartReset = function()
		attempts, turn, upgradeTurn = 0, 0, 0
	end

	local statusLabel
	local function describe()
		return "Đã học: đặt " .. #T.place .. " | nâng " .. (T.upgrade and "✔" or "✖") .. " | skill " .. (T.ability and "✔" or "✖") .. " | bán " .. (T.sell and "✔" or "✖")
	end
	local function refresh()
		if statusLabel then statusLabel.Text = describe() end
	end

	local function step()
		local list = units()
		if cfg.sellWave > 0 and T.sell and T.wave then
			local o = follow(T.wave, player:FindFirstChildOfClass("PlayerGui"))
			local wave = o and tonumber(o.Text:match("%d+"))
			if wave and wave >= cfg.sellWave then
				for _, unit in ipairs(list or {}) do send(T.sell, nil, unit) end
				return
			end
		end
		turn += 1
		local limit = cfg.maxUnits * #T.place
		local canPlace = #T.place > 0 and (not list or #list < limit)
		if canPlace and (turn % 2 == 1 or not T.upgrade or not list or #list == 0) then
			local template = T.place[attempts % #T.place + 1]
			local origin = find1(template, isPosition).c
			local slot = list and attempts or attempts % limit
			local offset = offsets[(slot // #T.place) % #offsets + 1]
			send(template, Vector3.new(origin[1] + offset[1] * cfg.spacing, origin[2], origin[3] + offset[2] * cfg.spacing))
			attempts += 1
		elseif T.upgrade and list and #list > 0 then
			upgradeTurn += 1
			local index = cfg.focus and (upgradeTurn - 1) // 6 or upgradeTurn - 1
			send(T.upgrade, nil, list[index % #list + 1])
		end
		if T.ability and list and os.clock() - abilityAt >= cfg.abilityEvery then
			abilityAt = os.clock()
			for _, unit in ipairs(list) do send(T.ability, nil, unit) end
		end
	end

	task.spawn(function()
		while gui.Parent do
			task.wait(0.8)
			if cfg.smart and not learnHandler then pcall(step) end
		end
	end)

	local p = panel("smart", "🧠 Auto Play Thông Minh")
	statusLabel = text(p, describe(), 30, 68, 1300, 32, 22, LIGHT)
	local list = scroller(p, 26, 108, 1310, 558)
	list:FindFirstChildOfClass("UIListLayout"):Destroy()

	local function learn(kind, x, y, caption)
		button(list, caption, x, y, 312, 76, CARD).Activated:Connect(function()
			if not hooked then
				notify("Executor không hỗ trợ ghi macro")
				return
			end
			watchSpawns(true)
			for _, o in ipairs(workspace:GetDescendants()) do
				if o:IsA("Model") and #o.Name >= 8 and o.Name:find("%d") then spawned[o.Name] = o end
			end
			setShown(false)
			notify("Hãy làm thao tác đó 1 lần trong game")
			learnHandler = function(remote, args)
				local template = { r = encode(remote, 0), n = args.n, a = {} }
				for i = 1, args.n do template.a[i] = encodeLearn(args[i], 0) end
				if kind == "place" then
					if not find1(template, isPosition) then return end
					table.insert(T.place, template)
				else
					if not find1(template, isUnit) then return end
					T[kind] = template
				end
				learnHandler = nil
				watchSpawns(false)
				keep()
				refresh()
				setShown(true)
				notify("Đã học xong")
			end
		end)
	end
	learn("place", 0, 0, "📍 Học: Đặt unit")
	learn("upgrade", 326, 0, "⬆️ Học: Nâng cấp")
	learn("ability", 652, 0, "✨ Học: Skill")
	learn("sell", 978, 0, "💰 Học: Bán")

	button(list, "🚀 BẮT ĐẦU AUTO PLAY", 0, 90, 850, 90).Activated:Connect(function()
		if #T.place == 0 then
			notify("Hãy học thao tác đặt unit trước")
			return
		end
		learnHandler = nil
		cfg.smart, cfg.replay, cfg.start, cfg.skip, cfg.play = true, true, true, true, false
		smartReset()
		store(FILE, cfg)
		for _, paint in ipairs(painters) do paint() end
		setShown(false)
		notify("Auto Play đang chạy")
	end)
	button(list, "🗑 Xóa dữ liệu đã học", 864, 90, 426, 90, CARD).Activated:Connect(function()
		T = { place = {} }
		keep()
		refresh()
	end)

	toggle(list, "smart", "Auto Play thông minh", 0, 194)
	toggle(list, "focus", "Dồn nâng từng unit", 650, 194)
	cycle2(list, "maxUnits", "Số unit mỗi loại: ", { 2, 3, 4, 5, 6, 8 }, 0, 290)
	cycle2(list, "spacing", "Khoảng cách đặt: ", { 3, 4, 5, 7, 10 }, 650, 290)
	cycle2(list, "sellWave", "Bán hết ở wave: ", { 0, 10, 15, 20, 25, 30, 50 }, 0, 386)
	button(list, "🔢 Chọn ô số wave", 650, 386, 640, 84, CARD).Activated:Connect(function()
		setShown(false)
		notify("Chạm vào số wave trong game")
		local connection
		task.delay(0.4, function()
			connection = UIS.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
				local root = player:FindFirstChildOfClass("PlayerGui")
				for _, o in ipairs(root:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)) do
					if o:IsA("TextLabel") and o.Text:match("%d") then
						T.wave = pathOf(o, root)
						keep()
						connection:Disconnect()
						setShown(true)
						notify("Đã học xong")
						return
					end
				end
			end)
		end)
	end)
	toggle(list, "lobby", "Về sảnh sau trận", 0, 482)
end

local EN = {
	{ "Đã học: đặt ", "Learned: place " },
	{ " nâng ", " upgrade " },
	{ " skill ", " ability " },
	{ " bán ", " sell " },
	{ "Auto Play Thông Minh", "Smart Auto Play" },
	{ "Hãy làm thao tác đó 1 lần trong game", "Do that action once in the game" },
	{ "Đã học xong", "Learned" },
	{ "Học: Đặt unit", "Learn: Place" },
	{ "Học: Nâng cấp", "Learn: Upgrade" },
	{ "Học: Skill", "Learn: Ability" },
	{ "Học: Bán", "Learn: Sell" },
	{ "BẮT ĐẦU AUTO PLAY", "START AUTO PLAY" },
	{ "Hãy học thao tác đặt unit trước", "Learn unit placement first" },
	{ "Auto Play đang chạy", "Auto Play is running" },
	{ "Xóa dữ liệu đã học", "Clear learned data" },
	{ "Auto Play thông minh", "Smart Auto Play" },
	{ "Dồn nâng từng unit", "Focus upgrades" },
	{ "Số unit mỗi loại: ", "Units per type: " },
	{ "Khoảng cách đặt: ", "Placement spacing: " },
	{ "Bán hết ở wave: ", "Sell all at wave: " },
	{ "Chọn ô số wave", "Select wave counter" },
	{ "Chạm vào số wave trong game", "Tap the wave number" },
	{ "Về sảnh sau trận", "Return to lobby after match" },
	{ "Tự vote skip", "Auto vote skip" },
	{ "Ẩn bảng quà cuối trận", "Hide end reward popup" },
	{ "Quét nút trên màn hình", "Scan on-screen buttons" },
	{ "Đã lưu file quét: ", "Scan file saved: " },
	{ "Không ghi được file", "Cannot write file" },
	{ "Tùy chỉnh trải nghiệm theo ý của bạn!", "Customize your experience!" },
	{ "Ngôn ngữ giao diện", "Interface language" },
	{ "Ưu tiên hiệu suất", "Performance priority" },
	{ "Thấp", "Low" },
	{ "Trung Bình", "Medium" },
	{ "Cao", "High" },
	{ "Hiển thị thông báo", "Show notifications" },
	{ "Khôi Phục Mặc Định", "Restore Defaults" },
	{ "Lưu Cài Đặt", "Save Settings" },
	{ "Đã lưu cài đặt", "Settings saved" },
	{ "Tác giả:", "Author:" },
	{ "Nền tảng:", "Platform:" },
	{ "Ngày phát hành:", "Release date:" },
	{ "Phiên bản:", "Version:" },
	{ "Cảm ơn bạn đã sử dụng QQ Hub!", "Thanks for using QQ Hub!" },
	{ "Hãy tận hưởng trải nghiệm tuyệt vời nhé! 💜", "Enjoy your experience! 💜" },
	{ "Sao chép script", "Copy script" },
	{ "Sao chép link phản hồi", "Copy feedback link" },
	{ "Đã sao chép", "Copied" },
	{ "Executor không hỗ trợ sao chép", "Executor cannot copy" },
	{ "Thoát QQ Hub", "Exit QQ Hub" },
	{ "Bạn có chắc muốn thoát không?", "Are you sure you want to exit?" },
	{ "Muốn mở lại phải vào lại game", "Rejoin the game to open it again" },
	{ "Hủy", "Cancel" },
	{ "Bật chế độ treo thủ thành", "Start tower defense AFK mode" },
	{ "Đã bật chế độ treo thủ thành", "Tower defense AFK mode on" },
	{ "Hãy ghi macro trước", "Record a macro first" },
	{ "Chào bạn!", "Welcome!" },
	{ "Cùng QQ Hub chinh phục mọi tựa game! ⭐", "Conquer your games with QQ Hub! ⭐" },
	{ "Đơn giản • Mạnh mẽ • Đa năng", "Simple • Powerful • Versatile" },
	{ "Trang Chủ", "Home" },
	{ "Tính Năng", "Features" },
	{ "Cài Đặt", "Settings" },
	{ "Thông Tin Hub", "Hub Info" },
	{ "Thông Tin", "Info" },
	{ "Thoát", "Exit" },
	{ "Phiên bản", "Version" },
	{ "Trạng thái", "Status" },
	{ "Thời gian hoạt động", "Uptime" },
	{ "Mang đến trải nghiệm tốt nhất", "Bringing you the best" },
	{ "cho bạn!", "experience!" },
	{ "Thông Báo", "News" },
	{ " đã ra mắt!", " is here!" },
	{ "Giao diện Purple Neon hoàn toàn mới", "All-new Purple Neon interface" },
	{ "Ghi macro và tự động lặp lại thao tác", "Record and replay your actions" },
	{ "cho các tựa game thủ thành trên Roblox!", "in Roblox tower defense games!" },
	{ "Game thủ thành", "Tower defense" },
	{ "Ghi macro dễ dàng", "Easy recording" },
	{ "Chỉnh thời gian", "Timing control" },
	{ "Bắt Đầu Sử Dụng", "Get Started" },
	{ "Bật FPS Boost", "Enable FPS Boost" },
	{ "Tối ưu hiệu suất, tăng FPS", "Optimize performance, boost FPS" },
	{ "cho game chạy mượt hơn!", "for a smoother game!" },
	{ "Độc Quyền", "Exclusive" },
	{ "Giảm lag, tăng FPS", "Less lag, more FPS" },
	{ "Tối ưu đồ họa", "Lighter graphics" },
	{ "Treo máy mượt hơn", "Smoother AFK" },
	{ "FPS Boost: BẬT", "FPS Boost: ON" },
	{ "FPS Boost đã bật", "FPS Boost enabled" },
	{ "Đã tắt. Vào lại game để khôi phục đồ họa", "Disabled. Rejoin to restore graphics" },
	{ "ESP người chơi", "Player ESP" },
	{ "Thông số vật phẩm", "Item stats" },
	{ "Thông Số Vật Phẩm", "Item Stats" },
	{ "Cài đặt treo máy", "AFK settings" },
	{ "Màn hình đen", "Black screen" },
	{ "Giới hạn 15 FPS khi treo", "Cap 15 FPS while AFK" },
	{ "Chống AFK", "Anti AFK" },
	{ "Tự vào lại khi bị kick", "Rejoin when kicked" },
	{ "Tự chạy khi chuyển server", "Run after teleport" },
	{ "Ghi macro", "Record" },
	{ "Phát macro", "Play" },
	{ "Dừng và lưu", "Stop and save" },
	{ "Lặp lại", "Loop" },
	{ "Tự phát khi vào game", "Autoplay on join" },
	{ "Chờ trước khi tự phát", "Delay before autoplay" },
	{ "Nghỉ giữa các vòng", "Pause between loops" },
	{ "Thử lại lệnh bị từ chối", "Retry rejected actions" },
	{ "Hook: sẵn sàng ghi", "Hook: ready" },
	{ "Hook: executor không hỗ trợ", "Hook: unsupported executor" },
	{ " giây", " s" },
	{ "Sẵn sàng", "Ready" },
	{ "Chưa có macro", "No macro yet" },
	{ "Đang ghi: ", "Recording: " },
	{ "Đang ghi", "Recording" },
	{ "Đang phát: ", "Playing: " },
	{ "Đang phát", "Playing" },
	{ "Đã phát xong", "Finished" },
	{ "Đã dừng", "Stopped" },
	{ "Đã lưu ", "Saved " },
	{ " lệnh", " actions" },
	{ "Không lưu được file", "Could not save file" },
	{ "Executor không hỗ trợ ghi macro", "Executor cannot record macros" },
	{ "Lỗi ở lệnh ", "Error at action " },
	{ "Tự phát sau ", "Autoplay in " },
	{ "Đã dịch chuyển tới ", "Teleported to " },
	{ "Chưa tải được nhân vật", "Character not loaded" },
	{ "Chọn vật phẩm", "Select item" },
	{ "Chưa chọn vật phẩm", "No item selected" },
	{ "Vật phẩm đã biến mất", "Item is gone" },
	{ "Không có thông số công khai", "No public stats" },
	{ "[Người chơi]", "[Player]" },
	{ "Người chơi: ", "Players: " },
	{ "ĐANG TREO", "AFK MODE" },
	{ "Ảnh ", "Image " },
	{ "đang tải", "loading" },
	{ "đã tải nhưng Roblox không hiển thị", "downloaded but Roblox did not show it" },
	{ "executor không có getcustomasset", "executor lacks getcustomasset" },
	{ "executor không ghi được file", "executor cannot write files" },
	{ "không tải được từ GitHub", "GitHub download failed" },
	{ "GitHub không trả về ảnh", "GitHub did not return an image" },
	{ "lỗi ghi file: ", "write error: " },
	{ "getcustomasset lỗi: ", "getcustomasset error: " },
	{ "BẬT", "ON" },
	{ "TẮT", "OFF" },
	{ "Tự Động Chơi", "Auto Play" },
	{ "Tự chơi lại", "Auto replay" },
	{ "Tự qua màn", "Auto next stage" },
	{ "Tự bắt đầu", "Auto start" },
	{ "Tự bỏ qua wave", "Auto skip wave" },
	{ "Tự nhận thưởng", "Auto claim" },
	{ "Tự đánh quái gần nhất", "Auto attack nearest mob" },
	{ "Tự bấm nút đã chọn", "Auto click chosen buttons" },
	{ "Bấm lặp lại", "Repeat clicking" },
	{ "Khoảng cách bấm lặp", "Repeat interval" },
	{ "Tầm đánh: ", "Attack range: " },
	{ "Thêm nút trong game", "Add an in-game button" },
	{ "Chạm vào nút trong game", "Tap a button in the game" },
	{ "Xóa nút đã chọn: ", "Clear chosen buttons: " },
	{ "Đã thêm nút: ", "Button added: " },
	{ "Ô macro: ", "Macro slot: " },
	{ "Ngôn ngữ: Tiếng Việt", "Language: English" },
}
table.sort(EN, function(a, b) return #a[1] > #b[1] end)
local source = setmetatable({}, { __mode = "k" })
local shownText = setmetatable({}, { __mode = "k" })
local function translate(value)
	if cfg.lang == "vi" then return value end
	for _, pair in ipairs(EN) do
		if value:find(pair[1], 1, true) then
			value = value:gsub((pair[1]:gsub("%p", "%%%0")), (pair[2]:gsub("%%", "%%%%")))
		end
	end
	return value
end
local function refresh(o)
	local value = translate(source[o])
	shownText[o] = value
	o.Text = value
end
local function localize(o)
	if not (o:IsA("TextLabel") or o:IsA("TextButton")) then return end
	source[o] = o.Text
	refresh(o)
	o:GetPropertyChangedSignal("Text"):Connect(function()
		if o.Text == shownText[o] then return end
		source[o] = o.Text
		refresh(o)
	end)
end
local function startLanguage()
	for _, o in ipairs(gui:GetDescendants()) do localize(o) end
	gui.DescendantAdded:Connect(localize)
end
function switchLanguage()
	cfg.lang = cfg.lang == "en" and "vi" or "en"
	store(FILE, cfg)
	for o in pairs(source) do refresh(o) end
end

local details
local function buildInfo()
	local p = panel("info", "ℹ️ Thông Tin")
	local logo = box(p, 110, 90, 220, 220, DARK, 36, 2)
	stroke(logo, 0, 3)
	text(logo, "👑\nQQ", 0, 0, 220, 220, 70, WHITE, CENTER, 1)
	picture(logo, "logo.png", 6, 6, 208, 208, 30, 2)
	text(p, "QQ Hub", 40, 326, 360, 44, 36, WHITE, CENTER)
	text(p, VERSION, 40, 372, 360, 30, 22, LIGHT, CENTER)
	text(p, "Play Better · Enjoy More", 40, 406, 360, 30, 20, LIGHT, CENTER)
	for i, row in ipairs({ { "🚀", "Phiên bản:", VERSION }, { "👤", "Tác giả:", "QQ Team" }, { "🎮", "Nền tảng:", "Roblox" }, { "📅", "Ngày phát hành:", "28/12/2026" } }) do
		local y = 84 + (i - 1) * 58
		text(p, row[1], 460, y, 50, 44, 28)
		text(p, row[2], 524, y, 300, 44, 26, LIGHT)
		text(p, row[3], 850, y, 450, 44, 26)
	end
	local thanks = box(p, 460, 326, 860, 96, DARK, 18, 2)
	stroke(thanks, 0.3)
	text(thanks, "Cảm ơn bạn đã sử dụng QQ Hub!", 0, 14, 860, 32, 24, WHITE, CENTER)
	text(thanks, "Hãy tận hưởng trải nghiệm tuyệt vời nhé! 💜", 0, 52, 860, 32, 22, LIGHT, CENTER)
	local function copy(value)
		notify(pcall(function() setclipboard(value) end) and "Đã sao chép" or "Executor không hỗ trợ sao chép")
	end
	button(p, "📋 Sao chép script", 40, 446, 630, 70, CARD).Activated:Connect(function()
		copy('loadstring(game:HttpGet("' .. BASE_URL .. 'QQHub.lua"))()')
	end)
	button(p, "✈️ Sao chép link phản hồi", 690, 446, 630, 70, CARD).Activated:Connect(function()
		copy("https://github.com/zzollyan/QQ-Hub/issues")
	end)
	details = text(p, "", 40, 530, 1280, 140, 17, LIGHT)
	details.TextYAlignment = Enum.TextYAlignment.Top
	details.TextWrapped = true
end

local exitDialog
local function buildExit()
	exitDialog = make("TextButton", { Size = UDim2.fromOffset(1672, 941), BackgroundColor3 = DARK, BackgroundTransparency = 0.25, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 25 }, main)
	round(exitDialog, 28)
	local card = glass(exitDialog, 386, 250, 900, 440, 30, 2)
	card.BackgroundTransparency = 0
	text(card, "🚪", 0, 24, 620, 90, 70, WHITE, CENTER)
	text(card, "Thoát QQ Hub", 0, 126, 620, 56, 44, WHITE, CENTER)
	text(card, "Bạn có chắc muốn thoát không?", 0, 196, 620, 40, 24, LIGHT, CENTER)
	text(card, "Muốn mở lại phải vào lại game", 0, 236, 620, 30, 18, LIGHT, CENTER)
	text(card, "🐱", 620, 60, 250, 250, 130, WHITE, CENTER, 1)
	picture(card, "avatar.png", 630, 70, 230, 230, 115, 2)
	button(card, "✖  Hủy", 50, 320, 370, 80, CARD).Activated:Connect(function()
		exitDialog.Visible = false
	end)
	button(card, "✔  Thoát", 470, 320, 370, 80).Activated:Connect(function()
		for _, key in ipairs({ "smart", "lobby", "black", "afk", "rejoin", "auto", "play", "farm", "esp", "replay", "nextStage", "start", "skip", "claim", "clicker", "hideRewards" }) do
			cfg[key] = false
		end
		token += 1
		recording = false
		watchSpawns(false)
		apply()
		gui:Destroy()
	end)
end
local function confirmExit()
	if exitDialog then exitDialog.Visible = true end
end

local function draggable(grip, target, onTap)
	local active, start, origin, moved
	grip.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			active, start, origin, moved = input, input.Position, target.Position, false
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if not active then return end
		if input == active or input.UserInputType == Enum.UserInputType.MouseMovement then
			local d = input.Position - start
			if d.Magnitude > 8 then moved = true end
			if moved then
				target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
			end
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if active and (input == active or input.UserInputType == Enum.UserInputType.MouseButton1) then
			active = nil
			if not moved and onTap then onTap() end
		end
	end)
end
local function buildWindowControls()
	local grip = make("Frame", { Position = UDim2.fromOffset(270, 0), Size = UDim2.fromOffset(1150, 170), BackgroundTransparency = 1, Active = true, ZIndex = 8 }, main)
	draggable(grip, main)
	local open = button(gui, "QQ", 0, 0, 52, 52, PURPLE, 26, 3)
	open.AnchorPoint = Vector2.new(0.5, 0.5)
	open.Position = UDim2.new(0, 42, 0.3, 0)
	open.TextSize = 22
	draggable(open, open, function() setShown(not shown) end)
	UIS.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.RightShift then setShown(not shown) end
	end)
end

buildWindowControls()
local buildError
for _, build in ipairs({ buildHeader, function() buildSidebar(show) end, buildInfoPanel, buildHome, buildFeatures, buildSettings, buildMacro, buildTeleport, buildItems, buildAutoPlay, buildSmart, buildInfo, buildExit, function() askExit = confirmExit end, paintBoost, startLanguage }) do
	local ok, err = pcall(build)
	if not ok then
		buildError = buildError or tostring(err)
		warn("QQ Hub: " .. tostring(err))
	end
end
if buildError then
	local message = text(main, "QQ Hub error: " .. buildError, 290, 780, 1360, 70, 22, RED, CENTER, 30)
	message.TextWrapped = true
end

local marks = {}
local function unmark(p)
	if marks[p] then
		marks[p].box:Destroy()
		marks[p].tag:Destroy()
		marks[p] = nil
	end
end
Players.PlayerRemoving:Connect(unmark)
local function updateEsp()
	local camera = workspace.CurrentCamera
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if not cfg.esp or not root then
				unmark(p)
			else
				local m = marks[p]
				if not m or m.root ~= root then
					unmark(p)
					m = { root = root }
					m.box = make("BoxHandleAdornment", { Adornee = root, Size = Vector3.new(4, 6, 2), AlwaysOnTop = true, ZIndex = 5, Transparency = 0.7 }, espFolder)
					m.tag = make("BillboardGui", { Adornee = root, Size = UDim2.fromOffset(160, 20), StudsOffset = Vector3.new(0, 4, 0), AlwaysOnTop = true }, espFolder)
					m.name = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12, TextStrokeTransparency = 0.3 }, m.tag)
					marks[p] = m
				end
				local color = p.Team and p.TeamColor.Color or Color3.fromRGB(255, 80, 80)
				m.box.Color3 = color
				m.name.TextColor3 = color
				m.name.Text = p.DisplayName .. " [" .. math.floor((root.Position - camera.CFrame.Position).Magnitude) .. "]"
			end
		end
	end
end

player.Idled:Connect(function()
	if not cfg.afk then return end
	local vu = game:GetService("VirtualUser")
	vu:CaptureController()
	vu:ClickButton2(Vector2.new())
end)

local rejoining = false
GuiService.ErrorMessageChanged:Connect(function(message)
	if message == "" or rejoining or not cfg.rejoin then return end
	rejoining = true
	for _ = 1, 5 do
		task.wait(10)
		if not cfg.rejoin then break end
		pcall(function() TeleportService:Teleport(game.PlaceId, player) end)
	end
	rejoining = false
end)

show("home")
setShown(true)
apply()
if cfg.boost then enableBoost() end

if cfg.play and #macro > 0 then
	local mine = token
	status = "Tự phát sau " .. cfg.delay .. " giây"
	task.delay(cfg.delay, function()
		if token == mine and cfg.play then play() end
	end)
end

local began = os.time()
local elapsed, espClock = 0, 0
RunService.Heartbeat:Connect(function(dt)
	macroStatus.Text = status
	if pages.autoplay.Visible then gameText.Text = gameName end
	stateText.Text = "● " .. (recording and "Đang ghi" or status:find("Đang phát") and "Đang phát" or "Sẵn sàng")
	elapsed += dt
	espClock += dt
	if espClock >= 0.15 then
		espClock = 0
		updateEsp()
	end
	if elapsed < 1 then return end
	local fps = math.floor(frames / elapsed + 0.5)
	frames, elapsed = 0, 0
	local s = os.time() - began
	local clock = string.format("%02d:%02d:%02d", s // 3600, s % 3600 // 60, s % 60)
	local ping = math.floor(player:GetNetworkPing() * 1000)
	uptimeText.Text = clock
	historyText.Text = table.concat(history, "   ")
	blackInfo.Text = "ĐANG TREO\n" .. clock .. "\nFPS: " .. fps .. "\nPing: " .. ping .. " ms\n" .. status
	local report = ""
	for _, name in ipairs({ "banner.jpg", "logo.png", "avatar.png" }) do
		report ..= "\nẢnh " .. name .. ": " .. (imageReport[name] or "đang tải")
	end
	details.Text = "QQ Hub " .. VERSION .. "\nFPS: " .. fps .. "\nPing: " .. ping .. " ms\nNgười chơi: " .. #Players:GetPlayers() .. "\nPlaceId: " .. game.PlaceId .. "\nThời gian hoạt động: " .. clock .. report
	details.Text = (details.Text:gsub("\n", "     "))
	if pages.items.Visible then
		if selected and selected.Parent then
			itemInfo.Text = "[" .. selected.Name .. "]\n" .. describe(selected)
		elseif selected then
			itemInfo.Text = "Vật phẩm đã biến mất"
		end
		statInfo.Text = "[Người chơi]\n" .. describe(player)
	end
end)
