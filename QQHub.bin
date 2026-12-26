local BASE_URL = "https://raw.githubusercontent.com/zzollyan/QQ-Hub/a4aef5f9d872f6860a0a7141d44d1324aaa331b1/"

pcall(function()
	if BASE_URL == "" then return end
	if not isfolder("QQ-Hub") then makefolder("QQ-Hub") end
	if not isfolder("QQ-Hub/assets") then makefolder("QQ-Hub/assets") end
	for _, name in ipairs({ "banner.jpg", "logo.png", "avatar.png" }) do
		local path = "QQ-Hub/assets/" .. name
		if not isfile(path) then
			pcall(function() writefile(path, game:HttpGet(BASE_URL .. name)) end)
		end
	end
end)

local SOURCE = [==[
local SRC = ...
if shared.QQHub then return end
shared.QQHub = true
if not game:IsLoaded() then game.Loaded:Wait() end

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
local cfg = { black = false, cap = true, afk = true, rejoin = true, auto = true, play = false, loop = false, esp = false, delay = 10, gap = 20 }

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
	queueTp("local s=" .. string.format("%q", SRC) .. " loadstring(s)(s)")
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
Lighting.GlobalShadows = false
Lighting.FogEnd = 1e9
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(150, 150, 150)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
terrain.WaterWaveSize = 0
terrain.WaterWaveSpeed = 0
terrain.WaterReflectance = 0
pcall(function() terrain.Decoration = false end)
pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
workspace.DescendantAdded:Connect(push)
Lighting.DescendantAdded:Connect(push)
for _, o in ipairs(Lighting:GetDescendants()) do push(o) end
for _, o in ipairs(workspace:GetDescendants()) do push(o) end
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
	if t == "string" or t == "number" or t == "boolean" then return v end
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
local hooked = false

local function capture(remote, time, args)
	local entry = { d = time - recordStart, r = encode(remote, 0), n = args.n, a = {} }
	for i = 1, args.n do entry.a[i] = encode(args[i], 0) end
	table.insert(macro, entry)
	status = "Đang ghi: " .. #macro .. " lệnh"
end

if hookmetamethod and getnamecallmethod and checkcaller then
	local wrap = newcclosure or function(f) return f end
	local old
	old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
		local method = getnamecallmethod()
		if recording and not checkcaller() and typeof(self) == "Instance" then
			local class = self.ClassName
			if (method == "FireServer" and (class == "RemoteEvent" or class == "UnreliableRemoteEvent"))
				or (method == "InvokeServer" and class == "RemoteFunction") then
				task.defer(capture, self, os.clock(), table.pack(...))
				if setnamecallmethod then setnamecallmethod(method) end
			end
		end
		return old(self, ...)
	end))
	hooked = true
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
							remote:InvokeServer(table.unpack(args, 1, entry.n))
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
local DARK = Color3.fromRGB(14, 6, 32)
local CARD = Color3.fromRGB(28, 12, 58)
local PURPLE = Color3.fromRGB(122, 48, 214)
local LIGHT = Color3.fromRGB(196, 150, 255)
local GREEN = Color3.fromRGB(40, 220, 110)

local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	i.Parent = parent
	return i
end
local function round(i, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, i)
	return i
end
local function stroke(i, t)
	make("UIStroke", { Color = PURPLE, Thickness = 1, Transparency = t or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i)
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
local function text(parent, value, x, y, w, h, size, color, bold, center)
	return make("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = value, TextSize = size, TextColor3 = color or WHITE, Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham, TextXAlignment = center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, parent)
end
local function button(parent, value, x, y, w, h, color)
	local b = round(make("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or CARD, BorderSizePixel = 0, Text = value, TextSize = 12, TextColor3 = WHITE, Font = Enum.Font.GothamBold, AutoButtonColor = false }, parent))
	b.MouseEnter:Connect(function() tween(b, 0.15, { BackgroundTransparency = 0.25 }) end)
	b.MouseLeave:Connect(function() tween(b, 0.15, { BackgroundTransparency = 0 }) end)
	return b
end
local function asset(name)
	local ok, id = pcall(function()
		local path = "QQ-Hub/assets/" .. name
		local get = getcustomasset or getsynasset
		if isfile(path) then return get(path) end
	end)
	return ok and id or nil
end
local function picture(parent, name, r)
	local id = asset(name)
	if not id then return end
	return round(make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Crop, ZIndex = 0 }, parent), r)
end

local gui = make("ScreenGui", { Name = "QQHubGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
if not pcall(function() gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) then
	gui.Parent = player:WaitForChild("PlayerGui")
end

local espFolder = make("Folder", {}, gui)
local blackFrame = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 1 }, gui)
local blackInfo = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = LIGHT, Font = Enum.Font.Code, TextSize = 18, Text = "" }, blackFrame)

