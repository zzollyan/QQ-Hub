local cfg = app.cfg
local FILE = "qqhub_kaitun_" .. game.GameId .. ".json"
local data = app.load(FILE) or {}
data.tasks = data.tasks or {}
data.history = data.history or {}
data.sessions = data.sessions or {}
data.session = data.session or { active = false, runtime = 0, stages = 0 }
local joinedAt, fighting, began, saved = 0, false, os.clock(), 0
local TYPES = { farm = "Farm", quest = "Quest", summon = "Summon", manual = "Manual" }
local PRIORITY = { app.L("Cao", "High"), app.L("Vừa", "Medium"), app.L("Thấp", "Low") }

local vip = { mode = "checking" }
task.spawn(function()
	local ok, list = pcall(function()
		return app.Http:JSONDecode(game:HttpGet(app.BASE_URL .. "vip.json"))
	end)
	if not ok or type(list) ~= "table" or not (list.users or list.gamepass) then
		vip.mode = "open"
		return
	end
	local allowed = table.find(list.users or {}, app.player.UserId) ~= nil
	if not allowed and list.gamepass then
		local checked, owns = pcall(function()
			return game:GetService("MarketplaceService"):UserOwnsGamePassAsync(app.player.UserId, list.gamepass)
		end)
		allowed = checked and owns
	end
	vip.mode = allowed and "vip" or "locked"
end)
local function vipText()
	local L = app.L
	if vip.mode == "vip" then return L("Trạng thái VIP: ✅ đã kích hoạt", "VIP: ✅ active") end
	if vip.mode == "locked" then return L("Trạng thái VIP: 🔒 chưa có VIP. UserId: ", "VIP: 🔒 locked. UserId: ") .. app.player.UserId end
	if vip.mode == "checking" then return L("Trạng thái VIP: đang kiểm tra...", "VIP: checking...") end
	return L("Trạng thái VIP: chưa có vip.json, mở cho tất cả", "VIP: no vip.json, open to all")
end

local function keep() return app.store(FILE, data) end
function app.kaitunCurrent()
	local best
	for _, item in ipairs(data.tasks) do
		if item.status ~= "done" and (not best or item.priority < best.priority) then best = item end
	end
	return best
end
local function finish(item)
	item.status = "done"
	table.insert(data.history, 1, os.date("%d/%m %H:%M") .. "  ✅ " .. item.name)
	data.history[51] = nil
	app.log("INFO", "task done: " .. item.name)
	app.notify(app.L("Hoàn thành: ", "Completed: ") .. item.name, "success")
	keep()
end
function app.addKaitunTask(kind, name, target, priority, map)
	if not TYPES[kind] or name == "" then return false end
	table.insert(data.tasks, { kind = kind, name = name, target = math.max(1, target), done = 0, priority = priority, map = map, status = "pending" })
	return keep()
end
function app.onMatch(result)
	if not data.session.active then return end
	if result == "win" then
		data.session.stages += 1
		local item = app.kaitunCurrent()
		if item and item.kind == "farm" then
			item.done += 1
			if item.done >= item.target then finish(item) end
		end
	end
	keep()
end

function app.kaitunStart()
	if vip.mode == "locked" or vip.mode == "checking" then
		app.notify(vipText(), "warn")
		return false
	end
	if not app.kaitunCurrent() then
		app.notify(app.L("Hãy thêm nhiệm vụ trước", "Add a task first"), "warn")
		return false
	end
	data.session = { active = true, paused = false, runtime = 0, stages = 0, began = os.date("%d/%m %H:%M") }
	for _, key in ipairs({ "start", "auto", "kaitun" }) do app.set(key, true) end
	if not cfg.nextStage and not cfg.lobby then app.set("replay", true) end
	fighting = false
	return keep()
end
function app.kaitunPause()
	if not data.session.active then return false end
	data.session.paused = not data.session.paused
	if data.session.paused then app.auto.pause() else app.auto.resume() end
	return keep()
