app.builders.Home = function()
	local ui, L = app.ui, app.L
	local C, text, box = ui.C, ui.text, ui.box
	local p = ui.page("home")

	local hero = box(p, 260, 4, 1408, 306, C.panel, 24, 1)
	ui.gradient(hero, Color3.fromHex("14062F"), Color3.fromHex("6A2BD0"), 0)
	ui.art(p, "main.png", 0, 0, 1000, 296, 668, 6, 1000, 296, 22, 2)
	local fade = box(p, 668, 6, 190, 296, C.white, 0, 3)
	fade.BackgroundColor3 = Color3.fromHex("2B0F63")
	ui.make("UIGradient", { Transparency = NumberSequence.new(0, 1) }, fade)

	local ring = box(p, 282, 48, 128, 128, C.primary, 64, 4)
	ui.stroke(ring, C.accent, 0, 3)
	ui.make("ImageLabel", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(120, 120), BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. app.player.UserId .. "&w=150&h=150", ZIndex = 4 }, ring)
	ui.art(ring, "main.png", 480, 300, 136, 136, 0, 0, 128, 128, 64, 5)
	text(p, L("Xin chào, ", "Hello, ") .. app.player.DisplayName .. "! ✅", 436, 66, 480, 36, 29, C.light, nil, 5)
	text(p, L("Cùng QQ Hub chinh phục mọi tựa game Thủ Thành!", "Conquer every tower defense game! ⭐"), 436, 108, 460, 44, 17, C.light, nil, 5)
	local chip = box(p, 436, 166, 340, 42, Color3.fromHex("10081F"), 12, 5)
	ui.stroke(chip, C.primary, 0.2)
	text(chip, "⭐ " .. L("Phiên bản: ", "Version: ") .. app.VERSION .. "   |   👑 QQ Team", 0, 0, 340, 42, 16, C.light, ui.CENTER, 6)

	local head = box(p, 266, 252, 420, 64, C.panel, 18, 6)
	ui.stroke(head, C.primary, 0.3)
	text(head, "⭐", 12, 0, 50, 64, 32, C.white, ui.CENTER, 7)
	text(head, L("Tính Năng Nổi Bật", "Featured"), 70, 8, 340, 28, 24, C.white, nil, 7)
	text(head, L("Những tính năng mạnh mẽ dành cho bạn!", "Powerful tools for you!"), 70, 36, 340, 20, 14, C.secondary, nil, 7)
	local search = ui.input(p, L("🔎 Tìm chức năng...", "🔎 Search..."), 700, 262, 300, 44)
	search.ZIndex = 7

	local data = {
		{ "join", "Join Map", L("Tham gia nhanh các map\nthủ thành đã lưu!", "Quick-join your saved\ntower defense maps!"), L("Join Ngay", "Join Now") },
		{ "teleport", "Teleport", L("Dịch chuyển đến địa điểm\nhoặc người chơi!", "Teleport to places\nor players!"), L("Teleport Ngay", "Teleport") },
		{ "lobby", "Lobby", L("Hướng dẫn, mẹo chơi\nvà thông tin script!", "Guides, tips and\nscript info!"), L("Xem Ngay", "Read") },
		{ "gameplay", "Gameplay", L("Đồ họa, quản lý unit\nvà điều khiển trận!", "Graphics, units and\nmatch control!"), L("Bắt Đầu", "Start") },
		{ "autoplay", "Auto Play", L("Dạy 1 lần, tự đặt,\nnâng và buff!", "Teach once: place,\nupgrade and buff!"), L("Kích Hoạt", "Activate") },
		{ "mis", "Mis", L("Config, Task và nhiều\ncông cụ hữu ích!", "Config, tasks and\nutilities!"), L("Mở Ngay", "Open") },
		{ "macro", "Macro", L("Ghi lại, tạo và phát\nMacro dễ dàng!", "Record, manage and\nplay macros!"), L("Quản Lý", "Manage") },
		{ "summon", "Summon", L("Học thao tác quay,\ntự quay nhiều lượt!", "Teach a summon,\nrepeat it!"), L("Quay Ngay", "Summon") },
		{ "kaitun", "Kaitun", L("Tự vào map, đánh và\nchơi lại liên tục!", "Auto join, fight and\nreplay nonstop!"), L("Kích Hoạt", "Activate") },
	}
	local cards = {}
	for i, d in ipairs(data) do
		local col, row = (i - 1) % 3, (i - 1) // 3
		local x, y = 266 + col * 469, 326 + row * 189
		local gold = d[1] == "kaitun"
		local f = box(p, x, y, 458, 178, Color3.fromHex("160D2B"), 16, 3)
		ui.border(f, gold and C.gold or C.primary)
		ui.hoverScale(f)
		ui.art(f, "cards.png", (i - 1) % 2 * 434, (i - 1) // 2 * 178, 434, 176, 0, 0, 458, 178, 16, 3)
		text(f, d[2] .. "  ➜", 154, 22, 200, 34, 27, gold and Color3.fromHex("FFC857") or C.light, nil, 5)
		text(f, d[3], 154, 62, 196, 50, 15, C.light, nil, 5).TextYAlignment = Enum.TextYAlignment.Top
		local b = ui.button(f, "▶  " .. d[4], 154, 120, 190, 40, gold and Color3.fromHex("7A3BD6") or C.primary, 12, 6)
		b.TextSize = 17
		local side = ui.make("TextButton", { Size = UDim2.fromOffset(150, 178), BackgroundTransparency = 1, Text = "", ZIndex = 6 }, f)
		ui.on(side, function() app.show(d[1]) end)
		ui.on(b, function() app.show(d[1]) end)
		cards[i] = { frame = f, find = (d[2] .. " " .. d[3]):lower(), id = d[1] }
	end
	ui.bind(search:GetPropertyChangedSignal("Text"), function()
		local q = search.Text:lower()
		for _, card in ipairs(cards) do
			card.frame.Visible = q == "" or card.find:find(q, 1, true) ~= nil
		end
	end)
	ui.bind(search.FocusLost, function(enter)
		if not enter then return end
		for _, card in ipairs(cards) do
			if card.frame.Visible then app.show(card.id) return end
		end
	end)
end