local main = box(gui, 0, 0, 836, 470, DARK, 14)
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Active = true
main.ClipsDescendants = true
main.ZIndex = 2
stroke(main)
local backdrop = box(main, 0, 0, 836, 470, WHITE, 14)
backdrop.ZIndex = 0
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(46, 20, 92), DARK) }, backdrop)
local moon = box(backdrop, 310, -30, 140, 140, Color3.fromRGB(205, 180, 255), 70)
moon.BackgroundTransparency = 0.75
local scale = make("UIScale", {}, main)

local side = box(main, 0, 0, 137, 470, Color3.fromRGB(19, 7, 44), 14)
local crown = text(side, "👑", 24, 12, 40, 24, 22, WHITE, true, true)
local logo = text(side, "QQ", 0, 30, 137, 70, 62, LIGHT, true, true)
logo.Font = Enum.Font.FredokaOne
make("UIStroke", { Color = PURPLE, Thickness = 3 }, logo)
local logoBox = box(side, 4, 10, 129, 110)
logoBox.BackgroundTransparency = 1
if picture(logoBox, "logo.png", 8) then
	crown.Visible = false
	logo.Visible = false
end

local foot = stroke(box(side, 10, 406, 120, 48, CARD))
text(foot, "👑 QQ Hub", 0, 7, 120, 18, 13, WHITE, true, true)
text(foot, "Play Better · Enjoy More", 0, 27, 120, 14, 9, LIGHT, false, true)

local drag = make("Frame", { Position = UDim2.fromOffset(137, 0), Size = UDim2.fromOffset(590, 34), BackgroundTransparency = 1, Active = true }, main)

local avatar = stroke(box(main, 158, 39, 56, 56, CARD, 28))
make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = asset("avatar.png") or ("rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150") }, avatar)
round(avatar:FindFirstChildOfClass("ImageLabel"), 28)
text(main, "Chào bạn!", 224, 42, 200, 14, 11, LIGHT)
text(main, player.DisplayName .. " ✔", 224, 57, 250, 20, 16, WHITE, true)
text(main, "Chúc bạn có những trải nghiệm tuyệt vời! ✨", 224, 78, 260, 14, 9, LIGHT)
local badge = stroke(box(main, 721, 46, 102, 25, CARD))
text(badge, "👑 QQ Hub v0.2.1", 0, 0, 102, 25, 10, LIGHT, true, true)

local open = button(gui, "QQ", 0, 0, 52, 52, PURPLE)
open.AnchorPoint = Vector2.new(0.5, 0.5)
open.Position = UDim2.new(0, 42, 0.3, 0)
open.Font = Enum.Font.FredokaOne
open.TextSize = 22
open.ZIndex = 3
open:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)

local shown, maximized = true, false
local function fit()
	local v = workspace.CurrentCamera.ViewportSize
	return math.min(maximized and 1.4 or 1, (v.X - 16) / 836, (v.Y - 16) / 470)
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

local controls = box(main, 736, 12, 87, 24, DARK)
button(controls, "–", 0, 0, 29, 24, DARK).Activated:Connect(function() setShown(false) end)
button(controls, "□", 29, 0, 29, 24, DARK).Activated:Connect(function()
	maximized = not maximized
	main.Position = UDim2.fromScale(0.5, 0.5)
	tween(scale, 0.3, { Scale = fit() })
end)
button(controls, "✕", 58, 0, 29, 24, DARK).Activated:Connect(function() setShown(false) end)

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
draggable(drag, main)
draggable(open, open, function() setShown(not shown) end)
UIS.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.RightShift then setShown(not shown) end
end)

local pages, navs = {}, {}
local navOf = { home = 1, features = 2, macro = 2, teleport = 2, items = 2, settings = 3, info = 4 }
local function page(name)
	pages[name] = make("Frame", { Position = UDim2.fromOffset(152, 106), Size = UDim2.fromOffset(671, 352), BackgroundTransparency = 1, Visible = false }, main)
	return pages[name]
end
local function show(name)
	for key, p in pairs(pages) do p.Visible = key == name end
	for i, b in ipairs(navs) do
		tween(b, 0.2, { BackgroundColor3 = i == navOf[name] and PURPLE or Color3.fromRGB(19, 7, 44) })
	end
	pages[name].Position = UDim2.fromOffset(176, 106)
	tween(pages[name], 0.3, { Position = UDim2.fromOffset(152, 106) })
