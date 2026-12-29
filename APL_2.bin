--[[
  QQ Hub - Anime Pixel Legends
  Cách hoạt động: mỗi tính năng là một "tác vụ". Bạn bấm "Record" rồi chạm các nút trong game
  một lần, hub lưu lại và tự lặp. Không cần biết Remote của game.
  Muốn thêm tính năng: thêm 1 dòng vào bảng TASKS.
]]
local VERSION = "v1.2"
if shared.QQAPL then return end
shared.QQAPL = true
if not game:IsLoaded() then game.Loaded:Wait() end

local SELF_URL = "https://raw.githubusercontent.com/zzollyan/QQ-Hub/main/APL.lua"

-- ===================== TẢI THƯ VIỆN GUI =====================
local Rayfield = loadstring(game:HttpGet("https://raw.githubusercontent.com/sirius-menu/rayfield/refs/heads/main/source.lua"))()

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ===================== CẤU HÌNH (LƯU / TẢI) =====================
local FILE = "qqapl_" .. game.GameId .. ".json"
local cfg = {
	lang = "en", enabled = {}, steps = {}, priority = {}, every = {}, labels = {},
	antiAfk = true, reconnect = true, autoRun = true,
	retry = false, revive = false, nextStage = false, claimPopup = false, voteSkip = false, hideRewards = false, fullAuto = false, maxSpeed = 2,
	gemReserve = 0, tokenReserve = 0, resetWave = 0, codes = {}, usedCodes = {},
}
local function loadConfig()
	local ok, data = pcall(function()
		if isfile(FILE) then return HttpService:JSONDecode(readfile(FILE)) end
	end)
	if ok and type(data) == "table" then
		for k, v in pairs(data) do cfg[k] = v end
	end
end
local function save()
	return pcall(function() writefile(FILE, HttpService:JSONEncode(cfg)) end)
end
loadConfig()

local function L(en, vi)
	return cfg.lang == "vi" and vi or en
end

-- ===================== DANH SÁCH TÁC VỤ =====================
-- kind: "mode" = chạy theo hàng đợi ưu tiên, "appear" = chạy 1 lần khi nút đầu tiên xuất hiện,
--       "repeat" = bấm lặp nhanh, "timer" = chạy định kỳ
-- spend = tốn tài nguyên, không được bật bởi 1-Click AFK
local TASKS = {}
local ORDER = {}
local function task_(id, tab, kind, every, en, vi, spend)
	TASKS[id] = { id = id, tab = tab, kind = kind, every = every, en = en, vi = vi, spend = spend }
	table.insert(ORDER, id)
end
task_("story", "farm", "mode", 5, "Auto Story (chapter, stage, difficulty)", "Tự đánh Story (chương, màn, độ khó)")
task_("powergate", "farm", "mode", 30, "Auto Power Gate", "Tự đánh Power Gate")
task_("infinite", "farm", "mode", 5, "Auto Infinite / Endless", "Tự đánh Infinite / Endless")
task_("reset", "farm", "timer", 3, "Reset Wave steps", "Thao tác Reset Wave")
task_("battle", "farm", "appear", 1, "Auto Battle + Max Speed", "Tự đánh + tốc độ tối đa")
task_("ultimate", "farm", "repeat", 2, "Auto Ultimate / Special", "Tự dùng Ultimate / Special")
task_("gearability", "farm", "repeat", 3, "Auto Gear Ability", "Tự dùng kỹ năng Gear")

task_("raid", "raids", "mode", 60, "Auto Raid (boss, difficulty)", "Tự đánh Raid (boss, độ khó)")
task_("bossrush", "raids", "mode", 60, "Auto Boss Rush", "Tự đánh Boss Rush")
task_("elemental", "raids", "mode", 60, "Auto Elemental Rush (+ team)", "Tự đánh Elemental Rush (+ đội)")
task_("worldboss", "raids", "mode", 120, "Auto World Boss", "Tự đánh World Boss")
task_("guildboss", "raids", "mode", 300, "Auto Guild Boss", "Tự đánh Guild Boss")
task_("secretfight", "raids", "appear", 1, "Secret Boss: Fight", "Secret Boss: Đánh")
task_("secretskip", "raids", "appear", 1, "Secret Boss: Skip", "Secret Boss: Bỏ qua")

