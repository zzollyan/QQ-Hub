if shared.QQHub then return end
shared.QQHub = true
if not game:IsLoaded() then game.Loaded:Wait() end

local BASE_URL = "https://raw.githubusercontent.com/zzollyan/QQ-Hub/main/"

local ART_IDS = { "", "" }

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
local cfg = { boost = false, black = false, cap = true, afk = true, rejoin = true, auto = true, play = false, loop = false, retry = true, esp = false, delay = 10, gap = 20 }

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
local macro = load(MACRO) or {}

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

local function capture(remote, time, args)
	if not recording then return end
	local entry = { d = time - recordStart, r = encode(remote, 0), n = args.n, a = {} }
	for i = 1, args.n do entry.a[i] = encode(args[i], 0) end
	table.insert(macro, entry)
	table.insert(history, 1, #macro .. ". " .. remote.Name)
	history[9] = nil
	status = "Đang ghi: " .. #macro .. " lệnh"
end

local function watched(self)
	return recording and not checkcaller() and typeof(self) == "Instance"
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
local function stop()
	token += 1
	if recording then
		recording = false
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

local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(14, 4, 38)
local CARD = Color3.fromRGB(30, 8, 74)
local PURPLE = Color3.fromRGB(128, 40, 230)
local LIGHT = Color3.fromRGB(200, 155, 255)
local GREEN = Color3.fromRGB(70, 235, 130)

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	i.Parent = parent
	return i
end
local function round(i, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 16) }, i)
	return i
end
local function stroke(i)
	make("UIStroke", { Color = PURPLE, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i)
	return i
end
local function tween(i, time, goal, style)
	local t = TweenService:Create(i, TweenInfo.new(time, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end
local function box(parent, x, y, w, h, color, r)
	return round(make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or CARD, BorderSizePixel = 0 }, parent), r)
end
local function text(parent, value, x, y, w, h, size, color, align)
	return make("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = value, TextSize = size, TextColor3 = color or WHITE, Font = Enum.Font.GothamBold, TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, parent)
end
local function button(parent, value, x, y, w, h, color)
	local b = round(make("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or PURPLE, BorderSizePixel = 0, Text = value, TextSize = 26, TextColor3 = WHITE, Font = Enum.Font.GothamBold, AutoButtonColor = false }, parent))
	b.Activated:Connect(function()
		b.BackgroundTransparency = 0.5
		tween(b, 0.3, { BackgroundTransparency = 0 })
	end)
	return b
end

local gui = make("ScreenGui", { Name = "QQHubGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
if not pcall(function() gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) then
	gui.Parent = player:WaitForChild("PlayerGui")
end

local espFolder = make("Folder", {}, gui)
local blackFrame = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 1 }, gui)
local blackInfo = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = LIGHT, Font = Enum.Font.Code, TextSize = 18, Text = "" }, blackFrame)

local main = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1672, 941), BackgroundColor3 = DARK, BorderSizePixel = 0, Active = true, ZIndex = 2 }, gui)
round(main, 24)
stroke(main)
local scale = make("UIScale", {}, main)

