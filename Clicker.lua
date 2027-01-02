local player, cfg = app.player, app.cfg
local BUTTONS = "qqhub_buttons_" .. game.GameId .. ".json"
local WAVE = "qqhub_wave_" .. game.GameId .. ".json"
app.savedButtons = app.load(BUTTONS) or {}
local LABELS = "qqhub_labels_" .. game.GameId .. ".json"
local labels = app.load(LABELS) or {}
labels.wave = labels.wave or app.load(WAVE)
local STATS = "qqhub_stats_" .. game.GameId .. ".json"
app.matches = app.load(STATS) or {}
app.stats = { win = 0, lose = 0, clicks = 0, lastClick = "-" }

local function words(list)
	local out = {}
	for _, w in ipairs(list) do out[w] = true end
	return out
end
local KINDS = {
	replay = words({ "replay", "retry", "play again", "try again", "replay stage", "retry stage", "replay act", "retry act" }),
	nextStage = words({ "next", "next stage", "next map", "next level", "next act" }),
	lobby = words({ "lobby", "return to lobby", "back to lobby", "leave" }),
	start = words({ "start", "vote start", "start game", "ready" }),
	skip = words({ "skip wave", "vote skip", "vote to skip", "skip vote", "skip" }),
	claim = words({ "claim", "claim all", "collect all" }),
}
local WIN = words({ "victory", "you win", "you won", "stage completed", "stage complete", "stage cleared" })
local LOSE = words({ "defeat", "you lose", "you lost", "stage failed", "game over" })
local REWARD = { "endgift", "gift", "reward", "obtain", "showitem", "summonresult" }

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
local function buttonOf(o)
	local current = o
	for _ = 1, 3 do
		if not current or current:IsA("LayerCollector") then break end
		if current:IsA("GuiButton") then return current end
		current = current.Parent
	end
	for _, sibling in ipairs(o.Parent:GetChildren()) do
		if sibling:IsA("GuiButton") then return sibling end
	end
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
local function gui() return player:FindFirstChildOfClass("PlayerGui") end

local waveLabel, waveSearch = nil, 0
function app.wave()
	local root = gui()
	if not root then return end
	if labels.wave then
		local o = follow(labels.wave, root)
		return o and tonumber(o.Text:match("%d+"))
	end
	if waveLabel and waveLabel.Parent and onScreen(waveLabel) then
		local n = waveLabel.Text:lower():match("wave%D-(%d+)")
		if n then return tonumber(n) end
	end
	if os.clock() - waveSearch < 2 then return end
	waveSearch = os.clock()
	for _, o in ipairs(root:GetDescendants()) do
		if isText(o) and o.Text:lower():match("wave%D-%d+") and onScreen(o) and not o.Text:lower():find("skip") then
			waveLabel = o
			return tonumber(o.Text:lower():match("wave%D-(%d+)"))
		end
	end
end

local function press(b)
	if getconnections then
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
	elseif firesignal then
		pcall(firesignal, b.Activated)
		return true
	end
	if not cfg.virtual or app.shown() then return false end
	local at = b.AbsolutePosition + b.AbsoluteSize / 2
	local top = gui():GetGuiObjectsAtPosition(at.X, at.Y)[1]
	if not top or (top ~= b and not top:IsDescendantOf(b)) then return false end
	return (pcall(function()
		local input = game:GetService("VirtualInputManager")
		local screen = b:FindFirstAncestorWhichIsA("ScreenGui")
		local inset = (screen and screen.IgnoreGuiInset) and 0 or app.GuiService:GetGuiInset().Y
		input:SendMouseButtonEvent(at.X, at.Y + inset, 0, true, game, 0)
		task.wait(0.05)
		input:SendMouseButtonEvent(at.X, at.Y + inset, 0, false, game, 0)
	end))
end

local function hideRewards(root)
	local width = workspace.CurrentCamera.ViewportSize.X
	for _, o in ipairs(root:GetDescendants()) do
		if o:IsA("GuiObject") and not o:IsA("GuiButton") and o.Visible and o.AbsoluteSize.X > width * 0.25 and onScreen(o) then
			local name = o.Name:lower():gsub("[^%a]", "")
			for _, pattern in ipairs(REWARD) do
				if name:find(pattern, 1, true) then
					local keep = false
					for _, d in ipairs(o:GetDescendants()) do
						if isText(d) then
							local caption = clean(d.Text)
							if KINDS.replay[caption] or KINDS.nextStage[caption] then keep = true end
						end
					end
					if not keep then
						if app.onReward then app.onReward(app.textsOf(o)) end
						o.Visible = false
					end
					break
				end
			end
		end
	end
