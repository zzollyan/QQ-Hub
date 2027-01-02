local cfg, L, player, UIS = app.cfg, app.L, app.player, app.UIS
local ui = {}
app.ui = ui
app.pages = {}

local function rgb(hex) return Color3.fromHex(hex) end
local DARK = {
	bg = "0B0618", panel = "160D2B", secondary = "C084FC", accent = "E5B5FF", white = "FFFFFF",
	green = "46EB82", red = "FF6E82", gold = "FFC857", dark = "10081F", row = "231343",
}
local LIGHT = {
	bg = "EFE9FC", panel = "FFFFFF", secondary = "6D35C9", accent = "4C1D95", white = "1A0B3B",
	green = "0B7A3E", red = "B81E42", gold = "8F5A00", dark = "DDD0F8", row = "E9DFFC",
}
local C = { primary = rgb("8B35FF"), light = Color3.new(1, 1, 1) }
local function theme()
	local hour = tonumber(os.date("%H")) or 0
	local light = cfg.theme == "light" or cfg.theme == "auto" and hour >= 6 and hour < 18
	for key, hex in pairs(light and LIGHT or DARK) do C[key] = rgb(hex) end
end
theme()
local function on(color)
	return (color.R * 0.3 + color.G * 0.6 + color.B * 0.1) < 0.6 and C.light or C.white
end
ui.C = C
local CENTER, LEFT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Left
ui.CENTER = CENTER

function ui.make(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	i.Parent = parent
	return i
end
local make = ui.make
function ui.tween(i, time, goal, style)
	if not cfg.anim then
		for k, v in pairs(goal) do i[k] = v end
		return
	end
	app.Tween:Create(i, TweenInfo.new(time, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal):Play()
end
local tween = ui.tween
function ui.round(i, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 16) }, i)
	return i
end
local round = ui.round
function ui.stroke(i, color, transparency, thickness)
	return make("UIStroke", { Color = color or C.primary, Transparency = transparency or 0, Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i)
end
local stroke = ui.stroke
function ui.gradient(i, top, bottom, rotation)
	i.BackgroundColor3 = C.white
	make("UIGradient", { Rotation = rotation or 90, Color = ColorSequence.new(top, bottom) }, i)
	return i
end
function ui.box(parent, x, y, w, h, color, r, z)
	return round(make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or C.panel, BorderSizePixel = 0, ZIndex = z or 1 }, parent), r)
