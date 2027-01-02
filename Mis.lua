local TASKS = "qqhub_tasks.json"
local PROFILE = "qqhub_config_profile.json"
local tasks = app.load(TASKS) or {}
local QUEST = "qqhub_quest_" .. game.GameId .. ".json"
local quest = app.load(QUEST) or { steps = {} }
local questAt = 0
task.spawn(function()
	while task.wait(5) do
		local cfg = app.cfg
		if cfg.autoQuest and #quest.steps > 0 and not app.state.playing and not app.state.recording and not app.wave() and os.clock() - questAt >= cfg.questEvery * 60 then
			questAt = os.clock()
			app.playSteps(quest.steps, { speed = 1, owner = "quest" })
		end
	end
end)
function app.runQuest()
	return app.playSteps(quest.steps, { speed = 1, owner = "quest" })
end
function app.questProgress()
	local texts = quest.path and app.readWindow(quest.path)
	if texts then
		local rows = {}
		for i, value in ipairs(texts) do
			local have, need = value:match("(%d+)%s*/%s*(%d+)")
			if need then
				local label = value:match("%a%a%a") and value or (texts[i - 1] or "Quest") .. "  " .. value
				table.insert(rows, (tonumber(have) >= tonumber(need) and "✅ " or "⏳ ") .. label)
			end
		end
		if #rows > 0 then quest.rows = rows end
	end
	return quest.rows or {}
end
local began = os.clock()
local espFolder
local frames, lastAt, fps = 0, os.clock(), 0

local function applyProfile(data)
	if type(data) ~= "table" then return false end
	for key, value in pairs(data) do
		if app.defaults[key] ~= nil and type(value) == type(app.defaults[key]) then app.cfg[key] = value end
	end
	app.save()
	app.buildUI("mis")
	return true
end

function app.updateEsp()
	if espFolder then espFolder:ClearAllChildren() end
	if not app.cfg.esp or not app.gui then return end
	if not espFolder or espFolder.Parent ~= app.gui then espFolder = app.ui.make("Folder", {}, app.gui) end
	for _, p in ipairs(app.Players:GetPlayers()) do
		local root = p ~= app.player and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local tag = app.ui.make("BillboardGui", { Adornee = root, Size = UDim2.fromOffset(160, 20), StudsOffset = Vector3.new(0, 4, 0), AlwaysOnTop = true }, espFolder)
			app.ui.make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = p.Team and p.TeamColor.Color or Color3.fromRGB(255, 90, 90), TextStrokeTransparency = 0.3, Text = p.DisplayName }, tag)
		end
	end
end