end

local SKIP_SCENE = words({ "skip", "skip all", "skip animation", "tap to skip", "click to skip", "press to skip", "bỏ qua" })
function app.skipScene()
	local root = gui()
	if not root then return false end
	for _, o in ipairs(root:GetDescendants()) do
		if isText(o) and SKIP_SCENE[clean(o.Text)] and onScreen(o) and not context(o, "wave") then
			local b = buttonOf(o)
			if b and press(b) then return true end
		end
	end
	return false
end

local presses = setmetatable({}, { __mode = "k" })
local ended, lastWave = false, nil
local function scan()
	local root = gui()
	if not root then return end
	if cfg.hideRewards then hideRewards(root) end
	local found, result = {}, nil
	for _, o in ipairs(root:GetDescendants()) do
		if isText(o) and not o:IsDescendantOf(app.gui) then
			local caption = clean(o.Text)
			if caption ~= "" and #caption <= 20 and onScreen(o) then
				if WIN[caption] then result = "win" elseif LOSE[caption] then result = "lose" end
				local kind
				for key, list in pairs(KINDS) do
					if list[caption] then kind = key break end
				end
				if caption == "yes" then
					if context(o, "skip") then kind = "skip" elseif context(o, "start the") then kind = "start" end
				end
				local b = kind and buttonOf(o)
				if b then found[b] = kind end
			end
		end
	end
	if result and not ended then
		app.stats[result] += 1
		if app.onMatch then app.safe("match", app.onMatch, result) end
		table.insert(app.matches, 1, { r = result, s = app.strategy or (cfg.focus and "focus" or "spread"), w = app.wave(), t = os.date("%d/%m %H:%M") })
		app.matches[101] = nil
		app.store(STATS, app.matches)
	end
	ended = result ~= nil

	local hasReplay, hasNext, hasLobby = false, false, false
	for _, kind in pairs(found) do
		if kind == "replay" then hasReplay = true end
		if kind == "nextStage" then hasNext = true end
		if kind == "lobby" then hasLobby = true end
	end
	local atEnd = ended or (hasReplay and (hasNext or hasLobby))
	local targets = {}
	for b, kind in pairs(found) do
		local allow = cfg[kind]
		if kind == "replay" or kind == "nextStage" or kind == "lobby" then allow = allow and atEnd end
		if kind == "replay" and ((hasNext and cfg.nextStage) or (hasLobby and cfg.lobby)) then allow = false end
		if kind == "nextStage" and hasLobby and cfg.lobby then allow = false end
		if allow then targets[b] = kind end
	end
	if cfg.clicker then
		for _, path in ipairs(app.savedButtons) do
			local b = follow(path, root)
			if b and b:IsA("GuiButton") and onScreen(b) then targets[b] = targets[b] or "custom" end
		end
	end
	for b in pairs(presses) do
		if not targets[b] then presses[b] = nil end
	end
	for b, kind in pairs(targets) do
		local p = presses[b] or { n = 0, at = 0 }
		presses[b] = p
		local wait = kind == "custom" and cfg.every or 2.5
		local limit = kind == "custom" and (cfg.repeatClick and math.huge or 1) or 3
		if p.n < limit and os.clock() - p.at >= wait then
			if press(b) then
				app.stats.clicks += 1
				app.stats.lastClick = kind .. " → " .. b.Name
				if p.n == 0 and (kind == "replay" or kind == "nextStage") then
					app.restartMacro()
					app.resetSmart()
				end
			end
			p.n += 1
			p.at = os.clock()
		end
	end
end

task.spawn(function()
	while task.wait(0.6) do
		pcall(scan)
		pcall(function()
			local wave = app.wave()
			if wave and lastWave and wave < lastWave and wave <= 1 then
				app.resetSmart()
				if not app.state.playing then app.restartMacro() end
			end
			lastWave = wave or lastWave
		end)
	end
end)

