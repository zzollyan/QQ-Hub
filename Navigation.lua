local ITEMS = {
	{ "home", "🏠", "Trang Chủ", "Home" },
	{ "features", "🧩", "Tính Năng", "Features" },
	{ "settings", "⚙️", "Cài Đặt", "Settings" },
	{ "about", "ℹ️", "Thông Tin", "About" },
	{ "exit", "🚪", "Thoát", "Exit" },
}

function app.buildNav(side)
	local ui, L = app.ui, app.L
	local C, text, box = ui.C, ui.text, ui.box
	ui.art(side, "main.png", 0, 300, 240, 250, 2, 4, 240, 250, 24, 4)
	local highlight = box(side, 8, 268, 228, 56, C.primary, 14, 3)
	ui.stroke(highlight, Color3.fromHex("E5B5FF"), 0.1)
	local order = {}
	for i, item in ipairs(ITEMS) do
		local y = 268 + (i - 1) * 62
		order[item[1]] = y
		text(side, item[2], 26, y, 40, 56, 28, C.light, ui.CENTER, 4)
		text(side, L(item[3], item[4]), 86, y, 150, 56, 24, C.light, nil, 4)
		local b = ui.make("TextButton", { Position = UDim2.fromOffset(8, y), Size = UDim2.fromOffset(228, 56), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, side)
		ui.press(b)
		ui.on(b, function()
			if item[1] == "exit" then ui.exit.Visible = true else app.show(item[1]) end
		end)
		b.MouseEnter:Connect(function() ui.tween(b, 0.2, { Position = UDim2.fromOffset(14, y) }) end)
		b.MouseLeave:Connect(function() ui.tween(b, 0.2, { Position = UDim2.fromOffset(8, y) }) end)
	end
	ui.art(side, "main.png", 244, 300, 232, 196, 6, 624, 232, 196, 18, 3)
	local plaque = box(side, 12, 820, 220, 100, Color3.fromHex("10081F"), 18, 4)
	ui.stroke(plaque, C.primary, 0.1)
	text(plaque, "QQ Hub ✨", 0, 12, 220, 40, 30, Color3.fromHex("E5B5FF"), ui.CENTER, 5)
	text(plaque, "Play Better • Enjoy More!", 0, 58, 220, 28, 14, C.light, ui.CENTER, 5)

	app.view = "home"
	function app.show(name)
		if not app.pages[name] then return end
		app.view = name
		for key, page in pairs(app.pages) do page.Visible = key == name end
		local target = order[name] or order.features
		ui.tween(highlight, 0.25, { Position = UDim2.fromOffset(8, target) })
		local page = app.pages[name]
		page.Position = UDim2.fromOffset(46, 0)
		ui.tween(page, 0.3, { Position = UDim2.fromOffset(0, 0) })
		ui.tip.Visible = false
	end
end

app.builders.Features = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("features", L("🧩 Tính Năng", "🧩 Features"), L("Tất cả công cụ của QQ Hub", "Every QQ Hub tool"))
	local items = {
		{ "join", "📍", "Join Map", L("Lưu và vào map", "Save and join maps") },
		{ "teleport", "🌀", "Teleport", L("Địa điểm, người chơi", "Places and players") },
		{ "lobby", "📖", "Lobby", L("Hướng dẫn", "Guides") },
		{ "gameplay", "⚔️", "Gameplay", L("Đồ họa, unit, trận", "Graphics, units, match") },
		{ "autoplay", "🤖", "Auto Play", L("Engine tự động", "Automation engine") },
		{ "strategy", "🧠", "Strategy Manager", L("Lưu, sửa, chia sẻ chiến thuật", "Manage strategies") },
		{ "macro", "🎬", "Macro", L("Ghi và phát", "Record and play") },
		{ "kaitun", "👑", "Kaitun TD", L("Tiến trình dài hạn", "Long-term progress") },
		{ "sessions", "🗂️", L("Phiên & Profile", "Sessions"), L("Nhiều cấu hình, nhiều phiên", "Profiles and sessions") },
		{ "summon", "⭐", "Summon", L("Banner và tự quay", "Banners") },
		{ "mis", "🧰", "Mis", L("Config, task, tiện ích", "Config and utilities") },
		{ "logs", "🧾", L("Nhật ký lỗi", "Logs"), L("Lỗi và cảnh báo", "Errors and warnings") },
	}
	for i, item in ipairs(items) do
		local x, y = 266 + (i - 1) % 3 * 469, 90 + (i - 1) // 3 * 200
		local b = ui.button(p, "", x, y, 458, 188, C.panel, 20)
		ui.border(b, item[1] == "kaitun" and C.gold or C.primary)
		text(b, item[2], 16, 40, 120, 100, 64, C.white, ui.CENTER, 4)
		text(b, item[3], 150, 52, 296, 40, 27, C.white, nil, 4)
		text(b, item[4], 150, 98, 296, 40, 17, C.secondary, nil, 4)
		ui.on(b, function() app.show(item[1]) end)
		ui.hoverScale(b)
	end
end

function app.diagnose()
	local checks = {
		{ "Macro recording (hookmetamethod)", app.state.hooked },
		{ "Auto click (getconnections/firesignal)", getconnections ~= nil or firesignal ~= nil },
		{ "Save settings (writefile/readfile/isfile)", writefile ~= nil and readfile ~= nil and isfile ~= nil },
		{ "UI images (getcustomasset)", (getcustomasset or getsynasset) ~= nil },
		{ "Session list (listfiles)", listfiles ~= nil },
		{ "Multi-device sync (request)", app.request() ~= nil },
		{ "Clipboard (setclipboard)", setclipboard ~= nil },
		{ "Run after teleport (queue_on_teleport)", (queue_on_teleport or (syn and syn.queue_on_teleport)) ~= nil },
	}
	local passed = 0
	for _, check in ipairs(checks) do
		if check[2] then passed += 1 end
		app.log(check[2] and "INFO" or "ERROR", (check[2] and "OK       " or "MISSING ") .. check[1])
	end
	app.notify(passed .. "/" .. #checks .. app.L(" chức năng executor có sẵn", " executor features available"), passed == #checks and "success" or "warn")
	return passed, #checks
end

app.builders.Logs = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("logs", L("🧾 Nhật ký", "🧾 Logs"), L("Lỗi và cảnh báo gần nhất (cũng lưu ở qqhub_log.txt)", "Recent errors and warnings"))
	local card = ui.card(p, 266, 90, 1396, 794)
	local list = ui.list(card, 16, 16, 1364, 700)
	local shown
	ui.live("logs", function()
		local head = app.log_[1]
		if head == shown then return end
		shown = head
		ui.clear(list)
		for i = 1, math.min(#app.log_, 60) do
			local line = text(list, app.log_[i], 0, 0, 1350, 30, 16, app.log_[i]:find("ERROR") and C.red or C.white)
			line.TextTruncate = Enum.TextTruncate.AtEnd
		end
	end)
	ui.action(card, L("🩺 Kiểm tra executor", "🩺 Check executor"), 16, 728, 446, 50, function()
		app.diagnose()
		shown = false
	end, C.row)
	ui.action(card, L("📋 Sao chép", "📋 Copy"), 475, 728, 446, 50, function()
		setclipboard(table.concat(app.log_, "\n"))
		app.notify(L("Đã sao chép", "Copied"), "success")
	end)
	ui.action(card, L("🗑 Xóa nhật ký", "🗑 Clear"), 934, 728, 446, 50, function()
		table.clear(app.log_)
		app.errorCount, app.lastError = 0, nil
		shown = false
	end, C.row)
end