end

for i, item in ipairs({ { "🏠   Trang Chủ", "home" }, { "▦   Tính Năng", "features" }, { "⚙️   Cài Đặt", "settings" }, { "ℹ️   Thông Tin", "info" }, { "🚪   Thoát" } }) do
	local b = button(side, item[1], 10, 141 + (i - 1) * 39, 120, 36, Color3.fromRGB(19, 7, 44))
	b.TextXAlignment = Enum.TextXAlignment.Left
	make("UIPadding", { PaddingLeft = UDim.new(0, 14) }, b)
	navs[i] = b
	b.Activated:Connect(function()
		if item[2] then show(item[2]) else setShown(false) end
	end)
end

local toast = stroke(box(main, 318, 476, 320, 30, PURPLE))
toast.ZIndex = 5
local toastText = text(toast, "", 8, 0, 304, 30, 11, WHITE, true, true)
local toastId = 0
local function notify(message)
	toastId += 1
	local mine = toastId
	toastText.Text = message
	tween(toast, 0.3, { Position = UDim2.fromOffset(318, 392) })
	task.delay(2.5, function()
		if mine == toastId then tween(toast, 0.3, { Position = UDim2.fromOffset(318, 476) }) end
	end)
end

local features = {
	{ "⚡", "Auto Farm", "Macro treo thủ thành", "auto", "macro" },
	{ "⚔️", "Auto Fight", "Chưa hỗ trợ", "auto" },
	{ "👁", "ESP", "Hiển thị người chơi", "tool", "esp" },
	{ "💎", "Teleport", "Dịch chuyển nhanh", "tool", "teleport" },
	{ "📦", "Misc", "Thông số vật phẩm", "tool", "items" },
	{ "⚙️", "Settings", "Tùy chỉnh treo máy", "tool", "settings" },
}
local function tiles(parent)
	local list = {}
	for i, f in ipairs(features) do
		local tile = stroke(button(parent, "", 0, 0, 157, 42, DARK), 0.4)
		text(tile, f[1], 6, 0, 32, 42, 20, LIGHT, true, true)
		text(tile, f[2], 42, 7, 90, 14, 11, WHITE, true)
		text(tile, f[3], 42, 23, 92, 12, 8, LIGHT)
		local arrow = box(tile, 134, 13, 16, 16, PURPLE, 8)
		text(arrow, "→", 0, 0, 16, 16, 11, WHITE, true, true)
		tile.Activated:Connect(function()
			if f[5] == "esp" then
				cfg.esp = not cfg.esp
				store(FILE, cfg)
				notify("ESP: " .. (cfg.esp and "BẬT" or "TẮT"))
			elseif f[5] then
				show(f[5])
			else
				notify("Auto Fight cần viết riêng cho từng game")
			end
		end)
		list[i] = { tile, f[4] }
	end
	local function arrange(filter)
		local n = 0
		for _, entry in ipairs(list) do
			local visible = not filter or entry[2] == filter
			entry[1].Visible = visible
			if visible then
				entry[1].Position = UDim2.fromOffset(8 + (n % 3) * 164, 33 + (n // 3) * 49)
				n += 1
			end
		end
	end
	arrange()
	return arrange
end

local home = page("home")
local banner = stroke(box(home, 0, 0, 471, 158, WHITE, 12))
make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(12, 4, 28), Color3.fromRGB(96, 52, 160)) }, banner)
local art = picture(banner, "banner.jpg", 12)
local title = text(banner, "👑 QQ", 20, 22, 230, 70, 56, Color3.fromRGB(232, 214, 255), true)
title.Font = Enum.Font.FredokaOne
make("UIStroke", { Color = PURPLE, Thickness = 2 }, title)
text(banner, "Hub", 150, 86, 80, 24, 24, LIGHT, true)
local slogan = text(banner, "", 20, 118, 300, 18, 11, LIGHT, true)
local slogans = { "— Khám phá sức mạnh, nâng tầm trải nghiệm! —", "— FPS Boost: treo mát máy, chạy mượt —", "— Macro thủ thành tự động —", "— RightShift hoặc nút QQ để mở menu —" }
local dots = {}
for i = 1, 4 do
	dots[i] = box(banner, 200 + i * 18, 145, 6, 6, LIGHT, 3)