app.builders.Mis = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local p = ui.page("mis", "⚙️ Mis", L("Config, nhiệm vụ và tiện ích", "Config, tasks and utilities"))

	local c = ui.card(p, 266, 90, 456, 794, "CONFIG")
	ui.action(c, L("💾 Lưu cấu hình", "💾 Save config"), 16, 62, 424, 52, function()
		app.notify(app.store(PROFILE, cfg) and L("Đã lưu", "Saved") or L("Không ghi được file", "Cannot write"))
	end)
	ui.action(c, "📂 Load Config", 16, 124, 424, 52, function()
		if not applyProfile(app.load(PROFILE)) then app.notify(L("Chưa có config", "No saved config")) end
	end, C.row)
	ui.action(c, "🗑 Delete Config", 16, 186, 424, 52, function()
		app.notify(pcall(delfile, PROFILE) and L("Đã xóa", "Deleted") or L("Không xóa được", "Cannot delete"))
	end, C.row)
	local box = ui.input(c, L("Dán config vào đây để Import", "Paste config here"), 16, 260, 424, 180)
	box.TextSize = 13
	box.TextWrapped = true
	box.MultiLine = true
	ui.action(c, "📥 Import", 16, 452, 206, 52, function()
		local ok, data = pcall(app.Http.JSONDecode, app.Http, box.Text)
		if not (ok and applyProfile(data)) then app.notify(L("Config không hợp lệ", "Invalid config")) end
	end, C.row)
	ui.action(c, "📤 Export", 234, 452, 206, 52, function()
		box.Text = app.Http:JSONEncode(cfg)
		pcall(setclipboard, box.Text)
		app.notify(L("Đã xuất config", "Exported"))
	end, C.row)

	local t = ui.card(p, 736, 90, 456, 794, "TASK")
	local input = ui.input(t, L("Nhiệm vụ mới", "New task"), 16, 62, 320, 48)
	local stats = text(t, "", 16, 744, 424, 30, 18, C.accent, ui.CENTER)
	local list = ui.list(t, 16, 122, 424, 250)
	local function render()
		ui.clear(list)
		local done = 0
		for _, item in ipairs(tasks) do
			if item.done then done += 1 end
			ui.button(list, (item.done and "✅ " or "⬜ ") .. item.name, 0, 0, 412, 50, C.row).Activated:Connect(function()
				item.done = not item.done
				app.store(TASKS, tasks)
				render()
			end)
		end
		stats.Text = L("Hoàn thành ", "Done ") .. done .. " / " .. #tasks
	end
	ui.action(t, "➕", 346, 62, 94, 48, function()
		if input.Text == "" then return end
		table.insert(tasks, { name = input.Text, done = false })
		input.Text = ""
		app.store(TASKS, tasks)
		render()
	end)
	ui.action(t, L("Xóa mục đã xong", "Clear finished"), 16, 690, 424, 46, function()
		for i = #tasks, 1, -1 do
			if tasks[i].done then table.remove(tasks, i) end
		end
		app.store(TASKS, tasks)
		render()
	end, C.row)
	render()

	ui.action(t, L("📸 Đọc nhiệm vụ game", "📸 Read game quests"), 16, 384, 206, 50, function()
		app.pickWindow(function(_, _, path)
			quest.path, quest.rows = path, nil
			app.store(QUEST, quest)
		end)
	end, C.row)
	ui.action(t, L("⏺ Dạy nhận quest", "⏺ Teach claim"), 234, 384, 206, 50, function()
		if app.state.recording then
			quest.steps = app.stopRecording()
			app.store(QUEST, quest)
			app.notify(L("Đã lưu thao tác quest: ", "Quest actions saved: ") .. #quest.steps)
		elseif app.startRecording() then
			app.setShown(false)
			app.notify(L("Nhận quest xong, mở hub bấm lại nút này", "Claim, then press this button again"))
		end
	end, C.row)
	ui.toggle(t, 16, 442, 206, "Auto Quest", "autoQuest")
	ui.cycle(t, 234, 442, 206, L("Phút", "Min"), "questEvery", { 2, 5, 10, 30 })
	local progress = text(t, "", 20, 504, 420, 176, 16, C.white)
	progress.TextYAlignment = Enum.TextYAlignment.Top
	ui.live("mis", function()
		local rows = app.questProgress()
		progress.Text = #rows > 0 and table.concat(rows, "\n", 1, math.min(#rows, 8)) or L("Chưa đọc được tiến trình quest.", "No quest progress read yet.")
	end)

	local u = ui.card(p, 1206, 90, 456, 794, "UTILITY")
	local info = text(u, "", 20, 62, 420, 330, 18)
	info.TextYAlignment = Enum.TextYAlignment.Top
	ui.live("mis", function()
		local s = math.floor(os.clock() - began)
		info.Text = table.concat({
			"FPS Monitor: " .. fps,
			"Ping: " .. math.floor(app.player:GetNetworkPing() * 1000) .. " ms",
			"Session: " .. ("%02d:%02d:%02d"):format(s // 3600, s % 3600 // 60, s % 60),
			L("Người chơi: ", "Players: ") .. #app.Players:GetPlayers(),
			"PlaceId: " .. game.PlaceId,
			"GameId: " .. game.GameId,
			"QQ Hub " .. app.VERSION,
			L("Ảnh: ", "Images: ") .. (app.imageError and (L("lỗi ", "error ") .. app.imageError) or "OK"),
		}, "\n\n")
	end)
	ui.toggle(u, 16, 412, 424, L("ESP tên người chơi", "Player name ESP"), "esp")
	ui.toggle(u, 16, 474, 424, "Anti AFK", "afk")
	ui.toggle(u, 16, 536, 424, L("Tự vào lại khi bị kick", "Rejoin when kicked"), "rejoin")
	ui.toggle(u, 16, 598, 424, L("Tự chạy khi đổi server", "Run after teleport"), "auto")
	ui.action(u, L("🔍 Quét nút trên màn hình", "🔍 Scan buttons"), 16, 660, 424, 52, function()
		app.setShown(false)
		task.delay(1, function()
			app.scanButtons()
			app.setShown(true)
		end)
	end, C.row)
end

app.RunService.Heartbeat:Connect(function()
	frames += 1
	local now = os.clock()
	if now - lastAt >= 1 then
		fps, frames, lastAt = math.floor(frames / (now - lastAt) + 0.5), 0, now
		app.fps = fps
	end
end)
