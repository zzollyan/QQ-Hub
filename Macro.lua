app.builders.Macro = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local lib, state = app.library, app.state
	local p = ui.page("macro", "🎬 Macro Manager", L("Bấm Ghi ngay đầu trận. Lệnh chạy đúng thứ tự, đặt unit được kiểm tra và thử lại.", "Record from match start. Steps run in order; placements are verified."))

	local left = ui.card(p, 266, 90, 560, 794, "MACRO LIBRARY")
	local search = ui.input(left, L("🔎 Tìm macro", "🔎 Search"), 16, 62, 528, 46)
	local list = ui.list(left, 16, 120, 528, 532)
	local name = ui.input(left, L("Tên macro", "Macro name"), 16, 666, 528, 46)
	local confirm = false
	local function busy()
		if state.recording then app.notify(L("Đang ghi, hãy dừng trước", "Stop recording first")) return true end
		return false
	end
	local function render()
		ui.clear(list)
		for i, m in ipairs(lib.list) do
			if m.name:lower():find(search.Text:lower(), 1, true) then
				local last = m.steps[#m.steps]
				local seconds = last and math.floor(last.d) or 0
				local b = ui.button(list, ("  %s\n  %d %s · %d:%02d · %s"):format(m.name, #m.steps, L("thao tác", "steps"), seconds // 60, seconds % 60, m.created ~= "" and m.created or "—"), 0, 0, 516, 68, i == lib.current and C.primary or C.row)
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.TextSize = 17
				b.Activated:Connect(function()
					if busy() then return end
					app.stopPlayback()
					lib.current = i
					app.saveLibrary()
					render()
				end)
			end
		end
	end
	ui.action(left, L("➕ Tạo mới", "➕ New"), 16, 726, 170, 50, function()
		if busy() then return end
		app.newMacro(name.Text)
		name.Text = ""
		render()
	end)
	ui.action(left, L("✏️ Đổi tên", "✏️ Rename"), 195, 726, 170, 50, function()
		local m = app.current()
		if m and name.Text ~= "" then
			m.name = name.Text
			name.Text = ""
			app.saveLibrary()
			render()
		end
	end, C.row)
	local remove
	remove = ui.action(left, L("🗑 Xóa", "🗑 Delete"), 374, 726, 170, 50, function()
		if busy() or not app.current() then return end
		if not confirm then
			confirm = true
			remove.Text = L("Bấm lần nữa", "Tap again")
			task.delay(3, function()
				confirm = false
				remove.Text = L("🗑 Xóa", "🗑 Delete")
			end)
			return
		end
		confirm = false
		remove.Text = L("🗑 Xóa", "🗑 Delete")
		app.stopPlayback()
		table.remove(lib.list, lib.current)
		lib.current = math.max(1, lib.current - 1)
		app.saveLibrary()
		render()
	end, C.row)

	local rec = ui.card(p, 840, 90, 822, 250, "RECORD")
	ui.action(rec, L("⏺ Ghi", "⏺ Record"), 16, 64, 190, 70, function()
		if state.recording then return end
		if not app.current() then app.newMacro(name.Text) end
		local m = app.current()
		if #m.steps > 0 then app.newMacro(m.name .. " (2)") end
		if app.startRecording() then
			render()
			app.setShown(false)
			app.notify(L("Đang ghi. Bấm 👑 để mở lại hub", "Recording. Tap 👑 to reopen"))
		end
	end, Color3.fromHex("B02A55"))
	ui.action(rec, L("⏸ Tạm dừng / Tiếp", "⏸ Pause / Resume"), 215, 64, 290, 70, app.pauseRecording, C.row)
	ui.action(rec, L("⏹ Dừng và lưu", "⏹ Stop and save"), 514, 64, 292, 70, function()
		if not state.recording then return end
		local steps = app.stopRecording()
		local m = app.current()
		m.steps = steps
		app.notify(app.saveLibrary() and (L("Đã lưu ", "Saved ") .. #steps .. L(" thao tác", " steps")) or L("Không lưu được file", "Save failed"))
		render()
	end)
	local live = text(rec, "", 20, 146, 786, 92, 18, C.accent)
	live.TextYAlignment = Enum.TextYAlignment.Top

	local play = ui.card(p, 840, 354, 822, 370, "PLAYBACK")
	ui.action(play, L("⏸ Tạm dừng", "⏸ Pause"), 544, 64, 262, 70, function()
		if state.playing then state.paused = not state.paused end
	end, C.row)
	ui.action(play, L("▶ Phát Macro", "▶ Play"), 16, 64, 256, 70, function()
		if app.playCurrent() then app.setShown(false) end
	end)
	ui.action(play, L("⏹ Dừng phát", "⏹ Stop"), 280, 64, 256, 70, function()
		app.set("play", false)
		app.stopPlayback()
	end, C.row)
	ui.toggle(play, 16, 146, 390, "Loop Macro", "loop")
	ui.toggle(play, 416, 146, 390, L("Tự phát mỗi trận", "Auto play each match"), "play")
	ui.cycle(play, 16, 208, 390, L("Tốc độ", "Speed"), "speed", { 0.5, 0.75, 1, 1.25, 1.5, 2 })
	ui.cycle(play, 416, 208, 390, L("Số lần lặp", "Repeat count"), "repeats", { 1, 2, 3, 5, 10, 25 })
	ui.toggle(play, 16, 270, 390, L("Đồng bộ theo wave", "Sync to wave"), "waveSync")
	ui.cycle(play, 416, 270, 390, L("Thử lại tối đa (giây)", "Retry up to (s)"), "retryFor", { 0, 20, 60, 180, 600 })

	local more = ui.card(p, 840, 738, 822, 146)
	ui.cycle(more, 16, 16, 390, L("Trễ trước tự phát", "Start delay"), "delay", { 3, 5, 8, 15, 30 })
	ui.cycle(more, 416, 16, 390, L("Nghỉ giữa vòng", "Gap between loops"), "gap", { 5, 10, 15, 30, 60, 120 })
	ui.action(more, L("↩ Xóa thao tác cuối", "↩ Remove last step"), 16, 80, 390, 50, function()
		local m = app.current()
		if m and not state.recording and #m.steps > 0 then
			table.remove(m.steps)
			app.saveLibrary()
			render()
		end
	end, C.row)
	ui.action(more, L("🔢 Chọn ô số wave", "🔢 Pick wave label"), 416, 80, 390, 50, app.pickWave, C.row)

	ui.bind(search:GetPropertyChangedSignal("Text"), render)
	ui.live("macro", function()
		local m = app.current()
		live.Text = (state.hooked and L("Hook: sẵn sàng", "Hook: ready") or L("Hook: executor không hỗ trợ ghi", "Hook: unsupported executor"))
			.. "  •  " .. L("Đang chọn: ", "Selected: ") .. (m and m.name or "—")
			.. "\n" .. (state.recording and (L("Đã ghi: ", "Captured: ") .. state.total) or state.playing and (L("Bước ", "Step ") .. state.step .. "/" .. state.total .. L("  •  lỗi: ", "  •  failed: ") .. state.failed) or L("Trạng thái: chờ", "Idle"))
			.. "  •  Wave: " .. tostring(app.wave() or "?")
	end)
	ui.live("macro", (function()
		local seen = 0
		return function()
			local m = app.current()
			local n = m and #m.steps or 0
			if n ~= seen then
				seen = n
				render()
			end
		end
	end)())
	render()
end