end
function app.kaitunStop(reason)
	if data.session.active then
		table.insert(data.sessions, 1, ("%s · %d min · %d %s · %s"):format(data.session.began or "?", data.session.runtime // 60, data.session.stages, "win", reason or "stop"))
		data.sessions[31] = nil
	end
	data.session.active, data.session.paused = false, false
	app.set("kaitun", false)
	app.auto.stop()
	return keep()
end

local function step()
	local session = data.session
	if not session.active or session.paused or not cfg.kaitun or vip.mode == "locked" or vip.mode == "checking" then return end
	session.runtime += 3
	if os.clock() - saved > 10 then
		saved = os.clock()
		keep()
	end
	local item = app.kaitunCurrent()
	if not item then
		app.kaitunStop(app.L("xong hết nhiệm vụ", "all tasks done"))
		return
	end
	item.status = "active"
	local wave = app.wave()
	if item.kind == "farm" then
		if wave then
			if not fighting then
				fighting = app.auto.start(cfg.kaitunMode == 1 and "macro" or "smart")
				if not fighting then app.kaitunStop(app.L("chưa có macro / chưa dạy unit", "nothing to fight with")) end
			end
		else
			fighting = false
			local entry
			for _, map in ipairs(app.joins) do
				if map.name == item.map then entry = map end
			end
			if entry and entry.place == game.PlaceId and os.clock() - joinedAt > 45 and os.clock() - began > 10 and not app.state.playing then
				joinedAt = os.clock()
				app.join(entry)
			end
		end
	elseif not wave and item.kind == "quest" then
		if app.runQuest() then finish(item) end
	elseif not wave and item.kind == "summon" then
		if app.runSummon and not app.state.playing then
			if app.runSummon(item.target - item.done, function() item.done += 1 if item.done >= item.target then finish(item) end end) == false then
				app.kaitunStop(app.L("chưa dạy banner", "no banner taught"))
			end
		end
	end
end
task.spawn(function()
	while task.wait(3) do
		app.safe("kaitun", step)
	end
end)

app.builders.Kaitun = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("kaitun", "👑 Kaitun TD VIP", L("Quản lý tiến trình dài hạn: nhiệm vụ, phiên, phục hồi.", "Long-term progress: tasks, sessions, recovery."))
	local badge = ui.card(p, 266, 90, 1396, 82, nil, C.gold)
	local status = text(badge, "", 24, 0, 1350, 82, 24, C.gold)

	local tasks = ui.card(p, 266, 184, 520, 700, "TASK MANAGER", C.gold)
	local kinds, kind, priority, target, map = { "farm", "quest", "summon", "manual" }, 1, 2, 5, 1
	local name = ui.input(tasks, L("Tên nhiệm vụ", "Task name"), 16, 62, 488, 46)
	local list = ui.list(tasks, 16, 300, 488, 320)
	local selected
	local function render()
		ui.clear(list)
		for i, item in ipairs(data.tasks) do
			local b = ui.button(list, ("  %s %s\n  %s · %d/%d · %s%s"):format(item.status == "done" and "✅" or item.status == "active" and "▶" or "⬜", item.name, TYPES[item.kind] or "?", item.done, item.target, PRIORITY[item.priority], item.map and (" · " .. item.map) or ""), 0, 0, 476, 60, selected == i and C.primary or C.row)
			b.TextXAlignment, b.TextSize = Enum.TextXAlignment.Left, 16
			ui.on(b, function()
				selected = i
				render()
			end)
		end
	end
	local function cycler(x, y, w, get, advance)
		local b
		b = ui.action(tasks, get(), x, y, w, 46, function()
			advance()
			b.Text = get()
		end, C.row)
		return b
	end
	cycler(16, 118, 240, function() return L("Loại: ", "Type: ") .. TYPES[kinds[kind]] end, function() kind = kind % #kinds + 1 end)
	cycler(264, 118, 240, function() return L("Ưu tiên: ", "Priority: ") .. PRIORITY[priority] end, function() priority = priority % 3 + 1 end)
	cycler(16, 174, 240, function() return L("Mục tiêu: ", "Target: ") .. target end, function()
		local steps = { 1, 5, 10, 25, 50, 100 }
		target = steps[(table.find(steps, target) or 0) % #steps + 1]
	end)
	cycler(264, 174, 240, function() return "Map: " .. (app.joins[map] and app.joins[map].name or "—") end, function() map = map % math.max(1, #app.joins) + 1 end)
	ui.action(tasks, L("➕ Thêm nhiệm vụ", "➕ Add task"), 16, 232, 488, 54, function()
		local pick = app.joins[map]
		if kinds[kind] == "farm" and not pick then
			app.notify(L("Tạo map ở Join Map trước", "Create a map in Join Map first"), "warn")
			return
		end
		local title = name.Text ~= "" and name.Text or TYPES[kinds[kind]]
		app.addKaitunTask(kinds[kind], title, target, priority, kinds[kind] == "farm" and pick.name or nil)
		name.Text = ""
		render()
	end)
	ui.action(tasks, L("✔ Đánh dấu xong", "✔ Mark done"), 16, 632, 240, 52, function()
		if data.tasks[selected] then finish(data.tasks[selected]) render() end
	end, C.row)
	ui.action(tasks, L("🗑 Xóa", "🗑 Delete"), 264, 632, 240, 52, function()
		if data.tasks[selected] then
			table.remove(data.tasks, selected)
			selected = nil
			keep()
			render()
		end
	end, C.row)

	local control = ui.card(p, 800, 184, 420, 700, "LONG SESSION", C.gold)
	ui.action(control, "▶ Start", 16, 62, 190, 60, function()
		if app.kaitunStart() then app.setShown(false) end
	end, Color3.fromHex("B07A12"))
	ui.action(control, "⏸ Pause / Resume", 214, 62, 190, 60, app.kaitunPause, C.row)
	ui.action(control, "⏹ Stop", 16, 132, 388, 56, function() app.kaitunStop() end, C.row)
	ui.cycle(control, 16, 206, 388, L("Cách đánh", "Fight with"), "kaitunMode", { 1, 2 }, { "Macro", "Smart Auto Play" })
	ui.toggle(control, 16, 268, 388, "Auto Next (Auto Progress)", "nextStage")
	ui.toggle(control, 16, 330, 388, "Auto Retry (Farm)", "replay")
	ui.toggle(control, 16, 392, 388, L("Về sảnh sau trận", "Lobby after match"), "lobby")
	ui.toggle(control, 16, 454, 388, "Auto Upgrade", "upgrade")
	ui.action(control, L("💎 Chọn ô gem", "💎 Pick gems"), 16, 530, 190, 52, function() app.pickLabel("gems") end, C.row)
	ui.action(control, L("💵 Chọn ô tiền", "💵 Pick money"), 214, 530, 190, 52, function() app.pickLabel("money") end, C.row)
	ui.action(control, L("💾 Save Profile", "💾 Save Profile"), 16, 592, 190, 52, function()
		app.createProfile("Kaitun " .. os.date("%d/%m %H:%M"))
		app.notify(L("Đã lưu profile", "Profile saved"), "success")
	end, C.row)
	ui.action(control, "📂 Load Profile", 214, 592, 190, 52, function() app.show("sessions") end, C.row)

	local track = ui.card(p, 1234, 184, 428, 420, "PROGRESS TRACKER", C.gold)
	local info = text(track, "", 20, 62, 390, 344, 18)
	info.TextYAlignment = Enum.TextYAlignment.Top
	local recovery = ui.card(p, 1234, 616, 428, 268, "RECOVERY / HISTORY", C.gold)
	local log = text(recovery, "", 16, 60, 396, 196, 14)
	log.TextYAlignment = Enum.TextYAlignment.Top
	ui.live("kaitun", function()
		status.Text = "👑  " .. vipText()
		local s, item = data.session, app.kaitunCurrent()
		local complete = 0
		for _, t in ipairs(data.tasks) do
			if t.status == "done" then complete += 1 end
		end
		info.Text = table.concat({
			L("Phiên: ", "Session: ") .. (s.active and (s.paused and L("tạm dừng", "paused") or L("đang chạy", "running")) or L("tắt", "off")),
			L("Thời lượng: ", "Duration: ") .. ("%02d:%02d:%02d"):format(s.runtime // 3600, s.runtime % 3600 // 60, s.runtime % 60),
			L("Mục tiêu: ", "Objective: ") .. (item and (item.name .. " " .. item.done .. "/" .. item.target) or "—"),
			L("Stage đã thắng: ", "Stages won: ") .. s.stages,
			"Wave: " .. tostring(app.wave() or "?"),
			L("Tiền / Gem: ", "Money / Gems: ") .. tostring(app.read("money") or "?") .. " / " .. tostring(app.read("gems") or "?"),
			L("Hoàn thành: ", "Completion: ") .. complete .. "/" .. #data.tasks,
		}, "\n\n")
		local rows = {}
		if app.lastError then table.insert(rows, "⚠ " .. app.lastError:sub(1, 80)) end
		for i = 1, math.min(3, #data.sessions) do table.insert(rows, data.sessions[i]) end
		for i = 1, math.min(3, #data.history) do table.insert(rows, data.history[i]) end
		log.Text = table.concat(rows, "\n")
	end)
	ui.live("kaitun", (function()
		local seen
		return function()
			local key = ""
			for _, t in ipairs(data.tasks) do key ..= t.status .. t.done end
			if key ~= seen then
				seen = key
				render()
			end
		end
	end)())
	render()
end