task_("freesummon", "summon", "timer", 300, "Auto Free Summon", "Tự triệu hồi miễn phí")
task_("summon", "summon", "timer", 8, "Auto Summon (banner, x1/x10/x50)", "Tự triệu hồi (banner, x1/x10/x50)", true)
task_("bestteam", "summon", "timer", 300, "Auto Best Team", "Tự xếp đội mạnh nhất")
task_("levelteam", "summon", "timer", 180, "Auto Level Team (XP Scroll)", "Tự lên cấp đội (XP Scroll)", true)
task_("duplicates", "summon", "timer", 180, "Auto Apply Duplicates", "Tự dùng tướng trùng", true)
task_("awaken", "summon", "timer", 300, "Auto Awaken", "Tự thức tỉnh", true)

task_("bestgear", "gear", "timer", 180, "Auto Equip Best Gear", "Tự mặc Gear tốt nhất")
task_("upgrade", "gear", "timer", 60, "Auto Upgrade Gear", "Tự nâng cấp Gear", true)
task_("limitbreak", "gear", "timer", 120, "Auto Limit Break", "Tự Limit Break", true)
task_("reforge", "gear", "timer", 60, "Auto Reforge", "Tự Reforge", true)
task_("salvage", "gear", "timer", 300, "Auto Salvage", "Tự phân rã đồ", true)
task_("crest", "gear", "timer", 30, "Auto Crest Roll", "Tự quay Crest", true)
task_("hatch", "gear", "timer", 30, "Auto Hatch Pet Egg", "Tự ấp trứng Pet", true)
task_("beastegg", "gear", "timer", 30, "Auto Hatch Beast Egg", "Tự ấp Beast Egg", true)
task_("fusepet", "gear", "timer", 180, "Auto Fuse Pet", "Tự ghép Pet", true)
task_("bestpet", "gear", "timer", 180, "Auto Equip Best Pet", "Tự dùng Pet mạnh nhất")
task_("sellpet", "gear", "timer", 300, "Auto Sell Extra Pets", "Tự bán Pet thừa", true)

task_("claim", "utility", "timer", 300, "Auto Claim (Daily, Mission, Offline, Gift)", "Tự nhận thưởng (Daily, Mission, Offline, Gift)")
task_("code", "utility", "timer", 30, "Auto Redeem Codes", "Tự nhập Code")
task_("ramen", "utility", "timer", 600, "Auto Cook & Eat Ramen", "Tự nấu và ăn Ramen")
task_("guild", "utility", "timer", 3600, "Auto Guild Check-in & Claim", "Tự điểm danh và nhận thưởng Guild")

local function nameOf(t)
	return L(t.en, t.vi)
end
local function notify(content, title)
	Rayfield:Notify({ Title = title or "QQ Hub", Content = content, Duration = 4 })
end

