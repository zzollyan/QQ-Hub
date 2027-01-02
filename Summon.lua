local FILE = "qqhub_summon_" .. game.GameId .. ".json"
local data = app.load(FILE) or { list = {}, history = {} }
local run = 0
data.tally = data.tally or {}
app.onReward = function(texts)
	for _, value in ipairs(texts) do
		local name = value:match("^%s*(.-)%s*$")
		if #name >= 3 and #name <= 32 and not name:match("^[%d%p%s]+$") then
			data.tally[name] = (data.tally[name] or 0) + 1
		end
	end
end

local running = false
function app.runSummon(total, step, index, progress)
	local banner = data.list[index or 1]
	if not banner or #banner.steps == 0 then return false end
	if running then return true end
	running = true
	run += 1
	local mine, done, cfg = run, 0, app.cfg
	task.spawn(function()
		while mine == run and done < total do
			if not app.playSteps(banner.steps, { speed = 1, owner = "summon" }) then break end
			repeat
				task.wait(0.2)
				if cfg.skipSummon then app.skipScene() end
			until not app.state.playing or mine ~= run
			if mine ~= run then break end
			done += 1
			for _ = 1, 5 do
				task.wait(0.2)
				if cfg.skipSummon then app.skipScene() end
			end
			if not cfg.hideRewards then app.onReward(app.readRewards()) end
			if progress then pcall(progress, done, total) end
			if step then pcall(step) end
			task.wait(cfg.summonDelay)
		end
		table.insert(data.history, 1, os.date("%d/%m %H:%M") .. "  " .. banner.name .. "  × " .. done)
		data.history[31] = nil
		app.store(FILE, data)
		running = false
	end)
	return true
end