local native = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, main)
do
	local function card(x, y, w, h, color, r)
		return stroke(box(native, x, y, w, h, color or CARD, r or 22))
	end
	local function label(value, x, y, w, h, size, color, align)
		local l = text(native, value, x, y, w, h, size, color, align)
		l.ZIndex = 2
		return l
	end
	local center = Enum.TextXAlignment.Center
	local hero = box(native, 270, 2, 1400, 450, WHITE, 0)
	make("UIGradient", { Rotation = 20, Color = ColorSequence.new(Color3.fromRGB(34, 8, 92), Color3.fromRGB(112, 54, 200)) }, hero)
	box(native, 690, 26, 190, 190, Color3.fromRGB(215, 190, 255), 95).BackgroundTransparency = 0.55
	for _, gate in ipairs({ { 640, 190, 230 }, { 1180, 90, 280 } }) do
		local x, y, w = gate[1], gate[2], gate[3]
		for _, part in ipairs({ { 0, 0, w, 20 }, { 18, 42, w - 36, 12 }, { 40, 0, 18, 190 }, { w - 58, 0, 18, 190 } }) do
			box(native, x + part[1], y + part[2], part[3], part[4], Color3.fromRGB(20, 4, 56), 4).BackgroundTransparency = 0.35
		end
	end

	local side = box(native, 2, 2, 266, 937, Color3.fromRGB(16, 3, 46), 22)
	side.ZIndex = 1
	label("👑", 60, 20, 150, 56, 46, WHITE, center)
	label("QQ", 20, 72, 230, 96, 100, WHITE, center).Font = Enum.Font.FredokaOne
	label("HUB", 20, 162, 230, 66, 62, LIGHT, center).Font = Enum.Font.FredokaOne
	for i, item in ipairs({ { "🏠", "Trang Chủ" }, { "⭐", "Tính Năng" }, { "⚙️", "Cài Đặt" }, { "ℹ️", "Thông Tin" }, { "🚪", "Thoát" } }) do
		local y = ({ 309, 387, 452, 517, 582 })[i]
		label(item[1], 36, y, 52, 63, 30, WHITE, center).ZIndex = 3
		label(item[2], 98, y, 150, 63, 27).ZIndex = 3
	end
	card(20, 824, 228, 92, CARD, 18)
	label("👑 QQ Hub", 20, 840, 228, 34, 26, WHITE, center)
	label("Play Better · Enjoy More", 20, 878, 228, 26, 17, LIGHT, center)

	card(306, 34, 124, 124, PURPLE, 62)
	make("ImageLabel", { Position = UDim2.fromOffset(310, 38), Size = UDim2.fromOffset(116, 116), BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150", ZIndex = 2 }, native)
	label("Chào bạn!", 455, 52, 280, 32, 24)
	label("Cùng QQ Hub chinh phục mọi tựa game! ⭐", 455, 122, 440, 28, 19, LIGHT)
	card(1436, 20, 212, 50, DARK, 25)
	label("–", 1450, 22, 56, 46, 34, WHITE, center)
	label("[ ]", 1518, 22, 56, 46, 24, WHITE, center)
	label("X", 1586, 22, 56, 46, 28, WHITE, center)
	card(1436, 86, 204, 54, DARK, 27)
	label("👑 QQ Hub v0.3", 1436, 86, 204, 54, 20, LIGHT, center)

	label("👑", 330, 188, 90, 70, 58)
	local title = label("QQ HUB", 390, 232, 520, 130, 118)
	title.Font = Enum.Font.FredokaOne
	make("UIStroke", { Color = PURPLE, Thickness = 6 }, title)
	label("Đơn giản • Mạnh mẽ • Đa năng", 404, 376, 500, 40, 30, WHITE)

	card(1283, 238, 366, 322)
	label("⭐ Thông Tin Hub", 1305, 250, 320, 38, 26)
	label("👑  Phiên bản", 1310, 303, 200, 30, 20, LIGHT)
	label("v0.3.1", 1500, 303, 122, 30, 20, WHITE, Enum.TextXAlignment.Right)
	label("⚡  Trạng thái", 1310, 349, 200, 28, 20, LIGHT)
	label("🕒  Thời gian", 1310, 394, 200, 28, 20, LIGHT)
	card(1295, 448, 344, 102, Color3.fromRGB(56, 18, 128), 18)
	label("❝ QQ Hub ❞", 1318, 462, 300, 30, 21)
	label("Mang đến trải nghiệm tốt nhất", 1334, 492, 300, 24, 19)
	label("cho bạn!", 1334, 518, 300, 24, 19)

	card(1286, 581, 364, 268)
	label("📢 Thông Báo", 1308, 592, 320, 38, 26)
	card(1308, 637, 322, 104, DARK, 14)
	label("⭐ QQ Hub v0.3 đã ra mắt!", 1322, 645, 300, 30, 19)
	label("Cảm ơn bạn đã luôn ủng hộ 💜", 1322, 677, 300, 26, 17)
	label("📅 22/12/2026", 1322, 708, 300, 26, 17, LIGHT)
	label("Have Fun!", 1308, 752, 320, 80, 50, LIGHT, center).Font = Enum.Font.FredokaOne

	local function feature(x, w, icon, name, tag, tagColor, line1, line2, big, bullets)
		card(x, 452, w, 368)
		label(icon, x + 20, 470, 52, 52, 36, WHITE, center)
		label(name, x + 76, 470, w - 220, 52, 28)
		local t = box(native, x + w - 140, 479, 126, 34, tagColor, 17)
		t.ZIndex = 2
		text(t, tag, 0, 0, 126, 34, 17, WHITE, center)
		label(line1, x + 30, 525, w - 40, 26, 19, LIGHT)
		label(line2, x + 30, 551, w - 40, 26, 19, LIGHT)
		card(x + 28, 596, 142, 116, DARK, 18)
		label(big, x + 28, 596, 142, 116, 52, LIGHT, center)
		for i, value in ipairs(bullets) do
			local y = 596 + (i - 1) * 40
			local dot = box(native, x + 196, y + 4, 26, 26, PURPLE, 13)
			dot.ZIndex = 2
			text(dot, "✓", 0, 0, 26, 26, 18, WHITE, center)
			label(value, x + 232, y, w - 238, 34, 18)
		end
	end
	feature(290, 486, "▶", "Universal Macro", "🔥 HOT", Color3.fromRGB(190, 30, 100), "Ghi macro và tự động lặp lại thao tác", "cho các tựa game thủ thành trên Roblox!", "🖱", { "Game thủ thành", "Ghi macro dễ dàng", "Tùy chỉnh thời gian" })
	feature(796, 473, "⚡", "FPS Boost", "⭐ Độc Quyền", Color3.fromRGB(120, 84, 20), "Tối ưu hiệu suất, tăng FPS vượt trội", "mượt mà hơn bao giờ hết!", "FPS", { "Giảm lag, tăng FPS", "Tối ưu đồ họa", "Trải nghiệm mượt hơn" })
	for _, b in ipairs({ { 362, 735, 367, "▶  Bắt Đầu Sử Dụng  ›" }, { 863, 735, 358, "🚀  Bật FPS Boost  ›" } }) do
		card(b[1], b[2], b[3], 60, PURPLE, 30).ZIndex = 2
		label(b[4], b[1], b[2], b[3], 60, 25, WHITE, center).ZIndex = 3
	end

	card(290, 863, 1358, 50, CARD, 18)
	label("👑   QQ Hub – Better Experience, Greater Fun!", 312, 863, 700, 50, 22, LIGHT)
	label("⭐", 1600, 863, 40, 50, 24)
end

task.spawn(function()
	if ART_IDS[1] == "" or ART_IDS[2] == "" then return end
	local images = {}
	for i, id in ipairs(ART_IDS) do
		local content = "rbxassetid://" .. id
		pcall(function() content = game:GetObjects(content)[1].Texture end)
		images[i] = make("ImageLabel", { Position = UDim2.fromOffset((i - 1) * 836, 0), Size = UDim2.fromOffset(836, 941), BackgroundTransparency = 1, Image = content, ImageTransparency = 1, ZIndex = 1 }, main)
	end
	for _ = 1, 20 do
		if images[1].IsLoaded and images[2].IsLoaded then
			for _, image in ipairs(images) do image.ImageTransparency = 0 end
			native.Visible = false
			return
		end
		task.wait(0.5)
	end
end)

local open = button(gui, "QQ", 0, 0, 52, 52)
open.AnchorPoint = Vector2.new(0.5, 0.5)
open.Position = UDim2.new(0, 42, 0.3, 0)
open.TextSize = 22
open.ZIndex = 3
open:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)

local shown, maximized = true, false
local function fit()
	local v = workspace.CurrentCamera.ViewportSize
	local ratio = maximized and 1 or 0.88
	return math.min(v.X * ratio / 1672, v.Y * ratio / 941)
end
scale.Scale = fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	if shown then scale.Scale = fit() end
end)
local function setShown(value)
	shown = value
	if shown then
		main.Visible = true
		tween(scale, 0.35, { Scale = fit() }, Enum.EasingStyle.Back)
	else
		tween(scale, 0.2, { Scale = 0 }).Completed:Connect(function()
			if not shown then main.Visible = false end
		end)
	end