end
local box = ui.box
function ui.text(parent, value, x, y, w, h, size, color, align, z)
	return make("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = value, TextSize = size or 20, TextColor3 = color or C.white, Font = Enum.Font.GothamBold, TextXAlignment = align or LEFT, TextWrapped = true, ZIndex = z or 3 }, parent)
end
local text = ui.text

local function press(b)
	local zoom = make("UIScale", {}, b)
	b.Activated:Connect(function()
		if cfg.sound then
			pcall(function()
				local s = make("Sound", { SoundId = "rbxasset://sounds/clickfast.wav", Volume = 0.6 }, game:GetService("SoundService"))
				s:Play()
				task.delay(1, function() s:Destroy() end)
			end)
		end
		if cfg.anim then
			zoom.Scale = 0.95
			tween(zoom, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
end
local function glow(b, target)
	local line = target:FindFirstChildOfClass("UIStroke")
	if not line then return end
	local rest = line.Transparency
	b.MouseEnter:Connect(function() tween(line, 0.2, { Transparency = 0, Thickness = 4 }) end)
	b.MouseLeave:Connect(function() tween(line, 0.2, { Transparency = rest, Thickness = 2 }) end)
end

function ui.button(parent, value, x, y, w, h, color, r, z)
	local b = round(make("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or C.primary, BorderSizePixel = 0, Text = value, TextSize = 20, TextColor3 = on(color or C.primary), Font = Enum.Font.GothamBold, AutoButtonColor = false, TextWrapped = true, ZIndex = z or 3 }, parent), r or 14)
	stroke(b, C.secondary, 0.55)
	press(b)
	glow(b, b)
	return b
end
local button = ui.button
ui.press = press
function ui.on(b, fn)
	local busy = false
	b.Activated:Connect(function()
		if busy then return end
		busy = true
		local done, caption = false, b.Text
		task.delay(0.25, function()
			if not done then b.Text = "⏳ " .. caption end
		end)
		local ok = app.safe(caption, fn)
		done = true
		if b.Text == "⏳ " .. caption then b.Text = caption end
		if ok == false then app.notify(app.L("Lỗi, xem Nhật ký", "Error, see Logs"), "warn") end
		busy = false
	end)
	return b
end
function ui.action(parent, value, x, y, w, h, fn, color)
	return ui.on(button(parent, value, x, y, w, h, color or C.primary), fn)
end
function ui.border(target, color)
	local line = target:FindFirstChildOfClass("UIStroke") or ui.stroke(target, color)
	line.Color, line.Transparency = C.light, 0
	make("UIGradient", { Rotation = 45, Color = ColorSequence.new(color, rgb("E5B5FF")) }, line)
end
function ui.hoverScale(b)
	local zoom = make("UIScale", {}, b)
	b.MouseEnter:Connect(function() ui.tween(zoom, 0.2, { Scale = 1.03 }) end)
	b.MouseLeave:Connect(function() ui.tween(zoom, 0.2, { Scale = 1 }) end)
end

function ui.tooltip(widget, value)
	if not value then return end
	widget.MouseEnter:Connect(function()
		ui.tip.Text = value
		ui.tip.Visible = true
	end)
	widget.MouseLeave:Connect(function() ui.tip.Visible = false end)
end

function ui.card(parent, x, y, w, h, title, color)
	local f = box(parent, x, y, w, h, C.panel, 20, 2)
	f.BackgroundTransparency = 0.04
	stroke(f, color or C.primary, 0.35)
	if title then
		text(f, title, 20, 12, w - 40, 30, 22, color and color or C.accent)
		local line = box(f, 20, 48, w - 40, 2, color or C.primary, 1, 3)
		line.BackgroundTransparency = 0.6
	end
	return f
end

function ui.toggle(parent, x, y, w, caption, key, tip)
	local b = button(parent, "", x, y, w, 52, C.row, 12)
	text(b, caption, 16, 0, w - 96, 52, 18, C.white, LEFT, 4)
	local track = box(b, w - 74, 12, 58, 28, C.dark, 14, 4)
	local knob = box(track, 3, 3, 22, 22, C.light, 11, 5)
	local function paint()
		tween(track, 0.2, { BackgroundColor3 = cfg[key] and C.primary or C.dark })
		tween(knob, 0.2, { Position = UDim2.fromOffset(cfg[key] and 33 or 3, 3) })
	end
	b.Activated:Connect(function()
		app.set(key, not cfg[key])
	end)
	ui.tooltip(b, tip)
	table.insert(ui.painters, paint)
	paint()
	return b
end
function ui.cycle(parent, x, y, w, caption, key, values, labels)
	local b = button(parent, "", x, y, w, 52, C.row, 12)
	local function paint()
		local value = cfg[key]
		local shown = labels and labels[table.find(values, value) or 1] or tostring(value)
		b.Text = caption .. ":  " .. shown .. "  ›"
	end
	b.Activated:Connect(function()
		app.set(key, values[((table.find(values, cfg[key]) or 0) % #values) + 1])
	end)
	table.insert(ui.painters, paint)
	paint()
	return b
end
function ui.input(parent, placeholder, x, y, w, h)
	local t = round(make("TextBox", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C.dark, BorderSizePixel = 0, Text = "", PlaceholderText = placeholder, PlaceholderColor3 = C.secondary, TextColor3 = C.white, TextSize = 18, Font = Enum.Font.GothamMedium, ClearTextOnFocus = false, ClipsDescendants = true, ZIndex = 3 }, parent), 12)
	stroke(t, C.primary, 0.4)
	return t
end
function ui.list(parent, x, y, w, h)
	local s = make("ScrollingFrame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3 }, parent)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	make("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3) }, s)
	return s
end
function ui.clear(list)
	for _, o in ipairs(list:GetChildren()) do
		if o:IsA("GuiObject") then o:Destroy() end
	end
end

local assets = {}
local function isImage(data)
	return type(data) == "string" and #data > 1000 and data:sub(2, 4) == "PNG"
end
local function fetch(name)
	if assets[name] ~= nil then return assets[name] end
	local getAsset = getcustomasset or getsynasset
	if not getAsset or not writefile or not isfile then return false end
	pcall(function()
		if not isfolder("QQ-Hub") then makefolder("QQ-Hub") end
		if not isfolder("QQ-Hub/assets") then makefolder("QQ-Hub/assets") end
	end)
	local path = "QQ-Hub/assets/u1_" .. name
	local ok, cached = pcall(function() return isfile(path) and isImage(readfile(path)) end)
	if not (ok and cached) then
		local saved = false
		for _, url in ipairs({ app.BASE_URL .. "assets/" .. name, app.BASE_URL .. name }) do
			local got, data = pcall(function() return game:HttpGet(url) end)
			if got and isImage(data) then
				saved = pcall(writefile, path, data)
				break
			end
		end
		if not saved then return false end
	end
	local made, id = pcall(getAsset, path)
	assets[name] = made and id or false
	return assets[name]
end
function ui.art(parent, name, rx, ry, rw, rh, x, y, w, h, r, z)
	local label = round(make("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Stretch, ImageRectOffset = Vector2.new(rx, ry), ImageRectSize = Vector2.new(rw, rh), ZIndex = z or 2 }, parent), r or 0)
	task.spawn(function()
		local id = fetch(name)
		if id then
			label.Image = id
		else
			app.imageError = name
		end
	end)
	return label
end

function app.buildUI(start)
	if app.gui then app.gui:Destroy() end
	for _, connection in ipairs(app.binds or {}) do connection:Disconnect() end
	theme()
	app.binds, ui.painters, ui.refresh, app.pages = {}, {}, {}, {}
	local function bind(signal, fn)
		table.insert(app.binds, signal:Connect(fn))
	end
	ui.bind = bind

	local gui = make("ScreenGui", { Name = "QQHubGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	if not pcall(function() gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) then
		gui.Parent = player:WaitForChild("PlayerGui")
	end
	app.gui = gui
	app.blackFrame = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Active = true, Visible = cfg.black }, gui)
	local blackInfo = text(app.blackFrame, "", 0, 0, 400, 200, 18, C.secondary, CENTER)
	blackInfo.AnchorPoint = Vector2.new(0.5, 0.5)
	blackInfo.Position = UDim2.fromScale(0.5, 0.5)

	local main = box(gui, 0, 0, 1672, 941, C.bg, 28, 2)
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.Position = UDim2.fromScale(0.5, 0.5)
	main.Active = true
	stroke(main, C.primary, 0, 3)
	local scale = make("UIScale", {}, main)
	local shown, maximized = true, true
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		return math.min(v.X / 1672, v.Y / 941) * cfg.uiScale / 100 * (maximized and 0.98 or 0.82)
	end
	scale.Scale = fit()
	function app.shown() return shown end
	function app.setShown(value)
		shown = value
		if value then
			main.Visible = true
			tween(scale, 0.3, { Scale = fit() }, Enum.EasingStyle.Back)
		else
			tween(scale, 0.15, { Scale = 0 })
			task.delay(cfg.anim and 0.16 or 0, function()
				if not shown then main.Visible = false end
			end)
		end
	end
	bind(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
		if shown then scale.Scale = fit() end
	end)
	app.rescale = function() if shown then scale.Scale = fit() end end

	local side = box(main, 4, 4, 244, 933, C.dark, 26, 2)
	ui.gradient(side, rgb("1C0A45"), rgb("0B0322"))
	stroke(side, C.primary, 0.4)
	ui.tip = text(main, "", 560, 852, 700, 34, 17, C.white, CENTER, 40)
	ui.tip.BackgroundTransparency = 0.05
	ui.tip.BackgroundColor3 = C.row
	ui.tip.Visible = false
	round(ui.tip, 10)

	app.buildNav(side)
	local function page(name, title, subtitle)
		local p = make("Frame", { Size = UDim2.fromOffset(1672, 941), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, main)
		app.pages[name] = p
		if title then
			local back = button(p, "‹", 266, 18, 52, 56, C.row, 14, 4)
			back.TextSize = 34
			ui.on(back, function() app.show("features") end)
			text(p, title, 332, 16, 640, 40, 34)
			text(p, subtitle, 332, 56, 1100, 24, 17, C.secondary)
		end
		return p
	end
	ui.page = page

	function ui.live(name, fn)
		ui.refresh[name] = ui.refresh[name] or {}
		table.insert(ui.refresh[name], fn)
		app.safe("live " .. name, fn)
	end
	local status = box(main, 260, 894, 1400, 40, C.dark, 14, 6)
	stroke(status, C.primary, 0.4)
	local statusText = text(status, "", 16, 0, 600, 40, 17, C.green, LEFT, 7)
	local clockText = text(status, "", 620, 0, 764, 40, 16, C.accent, Enum.TextXAlignment.Right, 7)

	for _, key in ipairs({ "Home", "Features", "Strategy", "Sessions", "Logs", "Join", "Teleport", "Lobby", "Gameplay", "AutoPlay", "Mis", "Macro", "Summon", "Kaitun", "Settings", "About" }) do
		local ok, err = pcall(app.builders[key])
		if not ok then
			app.log("ERROR", "build " .. key .. ": " .. tostring(err))
			local p = app.pages[string.lower(key)] or page(string.lower(key))
			text(p, "Error: " .. tostring(err), 280, 440, 1300, 120, 20, C.red, CENTER, 20)
		end
	end

	for _, item in ipairs({ { "–", 1488, function() app.setShown(false) end }, { "▢", 1546, function() maximized = not maximized app.rescale() end }, { "✕", 1604, function() app.setShown(false) end } }) do
		local b = button(main, item[1], item[2], 12, 52, 38, C.dark, 12, 12)
		b.Activated:Connect(item[3])
	end
	local grip = make("Frame", { Position = UDim2.fromOffset(260, 0), Size = UDim2.fromOffset(1200, 70), BackgroundTransparency = 1, Active = true, ZIndex = 1 }, main)
	local open = button(gui, "👑", 0, 0, 52, 52, C.primary, 26, 30)
	open.AnchorPoint = Vector2.new(0.5, 0.5)
	open.Position = app.openAt or UDim2.new(0, 40, 0.28, 0)
	local function draggable(handle, target, tap)
		local active, begin, origin, moved
		bind(handle.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				active, begin, origin, moved = input, input.Position, target.Position, false
			end
		end)
		bind(UIS.InputChanged, function(input)
			if not active or (input ~= active and input.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
			local d = input.Position - begin
			if d.Magnitude > 8 then moved = true end
			if moved then target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y) end
		end)
		bind(UIS.InputEnded, function(input)
			if active and (input == active or input.UserInputType == Enum.UserInputType.MouseButton1) then
				active = nil
				if not moved and tap then tap() end
				if target == open then app.openAt = open.Position end
			end
		end)
	end
	draggable(grip, main)
	draggable(open, open, function() app.setShown(not shown) end)
	bind(UIS.InputBegan, function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.RightShift then app.setShown(not shown) end
	end)

	ui.exit = make("TextButton", { Size = UDim2.fromOffset(1672, 941), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30 }, main)
	round(ui.exit, 28)
	local dialog = ui.card(ui.exit, 536, 300, 600, 320)
	text(dialog, "🚪", 0, 24, 600, 70, 56, C.white, CENTER)
	text(dialog, L("Thoát QQ Hub?", "Exit QQ Hub?"), 0, 108, 600, 40, 32, C.white, CENTER)
	text(dialog, L("Mọi chức năng tự động sẽ dừng. Muốn mở lại phải vào lại game.", "All automation stops. Rejoin to open again."), 40, 158, 520, 50, 17, C.secondary, CENTER)
	ui.action(dialog, L("Hủy", "Cancel"), 50, 228, 240, 60, function() ui.exit.Visible = false end, C.row)
	ui.action(dialog, L("Xác nhận thoát", "Confirm"), 310, 228, 240, 60, function()
		for _, key in ipairs({ "replay", "nextStage", "lobby", "start", "skip", "claim", "clicker", "smart", "buff", "play", "kaitun", "esp", "black", "afk", "rejoin", "auto", "hideRewards", "autoSell" }) do
			cfg[key] = false
		end
		app.auto.stop()
		app.state.recording = false
		app.applyScreen()
		app.setEffects(false)
		if app.updateEsp then app.updateEsp() end
		gui:Destroy()
	end, rgb("A32050"))

	app.buildNotifications(gui)

	app.onSet = function(key)
		for _, paint in ipairs(ui.painters) do paint() end
		if key == "black" or key == "cap" then app.applyScreen() end
		if key == "boost" and cfg.boost then app.enableBoost() end
		if key == "noEffects" then app.setEffects(cfg.noEffects) end
		if key == "gfx" then app.setQuality(cfg.gfx) end
		if key == "lowTexture" then app.setLowTexture(cfg.lowTexture) end
		if key == "uiScale" then app.rescale() end
	end

	local began = os.clock()
	local tick = (app.tick or 0) + 1
	app.tick = tick
	task.spawn(function()
		while app.tick == tick and gui.Parent do
			local state = app.state
			local line = state.recording and (state.paused and L("Tạm dừng ghi", "Recording paused") or L("Đang ghi: ", "Recording: ") .. state.total)
				or state.playing and L("Đang phát: ", "Playing: ") .. state.step .. "/" .. state.total .. (state.failed > 0 and ("  •  " .. L("lỗi ", "failed ") .. state.failed) or "")
				or L("Sẵn sàng sử dụng!", "Ready!")
			statusText.Text = "⚡ " .. L("Trạng thái: ", "Status: ") .. line
			clockText.Text = "📅 " .. L("Thời Gian: ", "Date: ") .. os.date("%d/%m/%Y") .. "   |   QQ Hub - Best Hub for Tower Defense Games! 💜"
			if app.blackFrame.Visible then
				blackInfo.Text = "AFK\n" .. line .. "\n" .. math.floor((os.clock() - began) / 60) .. " min"
			end
			if app.updateEsp then app.updateEsp() end
			for name, list in pairs(ui.refresh) do
				if name == app.view and shown then
					for _, fn in ipairs(list) do app.safe("live " .. name, fn) end
				end
			end
			task.wait(0.4)
		end
	end)
	app.show("home")
	if start then app.show(start) end
	app.liveReady = true
end