-- ===================== ĐỊNH VỊ NÚT TRONG GAME =====================
-- Chuẩn hóa chữ: "<b>Retry (10)</b>" -> "retry"
local function clean(value)
	value = value:lower():gsub("<[^>]->", " "):gsub("%b()", " "):gsub("%b[]", " "):gsub("[%d%p]", " ")
	return (value:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end
local function isText(o)
	return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
end
-- Lưu đường dẫn kèm thứ tự để phân biệt các ô trùng tên
local function pathOf(o)
	local path = {}
	while o and o ~= playerGui do
		local index = 0
		for _, sibling in ipairs(o.Parent:GetChildren()) do
			if sibling.Name == o.Name then
				index += 1
				if sibling == o then break end
			end
		end
		table.insert(path, 1, { o.Name, index })
		o = o.Parent
	end
	return path
end
local function follow(path)
	local current = playerGui
	for _, part in ipairs(path or {}) do
		local count, found = 0, nil
		for _, child in ipairs(current:GetChildren()) do
			if child.Name == part[1] then
				count += 1
				found = child
				if count == part[2] then break end
			end
		end
		if not found then return end
		current = found
	end
	return current
end
local function onScreen(o)
	while o and o ~= playerGui do
		if o:IsA("GuiObject") and not o.Visible then return false end
		if o:IsA("LayerCollector") and not o.Enabled then return false end
		o = o.Parent
	end
	return o == playerGui
end
local hubVisible -- khai báo ở phần giao diện
-- Cách 1: gọi thẳng sự kiện của nút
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
-- Cách 2: chạm vào màn hình (bỏ qua khi bảng hub đang mở để không bấm nhầm vào hub)
local function tapScreen(b)
	if hubVisible() then return end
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
-- Cách 3: chọn nút rồi nhấn Enter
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
	local method = (attempt or 0) % 3
	if method == 0 then
		if not tapSignals(b) then tapScreen(b) end
	elseif method == 1 then
		tapScreen(b)
	else
		tapKey(b)
	end
end

-- ===================== ĐỌC CHỈ SỐ =====================
local UNITS = { k = 1e3, m = 1e6, b = 1e9, t = 1e12 }
local function numberFrom(value)
	local digits, suffix = tostring(value):gsub(",", ""):match("([%d%.]+)%s*([kKmMbBtT]?)")
	local n = tonumber(digits)
	return n and n * (UNITS[suffix:lower()] or 1)
end
local function readLabel(key)
	local o = follow(cfg.labels[key])
	if o and (o:IsA("TextLabel") or o:IsA("TextButton")) then return numberFrom(o.Text), o.Text end
end

-- ===================== CHẠY TÁC VỤ =====================
local running, paused = true, false
local lastRun, wasVisible, failed = {}, {}, {}
local lastSpendRun = 0
local recording = nil -- đang ghi thao tác thì tạm ngưng chạy tác vụ

local function waitButton(step, timeout)
	local limit = os.clock() + timeout
	repeat
		local b = follow(step.path)
		if b and onScreen(b) then return b end
		task.wait(0.15)
	until os.clock() > limit or not running
end

local function runSteps(id, code)
	local t = TASKS[id]
	local previous
	for index, step in ipairs(cfg.steps[id] or {}) do
		if not running or paused or not cfg.enabled[id] then return false end
		-- bước đầu chờ ngắn: nếu không ở đúng màn hình thì nhường tác vụ khác
		local b = waitButton(step, index == 1 and 0.5 or 3)
		for attempt = 1, 2 do
			if b or not previous or not running or not onScreen(previous) then break end
			press(previous, attempt)
			b = waitButton(step, 3)
		end
		if not b then
			if index > 1 and not failed[id] then
				failed[id] = true
				notify(nameOf(t) .. L(": stopped at step ", ": dừng ở bước ") .. index)
			end
			return false
		end
		if step.box then
			if code then b.Text = code end
		else
			press(b)
			previous = b
		end
		task.wait(math.clamp(step.wait or 0.6, 0.2, 5))
	end
	failed[id] = nil
	return true
end

local function allowed(id)
	if (id == "summon") and cfg.gemReserve > 0 then
		local gems = readLabel("gems")
		if not gems or gems <= cfg.gemReserve then return false end
	end
	if id == "reset" then
		local wave = readLabel("wave")
		if cfg.resetWave <= 0 or not wave or wave < cfg.resetWave then return false end
	end
	return true
end

local function execute(id)
	lastRun[id] = os.clock()
	if not allowed(id) then return end
	if id == "code" then
		for _, code in ipairs(cfg.codes) do
			if not cfg.usedCodes[code] and runSteps(id, code) then
				cfg.usedCodes[code] = true
				save()
			end
		end
		return
	end
	if id == "summon" or id == "freesummon" or id == "hatch" or id == "beastegg" or id == "crest" then
		lastSpendRun = os.clock()
	end
	runSteps(id)
end

local function priorityOf(id)
	return cfg.priority[id] or table.find(ORDER, id)
end
local function sortedIds()
	local ids = table.clone(ORDER)
	table.sort(ids, function(a, b)
		local x, y = priorityOf(a), priorityOf(b)
		if x == y then return table.find(ORDER, a) < table.find(ORDER, b) end
		return x < y
	end)
	return ids
end

-- Nút tự bấm theo chữ (màn kết quả trận)
local function words(list)
	local out = {}
	for _, w in ipairs(list) do out[w] = true end
	return out
end
local WORDS = {
	retry = words({ "retry", "replay", "play again", "try again", "replay stage", "retry stage", "restart" }),
	revive = words({ "revive", "use revive" }),
	nextStage = words({ "next", "next stage", "next map", "next level", "next act", "next wave", "next floor", "continue" }),
	claimPopup = words({ "claim", "claim all", "collect", "collect all" }),
	voteSkip = words({ "skip", "skip wave", "vote skip", "vote to skip", "skip vote" }),
}
WORDS.autoStart = words({ "start", "start battle", "fight", "vote start" })
WORDS.autoBattle = words({ "auto", "auto off", "auto battle", "auto battle off" })
WORDS.ultimate = words({ "ultimate", "ult", "special", "use ultimate", "use special", "ability" })
-- Các nhóm được bật kèm khi Full Auto Play
local FULL = { retry = true, nextStage = true, claimPopup = true, voteSkip = true, autoStart = true, autoBattle = true, ultimate = true }
local function active(key)
	return cfg[key] or (cfg.fullAuto and FULL[key])
end
local CLOSE = words({ "close", "ok", "okay", "x", "claim", "continue", "collect" })
local REWARD_NAMES = { "endgift", "gift", "reward", "obtain", "showitem", "loot" }

-- Chữ có thể nằm trong nút, hoặc nằm cạnh một nút trong suốt
local function clickable(o)
	local current = o
	for _ = 1, 3 do
		if not current or current == playerGui then break end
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

local function hideRewards()
	local width = workspace.CurrentCamera.ViewportSize.X
	for _, o in ipairs(playerGui:GetDescendants()) do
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
						if WORDS.retry[caption] or (WORDS.nextStage[caption] and caption ~= "continue") then keep = true end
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

local presses = setmetatable({}, { __mode = "k" })
local function watchWords()
	if cfg.hideRewards then hideRewards() end
	if not (cfg.fullAuto or cfg.retry or cfg.revive or cfg.nextStage or cfg.claimPopup or cfg.voteSkip) then return end
	local targets = {}
	for _, o in ipairs(playerGui:GetDescendants()) do
		if isText(o) then
			local caption = clean(o.Text)
			if caption ~= "" and #caption <= 20 then
				local kind
				for key, list in pairs(WORDS) do
					if active(key) and list[caption] then kind = key break end
				end
				if not kind and caption == "yes" and active("voteSkip") and context(o, "skip") then kind = "voteSkip" end
				if kind and onScreen(o) then targets[clickable(o)] = kind end
				kind = nil
			end
			-- nút tốc độ dạng "1x" / "x2": bấm cho tới khi đạt tốc độ tối đa đã chọn
			if cfg.fullAuto then
				local raw = o.Text:lower():gsub("%s", "")
				local speed = tonumber(raw:match("^x(%d)$") or raw:match("^(%d)x$") or raw:match("^speed:?x?(%d)x?$"))
				if speed and speed < cfg.maxSpeed and onScreen(o) then targets[clickable(o)] = "speed" end
			end
		end
	end
	for _, kind in pairs(targets) do
		if kind == "nextStage" then
			for b, other in pairs(targets) do
				if other == "retry" then targets[b] = nil end
			end
			break
		end
	end
	for b in pairs(presses) do
		if not targets[b] then presses[b] = nil end
	end
	for b, kind in pairs(targets) do
		local blocked = false
		if kind == "revive" and cfg.tokenReserve > 0 then
			local tokens = readLabel("tokens")
			blocked = not tokens or tokens <= cfg.tokenReserve
		end
		local state = presses[b] or { n = 0, at = 0 }
		presses[b] = state
		-- bấm lại mỗi 1.5s, đổi cách bấm, tối đa 9 lần
		-- nút "Auto" không ghi On/Off chỉ bấm 1 lần để khỏi tự tắt
		local limit = kind == "ultimate" and math.huge or 9
		if kind == "autoBattle" then
			local caption = isText(b) and b.Text or ""
			for _, d in ipairs(b:GetDescendants()) do
				if isText(d) then caption ..= " " .. d.Text end
			end
			if not clean(caption):find("off", 1, true) then limit = 1 end
		end
		if not blocked and state.n < limit and os.clock() - state.at >= (kind == "ultimate" and 2 or 1.5) then
			press(b, kind == "ultimate" and 0 or state.n)
			state.n += 1
			state.at = os.clock()
		end
	end
end

-- Ghi mọi chữ và nút đang hiện ra file, dùng khi có nút không tự bấm được
local function scanButtons()
	local lines = {}
	for _, o in ipairs(playerGui:GetDescendants()) do
		if (isText(o) or o:IsA("ImageButton")) and onScreen(o) then
			local names, current = {}, o
			while current and current ~= playerGui do
				table.insert(names, 1, current.Name)
				current = current.Parent
			end
			table.insert(lines, o.ClassName .. " | " .. (isText(o) and o.Text or "") .. " | " .. table.concat(names, "."))
		end
	end
	local report = table.concat(lines, "\n")
	local ok = pcall(function() writefile("qqapl_scan.txt", report) end)
	pcall(function() setclipboard(report) end)
	return ok, #lines
end

task.spawn(function()
	while running do
		task.wait(0.3)
		if not paused and not recording then
			pcall(watchWords)
			local modeDone = false
			for _, id in ipairs(sortedIds()) do
				local t = TASKS[id]
				local steps = cfg.steps[id]
				if cfg.enabled[id] and steps and #steps > 0 then
					local due = os.clock() - (lastRun[id] or 0) >= (cfg.every[id] or t.every)
					if t.kind == "appear" then
						local b = follow(steps[1].path)
						local visible = b ~= nil and onScreen(b)
						if visible and not wasVisible[id] then pcall(execute, id) end
						wasVisible[id] = visible
					elseif due and (t.kind ~= "mode" or not modeDone) then
						local b = follow(steps[1].path)
						if b and onScreen(b) then
							pcall(execute, id)
							if t.kind == "mode" then modeDone = true end
						end
					end
				end
			end
		end
	end
end)

-- ===================== GHI THAO TÁC =====================
local recGui = Instance.new("ScreenGui")
recGui.Name = "QQAPLRec"
recGui.ResetOnSpawn = false
recGui.DisplayOrder = 1000000
if not pcall(function() recGui.Parent = gethui and gethui() or game:GetService("CoreGui") end) then
	recGui.Parent = playerGui
end
local stopButton = Instance.new("TextButton")
stopButton.Size = UDim2.fromOffset(220, 44)
stopButton.Position = UDim2.new(0.5, -110, 0, 6)
stopButton.BackgroundColor3 = Color3.fromRGB(200, 40, 80)
stopButton.TextColor3 = Color3.new(1, 1, 1)
stopButton.Font = Enum.Font.GothamBold
stopButton.TextSize = 16
stopButton.Visible = false
stopButton.Parent = recGui
Instance.new("UICorner").Parent = stopButton

local function setMenu(visible)
	pcall(function() Rayfield:SetVisibility(visible) end)
end
local function startRecording(mode, key)
	recording = { mode = mode, key = key, steps = {}, last = os.clock(), ready = os.clock() + 0.5 }
	stopButton.Text = mode == "label" and L("Tap the number (tap here to cancel)", "Chạm vào con số (chạm đây để hủy)") or L("STOP RECORDING (0)", "DỪNG GHI (0)")
	stopButton.TextScaled = mode == "label"
	stopButton.Visible = true
	setMenu(false)
end
local function finishRecording()
	local r = recording
	if not r then return end
	recording = nil
	stopButton.Visible = false
	setMenu(true)
	if r.mode == "task" then
		if #r.steps > 0 then
			cfg.steps[r.key] = r.steps
			save()
			notify(nameOf(TASKS[r.key]) .. ": " .. #r.steps .. L(" steps saved", " bước đã lưu"))
		else
			notify(L("Nothing recorded", "Chưa ghi được thao tác nào"))
		end
	end
end
stopButton.Activated:Connect(finishRecording)

UIS.InputBegan:Connect(function(input)
	local r = recording
	if not r or os.clock() < r.ready then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
	local x, y = input.Position.X, input.Position.Y
	local p, s = stopButton.AbsolutePosition, stopButton.AbsoluteSize
	if x >= p.X and x <= p.X + s.X and y >= p.Y and y <= p.Y + s.Y then return end
	for _, o in ipairs(playerGui:GetGuiObjectsAtPosition(x, y)) do
		if r.mode == "label" then
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and numberFrom(o.Text) then
				cfg.labels[r.key] = pathOf(o)
				save()
				notify(L("Selected: ", "Đã chọn: ") .. o.Text)
				finishRecording()
				return
			end
		else
			local b = o:IsA("TextBox") and o or (o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton"))
			if b then
				local now = os.clock()
				if #r.steps > 0 then r.steps[#r.steps].wait = now - r.last end
				r.last = now
				table.insert(r.steps, { path = pathOf(b), wait = 0.8, box = b:IsA("TextBox") or nil })
				stopButton.Text = L("STOP RECORDING (", "DỪNG GHI (") .. #r.steps .. ")"
				return
			end
		end
	end
end)

-- ===================== ANTI AFK / RECONNECT / SERVER HOP =====================
player.Idled:Connect(function()
	if not running or not cfg.antiAfk then return end
	local vu = game:GetService("VirtualUser")
	vu:CaptureController()
	vu:ClickButton2(Vector2.new())
end)

local queueTp = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
local queued = false
player.OnTeleport:Connect(function(state)
	if state == Enum.TeleportState.Failed then queued = false return end
	if queued or not running or not cfg.autoRun or not queueTp then return end
	queued = true
	queueTp('loadstring(game:HttpGet("' .. SELF_URL .. '"))()')
end)

local reconnecting = false
GuiService.ErrorMessageChanged:Connect(function(message)
	if message == "" or reconnecting or not running or not cfg.reconnect then return end
	reconnecting = true
	for _ = 1, 5 do
		task.wait(10)
		if not cfg.reconnect or not running then break end
		pcall(function() TeleportService:Teleport(game.PlaceId, player) end)
	end
	reconnecting = false
end)

local function serverHop()
	local ok, data = pcall(function()
		return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?limit=100"))
	end)
	if ok and data and data.data then
		for _, server in ipairs(data.data) do
			if server.id ~= game.JobId and server.playing < server.maxPlayers then
				TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, player)
				return
			end
		end
	end
	notify(L("No server found", "Không tìm được server"))
end

-- ===================== THÔNG BÁO MYTHIC / SECRET =====================
local function checkRare(o)
	if not running or os.clock() - lastSpendRun > 12 or not o:IsA("TextLabel") then return end
	task.delay(0.3, function()
		if not o.Parent or not onScreen(o) then return end
		local value = o.Text:lower()
		local rarity = value:find("secret") and "SECRET" or value:find("mythic") and "MYTHIC"
		if rarity then notify(o.Text, "⭐ " .. rarity .. " ⭐") end
	end)
end
playerGui.DescendantAdded:Connect(checkRare)

-- ===================== GIAO DIỆN =====================
local Window = Rayfield:CreateWindow({
	Name = "QQ Hub | Anime Pixel Legends " .. VERSION,
	LoadingTitle = "QQ Hub",
	LoadingSubtitle = "Anime Pixel Legends",
	ConfigurationSaving = { Enabled = false },
	KeySystem = false,
})

local tabs = {
	farm = Window:CreateTab(L("Farm", "Cày")),
	raids = Window:CreateTab(L("Raids", "Raid")),
	summon = Window:CreateTab(L("Summon", "Triệu hồi")),
	gear = Window:CreateTab(L("Gear & Pets", "Gear & Pet")),
	utility = Window:CreateTab(L("Utility", "Tiện ích")),
	queue = Window:CreateTab(L("Queue", "Hàng đợi")),
	stats = Window:CreateTab(L("Stats", "Thống kê")),
	settings = Window:CreateTab(L("Settings", "Cài đặt")),
}

hubVisible = function()
	local ok, visible = pcall(function() return Rayfield:IsVisible() end)
	return ok and visible
end

local toggles = {}
local function toggle(tab, name, value, callback)
	return tab:CreateToggle({ Name = name, CurrentValue = value, Callback = callback })
end
local function option(tab, key, en, vi)
	toggles[key] = toggle(tab, L(en, vi), cfg[key], function(v)
		cfg[key] = v
		save()
	end)
end
local function numberInput(tab, key, en, vi)
	tab:CreateInput({
		Name = L(en, vi),
		PlaceholderText = tostring(cfg[key]),
		RemoveTextAfterFocusLost = false,
		Callback = function(value)
			cfg[key] = numberFrom(value) or 0
			save()
		end,
	})
end
local function pickLabel(tab, key, en, vi)
	tab:CreateButton({ Name = L(en, vi), Callback = function() startRecording("label", key) end })
end

toggles.fullAuto = toggle(tabs.farm, L("FULL AUTO PLAY (no recording)", "TỰ CHƠI HOÀN TOÀN (không cần ghi)"), cfg.fullAuto, function(v)
	cfg.fullAuto = v
	save()
	if v then task.delay(2, function() setMenu(false) end) end
end)
tabs.farm:CreateSlider({ Name = L("Max battle speed", "Tốc độ tối đa"), Range = { 1, 3 }, Increment = 1, CurrentValue = cfg.maxSpeed, Callback = function(v)
	cfg.maxSpeed = v
	save()
end })
tabs.farm:CreateParagraph({ Title = L("How to use", "Cách dùng"), Content = L("Press Record, tap the in-game buttons once in order, then STOP. Turn the toggle on.", "Bấm Record, chạm các nút trong game theo thứ tự một lần, bấm DỪNG. Sau đó bật công tắc.") })

for _, id in ipairs(ORDER) do
	local t = TASKS[id]
	local tab = tabs[t.tab]
	tab:CreateSection(nameOf(t))
	toggles[id] = toggle(tab, nameOf(t), cfg.enabled[id] == true, function(v)
		cfg.enabled[id] = v or nil
		save()
		if v and not cfg.steps[id] then notify(L("Record the steps first", "Hãy ghi thao tác trước")) end
	end)
	tab:CreateButton({ Name = "⏺ Record: " .. nameOf(t), Callback = function() startRecording("task", id) end })
end

option(tabs.farm, "retry", "Auto Retry on defeat", "Tự đánh lại khi thua")
option(tabs.farm, "revive", "Auto Revive", "Tự hồi sinh")
option(tabs.farm, "nextStage", "Auto Next stage", "Tự qua màn")
option(tabs.farm, "voteSkip", "Auto Vote Skip", "Tự vote skip")
option(tabs.farm, "hideRewards", "Hide end reward popup", "Ẩn bảng quà cuối trận")
numberInput(tabs.farm, "tokenReserve", "Revive token reserve", "Số token hồi sinh giữ lại")
pickLabel(tabs.farm, "tokens", "Select revive token counter", "Chọn ô số token hồi sinh")
numberInput(tabs.farm, "resetWave", "Reset at wave (0 = off)", "Reset ở wave (0 = tắt)")
pickLabel(tabs.farm, "wave", "Select wave counter", "Chọn ô số wave")

numberInput(tabs.summon, "gemReserve", "Gem reserve (0 = off)", "Gem giữ lại (0 = tắt)")
pickLabel(tabs.summon, "gems", "Select gem counter", "Chọn ô số Gem")

option(tabs.utility, "claimPopup", "Auto press Claim popups", "Tự bấm nút Claim hiện lên")
tabs.utility:CreateInput({
	Name = L("Codes (comma separated)", "Code (cách nhau bằng dấu phẩy)"),
	PlaceholderText = table.concat(cfg.codes, ","),
	RemoveTextAfterFocusLost = false,
	Callback = function(value)
		cfg.codes = {}
		for code in value:gmatch("[^,%s]+") do table.insert(cfg.codes, code) end
		save()
	end,
})
option(tabs.utility, "antiAfk", "Anti AFK", "Chống AFK")
option(tabs.utility, "reconnect", "Auto Reconnect", "Tự kết nối lại")
option(tabs.utility, "autoRun", "Run again after teleport", "Tự chạy lại sau khi chuyển server")
tabs.utility:CreateButton({ Name = L("Server Hop", "Đổi server"), Callback = serverHop })

-- Hàng đợi ưu tiên
local modeNames, modeIds = {}, {}
for _, id in ipairs(ORDER) do
	if TASKS[id].kind == "mode" then
		table.insert(modeNames, nameOf(TASKS[id]))
		modeIds[nameOf(TASKS[id])] = id
	end
end
local queueText = tabs.queue:CreateParagraph({ Title = L("Priority order", "Thứ tự ưu tiên"), Content = "..." })
local function paintQueue()
	local lines = {}
	for _, id in ipairs(sortedIds()) do
		if TASKS[id].kind == "mode" then
			table.insert(lines, #lines + 1 .. ". " .. nameOf(TASKS[id]) .. (cfg.enabled[id] and "  ✔" or ""))
		end
	end
	queueText:Set({ Title = L("Priority order", "Thứ tự ưu tiên"), Content = table.concat(lines, "\n") })
end
local chosen = modeIds[modeNames[1]]
tabs.queue:CreateDropdown({
	Name = L("Mode", "Chế độ"),
	Options = modeNames,
	CurrentOption = { modeNames[1] },
	Callback = function(value)
		chosen = modeIds[type(value) == "table" and value[1] or value]
	end,
})
tabs.queue:CreateButton({ Name = L("Move to top", "Đưa lên đầu"), Callback = function()
	local best = 0
	for _, id in ipairs(ORDER) do best = math.min(best, priorityOf(id)) end
	cfg.priority[chosen] = best - 1
	save()
	paintQueue()
end })

-- Thống kê
local statText = tabs.stats:CreateParagraph({ Title = "Live Stats", Content = "..." })
pickLabel(tabs.stats, "gems", "Select gem counter", "Chọn ô số Gem")
pickLabel(tabs.stats, "wave", "Select wave counter", "Chọn ô số wave")
pickLabel(tabs.stats, "power", "Select team power", "Chọn ô Team Power")

-- Cài đặt
local function setTask(id, value)
	cfg.enabled[id] = value or nil
	pcall(function() toggles[id]:Set(value) end)
end
tabs.settings:CreateButton({ Name = L("⚡ 1-Click AFK Mode", "⚡ Treo máy 1 chạm"), Callback = function()
	local count = 0
	for _, id in ipairs(ORDER) do
		if cfg.steps[id] and not TASKS[id].spend and id ~= "secretskip" then
			setTask(id, true)
			count += 1
		end
	end
	for _, key in ipairs({ "retry", "nextStage", "claimPopup", "voteSkip", "antiAfk", "reconnect" }) do
		cfg[key] = true
		pcall(function() toggles[key]:Set(true) end)
	end
	paused = false
	save()
	notify(L("AFK on. Recorded tasks enabled: ", "Đã bật treo. Số tác vụ đã ghi: ") .. count)
	task.delay(2, function() setMenu(false) end)
end })
toggle(tabs.settings, L("Pause All", "Tạm dừng tất cả"), false, function(v) paused = v end)
tabs.settings:CreateButton({ Name = L("Stop All", "Tắt tất cả"), Callback = function()
	for _, id in ipairs(ORDER) do setTask(id, false) end
	for _, key in ipairs({ "retry", "revive", "nextStage", "claimPopup", "voteSkip", "hideRewards", "fullAuto" }) do
		cfg[key] = false
		pcall(function() toggles[key]:Set(false) end)
	end
	save()
end })
tabs.settings:CreateDropdown({
	Name = "Language / Ngôn ngữ",
	Options = { "English", "Tiếng Việt" },
	CurrentOption = { cfg.lang == "vi" and "Tiếng Việt" or "English" },
	Callback = function(value)
		local picked = type(value) == "table" and value[1] or value
		local lang = picked == "Tiếng Việt" and "vi" or "en"
		if lang == cfg.lang then return end
		cfg.lang = lang
		save()
		notify(L("Rejoin and run again to apply", "Vào lại game và chạy lại để áp dụng"))
	end,
})
tabs.utility:CreateButton({ Name = L("Scan on-screen buttons", "Quét nút trên màn hình"), Callback = function()
	setMenu(false)
	task.delay(1, function()
		local ok, count = scanButtons()
		setMenu(true)
		notify(ok and (L("Saved qqapl_scan.txt: ", "Đã lưu qqapl_scan.txt: ") .. count) or L("Cannot write file", "Không ghi được file"))
	end)
end })
tabs.settings:CreateButton({ Name = L("Save settings", "Lưu cài đặt"), Callback = function()
	notify(save() and L("Saved", "Đã lưu") or L("Cannot write file", "Không ghi được file"))
end })
tabs.settings:CreateButton({ Name = L("Reload settings", "Tải lại cài đặt"), Callback = function()
	loadConfig()
	for id in pairs(TASKS) do pcall(function() toggles[id]:Set(cfg.enabled[id] == true) end) end
	paintQueue()
end })
tabs.settings:CreateButton({ Name = L("Close hub", "Đóng hub"), Callback = function()
	running = false
	shared.QQAPL = nil
	recGui:Destroy()
	Rayfield:Destroy()
end })

-- ===================== CẬP NHẬT THỐNG KÊ =====================
local began, startGems = os.time(), nil
task.spawn(function()
	while running do
		local gems = readLabel("gems")
		local _, waveText = readLabel("wave")
		local _, powerText = readLabel("power")
		if gems and not startGems then startGems = { value = gems, at = os.time() } end
		local rate = "?"
		if gems and startGems and os.time() > startGems.at then
			rate = tostring(math.floor((gems - startGems.value) * 3600 / (os.time() - startGems.at)))
		end
		local s = os.time() - began
		pcall(function()
			statText:Set({ Title = "Live Stats", Content = string.format("Uptime: %02d:%02d:%02d\nGems: %s\nGems/hour (net): %s\nWave: %s\nTeam Power: %s",
				s // 3600, s % 3600 // 60, s % 60, tostring(gems or "?"), rate, waveText or "?", powerText or "?") })
			paintQueue()
		end)
		task.wait(3)
	end
end)

notify(L("Loaded. Record each task once.", "Đã tải. Ghi mỗi tác vụ một lần."))