end

local function spot(parent, x, y, w, h, r)
	local b = round(make("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 3 }, parent), r)
	b.Activated:Connect(function()
		b.BackgroundTransparency = 0.7
		tween(b, 0.35, { BackgroundTransparency = 1 })
	end)
	return b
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
local grip = make("Frame", { Position = UDim2.fromOffset(270, 0), Size = UDim2.fromOffset(1160, 80), BackgroundTransparency = 1, Active = true, ZIndex = 3 }, main)
draggable(grip, main)
draggable(open, open, function() setShown(not shown) end)
UIS.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.RightShift then setShown(not shown) end
end)

spot(main, 1450, 22, 56, 48).Activated:Connect(function() setShown(false) end)
spot(main, 1518, 22, 56, 48).Activated:Connect(function()
	maximized = not maximized
	main.Position = UDim2.fromScale(0.5, 0.5)
	tween(scale, 0.3, { Scale = fit() })
end)
spot(main, 1586, 22, 56, 48).Activated:Connect(function() setShown(false) end)

text(main, player.DisplayName, 455, 86, 250, 32, 28).ZIndex = 2
local state = text(main, "Sẵn sàng", 1548, 349, 90, 28, 18, GREEN)
local uptime = text(main, "00:00:00", 1525, 394, 97, 28, 18, WHITE, Enum.TextXAlignment.Right)
local highlight = stroke(box(main, 20, 309, 228, 66, PURPLE))
highlight.BackgroundTransparency = 0.7
highlight.ZIndex = 2

local homeSpots = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, main)
local pages = {}
local navY = { home = 309, features = 387, macro = 387, teleport = 387, items = 387, settings = 452, info = 517 }
local current = "home"
local function show(name)
	current = name
	homeSpots.Visible = name == "home"
	for key, p in pairs(pages) do p.Visible = key == name end
	tween(highlight, 0.3, { Position = UDim2.fromOffset(20, navY[name]) })
	if pages[name] then
		pages[name].Position = UDim2.fromOffset(330, 172)
		tween(pages[name], 0.3, { Position = UDim2.fromOffset(290, 172) })
	end