local function pick(filter, done, message)
	app.setShown(false)
	app.notify(message)
	local connection
	task.delay(0.4, function()
		connection = app.UIS.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			for _, o in ipairs(gui():GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)) do
				local hit = filter(o)
				if hit then
					connection:Disconnect()
					done(hit)
					app.setShown(true)
					return
				end
			end
		end)
	end)
	task.delay(12, function()
		if connection and connection.Connected then
			connection:Disconnect()
			app.setShown(true)
		end
	end)
end
function app.pickButton()
	pick(function(o) return o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton") end, function(b)
		table.insert(app.savedButtons, pathOf(b, gui()))
		app.store(BUTTONS, app.savedButtons)
		app.notify(app.L("Đã thêm nút: ", "Added: ") .. b.Name)
	end, app.L("Chạm vào nút trong game", "Tap a game button"))
end
function app.clearButtons()
	table.clear(app.savedButtons)
	app.store(BUTTONS, app.savedButtons)
end
local function number(value)
	local raw, suffix = value:lower():gsub(",", ""):match("(%d+%.?%d*)%s*([km]?)")
	if not raw then return end
	return tonumber(raw) * (suffix == "k" and 1e3 or suffix == "m" and 1e6 or 1)
end
function app.pickLabel(key)
	pick(function(o) return o:IsA("TextLabel") and o.Text:match("%d") and o end, function(o)
		labels[key] = pathOf(o, gui())
		app.store(LABELS, labels)
		app.notify(app.L("Đã chọn ô số: ", "Label saved: ") .. key)
	end, app.L("Chạm vào con số trong game: ", "Tap the number in game: ") .. key)
end
function app.pickWave() app.pickLabel("wave") end
function app.read(key)
	local root = gui()
	if not root or not labels[key] then return end
	local o = follow(labels[key], root)
	return o and number(o.Text)
end

function app.textsOf(frame)
	local out, images = {}, {}
	for _, d in ipairs(frame:GetDescendants()) do
		if isText(d) and d.Text ~= "" and onScreen(d) then
			table.insert(out, (d.Text:gsub("<[^>]->", "")))
		elseif (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image ~= "" and onScreen(d) then
			table.insert(images, { id = d.Image, size = d.AbsoluteSize.X * d.AbsoluteSize.Y, name = d.Name })
		end
	end
	table.sort(images, function(a, b) return a.size > b.size end)
	return out, images
end
function app.readRewards()
	local root = gui()
	if not root then return {} end
	for _, o in ipairs(root:GetDescendants()) do
		if o:IsA("GuiObject") and not o:IsA("GuiButton") and onScreen(o) then
			local name = o.Name:lower():gsub("[^%a]", "")
			for _, pattern in ipairs(REWARD) do
				if name:find(pattern, 1, true) then return (app.textsOf(o)) end
			end
		end
	end
	return {}
end
function app.pickWindow(done)
	pick(function(o)
		local current = o
		while current.Parent and not current.Parent:IsA("LayerCollector") do current = current.Parent end
		return current
	end, function(frame)
		local texts, images = app.textsOf(frame)
		done(texts, images, pathOf(frame, gui()))
	end, app.L("Chạm vào cửa sổ trong game", "Tap the game window"))
end
function app.readWindow(path)
	local root = gui()
	local frame = root and follow(path, root)
	if not frame or not onScreen(frame) then return end
	return app.textsOf(frame)
end
function app.scanButtons()
	local root = gui()
	local lines = {}
	for _, o in ipairs(root:GetDescendants()) do
		if not o:IsDescendantOf(app.gui) and (isText(o) or o:IsA("ImageButton")) and onScreen(o) then
			table.insert(lines, o.ClassName .. " | " .. (isText(o) and o.Text or "") .. " | " .. table.concat(pathOf(o, root), "."))
		end
	end
	pcall(function() setclipboard(table.concat(lines, "\n")) end)
	local ok = pcall(writefile, "qqhub_scan_" .. game.GameId .. ".txt", table.concat(lines, "\n"))
	app.notify(ok and (app.L("Đã lưu file quét: ", "Scan saved: ") .. #lines) or app.L("Không ghi được file", "Cannot write file"))
end