end
if art then
	for _, child in ipairs(banner:GetChildren()) do
		if child:IsA("GuiObject") and child ~= art then child.Visible = false end
	end
end
local slide = 0
local function nextSlide()
	slide = slide % 4 + 1
	slogan.Text = slogans[slide]
	slogan.TextTransparency = 1
	tween(slogan, 0.5, { TextTransparency = 0 })
	for i, d in ipairs(dots) do
		tween(d, 0.3, { Size = UDim2.fromOffset(i == slide and 14 or 6, 6), BackgroundTransparency = i == slide and 0 or 0.5 })
	end
end
nextSlide()

local hub = stroke(box(home, 480, 0, 191, 158, CARD, 12))
text(hub, "⭐ Thông Tin Hub", 12, 8, 170, 18, 12, WHITE, true)
text(hub, "🚀 Phiên bản", 12, 36, 90, 16, 10, LIGHT)
text(hub, "v0.2.1", 130, 36, 55, 16, 10, WHITE, true)
text(hub, "⚡ Trạng thái", 12, 60, 90, 16, 10, LIGHT)
text(hub, "● Hoạt động", 108, 60, 80, 16, 10, GREEN, true)
text(hub, "🕒 Hoạt động", 12, 84, 90, 16, 10, LIGHT)
local uptime = text(hub, "00:00:00", 125, 84, 60, 16, 10, WHITE, true)
local promo = stroke(box(hub, 6, 111, 179, 41, Color3.fromRGB(58, 22, 116)))
text(promo, "⚡ QQ Hub", 10, 6, 150, 15, 11, WHITE, true)
text(promo, "Luôn đồng hành cùng bạn!", 10, 23, 160, 12, 8, LIGHT)

local listCard = stroke(box(home, 0, 169, 494, 131, CARD, 12))
text(listCard, "▦ Danh Sách Tính Năng", 10, 7, 220, 18, 12, WHITE, true)
local arrange = tiles(listCard)
local filters = { { "Tất Cả" }, { "Tự Động", "auto" }, { "Tiện Ích", "tool" } }
local filterIndex = 1
local filterButton = stroke(button(listCard, "Tất Cả ⌄", 419, 6, 66, 20, DARK))
filterButton.TextSize = 10
filterButton.Activated:Connect(function()
	filterIndex = filterIndex % 3 + 1
	filterButton.Text = filters[filterIndex][1] .. " ⌄"
	arrange(filters[filterIndex][2])
end)

local news = stroke(box(home, 497, 169, 174, 155, CARD, 12))
text(news, "📢 Thông Báo", 10, 7, 150, 18, 12, WHITE, true)
local note = stroke(box(news, 8, 30, 158, 52, DARK), 0.3)
text(note, "⭐ QQ Hub đã ra mắt!", 8, 4, 145, 15, 10, LIGHT, true)
text(note, "Cảm ơn bạn đã ủng hộ 💜", 8, 20, 145, 13, 9, WHITE)
text(note, "📅 22/12/2026", 8, 35, 145, 12, 8, LIGHT)
local mascot = box(news, 8, 86, 158, 64, CARD)
mascot.BackgroundTransparency = 1
text(mascot, "🐱 Thank you!", 0, 0, 158, 64, 18, LIGHT, true, true)

local bar = stroke(box(home, 0, 325, 671, 27, CARD))
text(bar, "👑  QQ Hub – Better Experience, Greater Fun!", 14, 0, 400, 27, 11, LIGHT, true)
text(bar, "◆", 645, 0, 20, 27, 12, LIGHT, true, true)

local function panel(name, heading)
	local card = stroke(box(page(name), 0, 0, 671, 352, CARD, 12))
	text(card, heading, 14, 10, 500, 20, 14, WHITE, true)
	return card