end
for _, item in ipairs({ { "Trang Chủ", "home", 309 }, { "Tính Năng", "features", 387 }, { "Cài Đặt", "settings", 452 }, { "Thông Tin", "info", 517 }, { "Thoát", false, 582 } }) do
	spot(main, 20, item[3], 228, 63).Activated:Connect(function()
		if item[2] then show(item[2]) else setShown(false) end
	end)
end

local toast = stroke(box(main, 536, 960, 600, 64, PURPLE))
toast.ZIndex = 6
toast.Visible = false
local toastText = text(toast, "", 16, 0, 568, 64, 24, WHITE, Enum.TextXAlignment.Center)
local toastId = 0
local function notify(message)
	toastId += 1
	local mine = toastId
	toastText.Text = message
	toast.Visible = true
	tween(toast, 0.3, { Position = UDim2.fromOffset(536, 780) })
	task.delay(3, function()
		if mine == toastId then toast.Visible = false toast.Position = UDim2.fromOffset(536, 960) end
	end)
end

spot(homeSpots, 362, 735, 367, 60, 30).Activated:Connect(function() show("macro") end)
local boostSpot = spot(homeSpots, 863, 735, 358, 60, 30)
local boostOn = stroke(box(homeSpots, 863, 735, 358, 60, PURPLE, 30))
boostOn.ZIndex = 4
boostOn.Visible = false
text(boostOn, "ĐÃ BẬT FPS BOOST", 0, 0, 358, 60, 26, WHITE, Enum.TextXAlignment.Center)
local function enableBoost()
	cfg.boost = true
	store(FILE, cfg)
	startBoost()
	boostOn.Visible = true
end
boostSpot.Activated:Connect(function()
	enableBoost()
	notify("FPS Boost đã bật")
end)
boostOn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		cfg.boost = false
		store(FILE, cfg)
		notify("Đã tắt. Vào lại game để khôi phục đồ họa")
		boostOn.Visible = false
	end
end)

local function panel(name, heading)
	local p = stroke(box(main, 290, 172, 1360, 678, DARK, 20))
	p.BackgroundTransparency = 0.08
	p.Active = true
	p.Visible = false
	p.ZIndex = 4
	pages[name] = p
	text(p, heading, 30, 16, 800, 48, 34)
	return p