app.builders.Summon = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local p = ui.page("summon", "⭐ Summon Manager", L("Dạy 1 lượt quay, rồi chụp cửa sổ banner để xem ảnh, unit và tỉ lệ.", "Teach one summon, then capture the banner window for art, units and rates."))
	local selected = 1
	local left = ui.card(p, 266, 90, 620, 794, L("Banner đã học", "Taught banners"))
	local list = ui.list(left, 16, 60, 588, 190)
	local name = ui.input(left, L("Tên banner", "Banner name"), 16, 722, 0, 0)
	local art = ui.make("ImageLabel", { Position = UDim2.fromOffset(16, 262), Size = UDim2.fromOffset(588, 190), BackgroundColor3 = C.dark, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit, Image = "", ZIndex = 3 }, left)
	local thumbs = ui.make("Frame", { Position = UDim2.fromOffset(16, 460), Size = UDim2.fromOffset(588, 68), BackgroundTransparency = 1, ZIndex = 3 }, left)
	local detail = ui.list(left, 16, 536, 588, 126)
	local function render()
		ui.clear(list)
		ui.clear(thumbs)
		ui.clear(detail)
		local info = data.list[selected] and data.list[selected].info
		art.Image = info and info.images[1] or ""
		if info then
			for i = 2, math.min(#info.images, 9) do
				ui.make("ImageLabel", { Position = UDim2.fromOffset((i - 2) * 73, 0), Size = UDim2.fromOffset(68, 68), BackgroundColor3 = C.row, BorderSizePixel = 0, Image = info.images[i], ZIndex = 4 }, thumbs)
			end
			text(detail, table.concat(info.texts, "  •  "), 0, 0, 576, math.max(100, #info.texts * 12), 15, C.white).TextYAlignment = Enum.TextYAlignment.Top
		else
			text(detail, L("Chụp cửa sổ banner để xem ảnh, unit, tỉ lệ, số lượt.", "Capture the banner window to see art, units, rates and pity."), 0, 0, 576, 60, 15, C.secondary)
		end
		for i, banner in ipairs(data.list) do
			ui.button(list, banner.name .. "  •  " .. #banner.steps .. L(" lệnh", " calls"), 0, 0, 576, 56, i == selected and C.primary or C.row).Activated:Connect(function()
				selected = i
				render()
			end)
		end
	end
	name.Position, name.Size = UDim2.fromOffset(16, 728), UDim2.fromOffset(180, 50)
	ui.action(left, L("⏺ Dạy quay", "⏺ Teach"), 204, 728, 160, 50, function()
		if app.startRecording() then
			app.setShown(false)
			app.notify(L("Quay 1 lần, rồi mở hub bấm Lưu", "Summon once, then open hub and Save"))
		end
	end)
	ui.action(left, L("💾 Lưu", "💾 Save"), 372, 728, 108, 50, function()
		if not app.state.recording then return end
		local steps = app.stopRecording()
		if #steps == 0 then app.notify(L("Chưa bắt được lệnh nào", "Nothing captured")) return end
		local current = data.list[selected]
		if current and #current.steps == 0 then
			current.steps = steps
		else
			table.insert(data.list, { name = name.Text ~= "" and name.Text or ("Banner " .. (#data.list + 1)), steps = steps })
			selected = #data.list
		end
		app.store(FILE, data)
		render()
	end)
	ui.action(left, L("🗑 Xóa", "🗑 Delete"), 488, 728, 116, 50, function()
		table.remove(data.list, selected)
		selected = 1
		app.store(FILE, data)
		render()
	end, C.row)

	local right = ui.card(p, 900, 90, 762, 330, "AUTO SUMMON")
	ui.action(left, L("📸 Chụp banner đang mở (cho mục đang chọn)", "📸 Capture open banner (selected)"), 16, 672, 588, 46, function()
		if not data.list[selected] then
			table.insert(data.list, { name = name.Text ~= "" and name.Text or ("Banner " .. (#data.list + 1)), steps = {} })
			selected = #data.list
		end
		app.pickWindow(function(texts, images)
			local ids = {}
			for i, image in ipairs(images) do
				if i <= 9 then table.insert(ids, image.id) end
			end
			local lines = {}
			for i = 1, math.min(#texts, 40) do lines[i] = texts[i] end
			data.list[selected].info = { images = ids, texts = lines }
			app.store(FILE, data)
			render()
		end)
	end, C.row)
	ui.cycle(right, 16, 62, 360, L("Số lượt", "Count"), "summonCount", { 1, 5, 10, 25, 50, 100 })
	ui.cycle(right, 386, 62, 360, L("Giãn cách (giây)", "Delay (s)"), "summonDelay", { 1, 2, 3, 5, 8 })
	ui.toggle(right, 16, 124, 730, L("Ẩn bảng kết quả để quay nhanh", "Hide result popups"), "hideRewards")
	local progress = text(right, "", 16, 186, 360, 36, 20, C.accent, ui.CENTER)
	ui.toggle(right, 386, 180, 360, L("Tự bấm Skip hoạt ảnh", "Press Skip on animations"), "skipSummon")
	ui.action(right, "▶ Auto Summon", 16, 234, 360, 70, function()
		local ok = app.runSummon(cfg.summonCount, nil, selected, function(done, total) progress.Text = done .. " / " .. total end)
		if ok == false then app.notify(L("Hãy dạy 1 banner", "Teach a banner first"), "warn") end
	end)
	ui.action(right, "⏹ Stop Summon", 386, 234, 360, 70, function()
		run += 1
		app.stopPlayback()
	end, C.row)
	local hist = ui.card(p, 900, 434, 762, 450, L("Lịch sử (số lượt đã gửi)", "History (calls sent)"))
	local log = text(hist, "", 20, 62, 722, 370, 18)
	log.TextYAlignment = Enum.TextYAlignment.Top
	local stats = text(hist, "", 380, 62, 362, 370, 17, C.accent)
	stats.TextYAlignment = Enum.TextYAlignment.Top
	log.Size = UDim2.fromOffset(344, 370)
	ui.action(hist, L("Xóa thống kê", "Reset stats"), 600, 8, 146, 34, function()
		table.clear(data.tally)
		table.clear(data.history)
		app.store(FILE, data)
	end, C.row)
	ui.live("summon", function()
		log.Text = table.concat(data.history, "\n", 1, math.min(#data.history, 14))
		local rows = {}
		for key, count in pairs(data.tally) do table.insert(rows, { key, count }) end
		table.sort(rows, function(a, b) return a[2] > b[2] end)
		local out = { L("Kết quả đọc được:", "Results read:") }
		for i = 1, math.min(#rows, 13) do out[#out + 1] = rows[i][2] .. " × " .. rows[i][1] end
		stats.Text = table.concat(out, "\n")
	end)
	render()
end
