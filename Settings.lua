app.builders.Settings = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local p = ui.page("settings", L("🔧 Cài đặt", "🔧 Settings"), L("Tùy chỉnh trải nghiệm", "Customize your experience"))
	local f = ui.card(p, 266, 90, 1396, 560)
	text(f, "Theme", 30, 24, 300, 46, 22)
	for i, item in ipairs({ { "dark", "🌙 Dark" }, { "light", "☀️ Light" }, { "auto", "🕒 Auto (6h–18h)" } }) do
		ui.action(f, item[2], 340 + (i - 1) * 232, 24, 220, 46, function()
			app.set("theme", item[1])
			app.buildUI("settings")
		end, cfg.theme == item[1] and C.primary or C.row)
	end
	ui.cycle(f, 30, 96, 660, L("Cỡ giao diện (%)", "UI scale (%)"), "uiScale", { 70, 80, 90, 100, 110 })
	ui.toggle(f, 706, 96, 660, "Animation", "anim")
	ui.toggle(f, 30, 160, 660, L("Âm thanh nút bấm", "Click sound"), "sound")
	ui.toggle(f, 706, 160, 660, L("Thông báo", "Notifications"), "notify")
	ui.action(f, "🌐 " .. (cfg.lang == "vi" and "Tiếng Việt → English" or "English → Tiếng Việt"), 30, 224, 1336, 52, function()
		cfg.lang = cfg.lang == "vi" and "en" or "vi"
		app.save()
		app.buildUI("settings")
	end, C.row)
	ui.action(f, L("💾 Lưu cài đặt", "💾 Save settings"), 30, 320, 660, 70, function()
		app.notify(app.save() and L("Đã lưu", "Saved") or L("Không ghi được file", "Cannot write"))
	end)
	ui.action(f, L("🔄 Khôi phục mặc định", "🔄 Reset settings"), 706, 320, 660, 70, function()
		app.stopPlayback()
		for k, v in pairs(app.defaults) do cfg[k] = v end
		app.save()
		app.applyScreen()
		app.setEffects(false)
		app.buildUI("settings")
	end, C.row)
end