end
local function scroller(parent, x, y, w, h)
	local s = make("ScrollingFrame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, parent)
	make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	return s
end

local features = panel("features", "Tính Năng")
for i, f in ipairs({ { "Universal Macro", "macro" }, { "FPS Boost", "boost" }, { "ESP người chơi", "esp" }, { "Teleport", "teleport" }, { "Thông số vật phẩm", "items" }, { "Cài đặt treo máy", "settings" } }) do
	local b = stroke(button(features, f[1], 30 + ((i - 1) % 2) * 660, 90 + ((i - 1) // 2) * 130, 640, 110, CARD))
	b.TextSize = 32
	b.Activated:Connect(function()
		if f[2] == "boost" then
			enableBoost()
			notify("FPS Boost đã bật")
		elseif f[2] == "esp" then
			cfg.esp = not cfg.esp
			store(FILE, cfg)
			notify("ESP: " .. (cfg.esp and "BẬT" or "TẮT"))
		else
			show(f[2])
		end
	end)
end

local normalCap = 60
pcall(function() normalCap = getfpscap() end)
local function apply()
	blackFrame.Visible = cfg.black
	pcall(function() RunService:Set3dRenderingEnabled(not cfg.black) end)
	pcall(function() setfpscap((cfg.black and cfg.cap) and 15 or normalCap) end)
end
local function toggle(parent, key, caption, x, y)
	local b = button(parent, "", x, y, 640, 84, CARD)
	local function paint()
		b.Text = caption .. (cfg[key] and ": BẬT" or ": TẮT")
		tween(b, 0.25, { BackgroundColor3 = cfg[key] and PURPLE or CARD })
	end
	b.Activated:Connect(function()
		cfg[key] = not cfg[key]
		paint()
		apply()
		store(FILE, cfg)
	end)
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

local settingsCard = panel("settings", "Cài Đặt")
toggle(settingsCard, "black", "Màn hình đen", 30, 90)
toggle(settingsCard, "cap", "Giới hạn 15 FPS khi treo", 690, 90)
toggle(settingsCard, "afk", "Chống AFK", 30, 190)
toggle(settingsCard, "rejoin", "Tự vào lại khi bị kick", 690, 190)
toggle(settingsCard, "auto", "Tự chạy khi chuyển server", 30, 290)

local macroCard = panel("macro", "Universal Macro")
local macroStatus = text(macroCard, status, 30, 70, 1300, 36, 26, LIGHT)
button(macroCard, "Ghi macro", 30, 116, 420, 84).Activated:Connect(record)
button(macroCard, "Phát macro", 470, 116, 420, 84).Activated:Connect(play)
button(macroCard, "Dừng và lưu", 910, 116, 420, 84).Activated:Connect(stop)
toggle(macroCard, "loop", "Lặp lại", 30, 220)
toggle(macroCard, "play", "Tự phát khi vào game", 690, 220)
cycle(macroCard, "delay", "Chờ trước khi tự phát", { 5, 10, 20, 30, 60 }, 30, 320)
cycle(macroCard, "gap", "Nghỉ giữa các vòng", { 10, 20, 40, 60, 120 }, 690, 320)
toggle(macroCard, "retry", "Thử lại lệnh bị từ chối", 30, 420)
local hookText = text(macroCard, hooked and "Hook: sẵn sàng ghi" or "Hook: executor không hỗ trợ", 690, 420, 640, 84, 26, hooked and GREEN or Color3.fromRGB(255, 110, 110))
local historyText = text(macroCard, "", 30, 515, 1300, 150, 20, LIGHT)
historyText.TextWrapped = true
historyText.TextYAlignment = Enum.TextYAlignment.Top

local tpCard = panel("teleport", "Teleport")
local tpList = scroller(tpCard, 30, 80, 1300, 580)
local function addTarget(target)
	if target == player then return end
	local b = button(tpList, target.DisplayName .. " (@" .. target.Name .. ")", 0, 0, 1280, 68, CARD)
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
for _, p in ipairs(Players:GetPlayers()) do addTarget(p) end
Players.PlayerAdded:Connect(addTarget)
Players.PlayerRemoving:Connect(function(p)
	local b = tpList:FindFirstChild(tostring(p.UserId))
	if b then b:Destroy() end
end)

local itemCard = panel("items", "Thông Số Vật Phẩm")
local function output(x)
	local s = scroller(itemCard, x, 180, 640, 480)
	return make("TextLabel", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, TextColor3 = WHITE, Font = Enum.Font.Code, TextSize = 24, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, s)
end
local itemInfo = output(30)
local statInfo = output(690)
itemInfo.Text = "Chưa chọn vật phẩm"
local picking, selected = false, nil
button(itemCard, "Chọn vật phẩm", 30, 86, 640, 72, PURPLE).Activated:Connect(function()
	picking = true
	setShown(false)
end)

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

local infoCard = panel("info", "Thông Tin")
local details = text(infoCard, "", 30, 90, 1300, 420, 28)
details.TextYAlignment = Enum.TextYAlignment.Top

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
	state.Text = recording and "Đang ghi" or status:find("Đang phát") and "Đang phát" or "Sẵn sàng"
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
	uptime.Text = clock
	historyText.Text = table.concat(history, "   ")
	blackInfo.Text = "ĐANG TREO\n" .. clock .. "\nFPS: " .. fps .. "\nPing: " .. ping .. " ms\n" .. status
	details.Text = "QQ Hub v0.3.1\nFPS: " .. fps .. "\nPing: " .. ping .. " ms\nNgười chơi: " .. #Players:GetPlayers() .. "\nPlaceId: " .. game.PlaceId .. "\nThời gian hoạt động: " .. clock
	if pages.items.Visible then
		if selected and selected.Parent then
			itemInfo.Text = "[" .. selected.Name .. "]\n" .. describe(selected)
		elseif selected then
			itemInfo.Text = "Vật phẩm đã biến mất"
		end
		statInfo.Text = "[Người chơi]\n" .. describe(player)
	end
end)