end
local function scroller(parent, x, y, w, h)
	local s = make("ScrollingFrame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, parent)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	return s
end

tiles(panel("features", "▦ Tính Năng"))

local normalCap = 60
pcall(function() normalCap = getfpscap() end)
local function apply()
	blackFrame.Visible = cfg.black
	pcall(function() RunService:Set3dRenderingEnabled(not cfg.black) end)
	pcall(function() setfpscap((cfg.black and cfg.cap) and 15 or normalCap) end)
end
local function toggle(parent, key, caption, x, y)
	local b = button(parent, "", x, y, 315, 38, DARK)
	local function paint()
		b.Text = caption .. (cfg[key] and ": BẬT" or ": TẮT")
		tween(b, 0.25, { BackgroundColor3 = cfg[key] and PURPLE or DARK })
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
	local b = button(parent, caption .. ": " .. cfg[key] .. " giây", x, y, 315, 38, DARK)
	b.Activated:Connect(function()
		cfg[key] = values[((table.find(values, cfg[key]) or 0) % #values) + 1]
		b.Text = caption .. ": " .. cfg[key] .. " giây"
		store(FILE, cfg)
	end)
end

local settingsCard = panel("settings", "⚙️ Cài Đặt")
toggle(settingsCard, "black", "Màn hình đen", 14, 42)
toggle(settingsCard, "cap", "Giới hạn 15 FPS khi treo", 342, 42)
toggle(settingsCard, "afk", "Chống AFK", 14, 88)
toggle(settingsCard, "rejoin", "Tự vào lại khi bị kick", 342, 88)
toggle(settingsCard, "auto", "Tự chạy khi chuyển server", 14, 134)

local macroCard = panel("macro", "⚡ Auto Farm")
local macroStatus = text(macroCard, status, 14, 36, 640, 20, 12, LIGHT)
button(macroCard, "Ghi macro", 14, 64, 209, 40, PURPLE).Activated:Connect(record)
button(macroCard, "Phát macro", 231, 64, 209, 40, PURPLE).Activated:Connect(play)
button(macroCard, "Dừng và lưu", 448, 64, 209, 40, PURPLE).Activated:Connect(stop)
toggle(macroCard, "loop", "Lặp lại", 14, 116)
toggle(macroCard, "play", "Tự phát khi vào game", 342, 116)
cycle(macroCard, "delay", "Chờ trước khi tự phát", { 5, 10, 20, 30, 60 }, 14, 162)
cycle(macroCard, "gap", "Nghỉ giữa các vòng", { 10, 20, 40, 60, 120 }, 342, 162)

local tpCard = panel("teleport", "💎 Teleport")
local tpList = scroller(tpCard, 14, 40, 643, 300)
local function addTarget(target)
	if target == player then return end
	local b = button(tpList, target.DisplayName .. " (@" .. target.Name .. ")", 0, 0, 636, 34, DARK)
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

local itemCard = panel("items", "📦 Thông Số Vật Phẩm")
local function output(x)
	local s = scroller(itemCard, x, 84, 315, 256)
	return make("TextLabel", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, TextColor3 = WHITE, Font = Enum.Font.Code, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, s)
end
local itemInfo = output(14)
local statInfo = output(342)
itemInfo.Text = "Chưa chọn vật phẩm"
local picking, selected = false, nil
button(itemCard, "Chọn vật phẩm", 14, 40, 315, 36, PURPLE).Activated:Connect(function()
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

local infoCard = panel("info", "ℹ️ Thông Tin")
local details = text(infoCard, "", 14, 44, 640, 200, 13, WHITE)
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

if cfg.play and #macro > 0 then
	local mine = token
	status = "Tự phát sau " .. cfg.delay .. " giây"
	task.delay(cfg.delay, function()
		if token == mine and cfg.play then play() end
	end)
end

local began = os.time()
local elapsed, espClock, slideClock = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	macroStatus.Text = status
	elapsed += dt
	espClock += dt
	slideClock += dt
	if espClock >= 0.15 then
		espClock = 0
		updateEsp()
	end
	if slideClock >= 4 then
		slideClock = 0
		nextSlide()
	end
	if elapsed < 1 then return end
	local fps = math.floor(frames / elapsed + 0.5)
	frames, elapsed = 0, 0
	local s = os.time() - began
	local clock = string.format("%02d:%02d:%02d", s // 3600, s % 3600 // 60, s % 60)
	local ping = math.floor(player:GetNetworkPing() * 1000)
	uptime.Text = clock
	blackInfo.Text = "ĐANG TREO\n" .. clock .. "\nFPS: " .. fps .. "\nPing: " .. ping .. " ms\n" .. status
	details.Text = "QQ Hub v0.2.1\nFPS: " .. fps .. "\nPing: " .. ping .. " ms\nNgười chơi: " .. #Players:GetPlayers() .. "\nPlaceId: " .. game.PlaceId .. "\nThời gian hoạt động: " .. clock
	if pages.items.Visible then
		if selected and selected.Parent then
			itemInfo.Text = "[" .. selected.Name .. "]\n" .. describe(selected)
		elseif selected then
			itemInfo.Text = "Vật phẩm đã biến mất"
		end
		statInfo.Text = "[Người chơi]\n" .. describe(player)
	end
end)
]==]

loadstring(SOURCE)(SOURCE)
