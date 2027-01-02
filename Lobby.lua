local DOCS = {
	{ "Giới thiệu", "About", "QQ Hub là hub cho các game thủ thành trên Roblox. Mọi tính năng tự động đều TẮT cho tới khi bạn bật.\nGame hỗ trợ: cơ chế chung cho Anime Adventures, Anime Crusaders, Meme Defense và game thủ thành dùng RemoteEvent/RemoteFunction. Chưa có game nào được xác nhận đã chạy thử đầy đủ.", "QQ Hub targets Roblox tower defense games. Automation is OFF until you enable it.\nGeneric support for games using RemoteEvent/RemoteFunction. No game is confirmed as fully tested." },
	{ "Macro", "Macro", "1. Vào trận, mở Macro, bấm Tạo mới.\n2. Bấm Ghi NGAY đầu trận rồi chơi bình thường.\n3. Hết trận bấm Dừng và lưu.\n4. Trận sau bấm Phát, hoặc bật Tự phát.\nĐồng bộ theo wave: nếu hub đọc được số wave, mỗi lệnh chờ đúng wave đã ghi.\nLệnh đặt unit được kiểm tra: chưa thấy unit (thiếu tiền) thì thử lại.", "1. Open Macro, press New.\n2. Press Record at match start and play.\n3. Press Stop and save.\n4. Press Play next match, or enable autoplay.\nWave sync waits for the recorded wave. Placements are verified and retried." },
	{ "Auto Play", "Auto Play", "Bấm Học: Đặt unit rồi đặt 1 con. Học: Nâng cấp rồi nâng 1 con. Bật Smart Auto Play.\nBuff: bấm Học buff rồi dùng kỹ năng buff của 1 unit; lặp lại cho từng unit buff. Hub dùng luân phiên theo chu kỳ bạn chọn.", "Teach a placement and an upgrade, then enable Smart Auto Play.\nBuff: teach each support unit's ability; the hub rotates them on your interval." },
	{ "Join Map", "Join Map", "Nhập tên, bấm Bắt đầu dạy, đi vào pod và chọn map, mở hub bấm Lưu. Lần sau chỉ cần chọn và Join.", "Enter a name, start teaching, enter the pod and pick the map, then Save." },
	{ "FPS Boost", "FPS Boost", "Gameplay > Graphics. Performance bật FPS Boost và tắt hiệu ứng. Tắt FPS Boost cần vào lại game để khôi phục.", "Gameplay > Graphics. Rejoin after disabling FPS Boost." },
	{ "Mẹo", "Tips", "• Ghi macro bằng đội hình và vị trí cố định.\n• Nút game không được bấm? Mis > Quét nút, gửi file qqhub_scan.\n• Nhấn RightShift hoặc nút 👑 để ẩn/hiện hub.", "• Keep the same team when using a macro.\n• Buttons not pressed? Mis > Scan buttons.\n• RightShift or 👑 toggles the hub." },
	{ "Changelog", "Changelog", "v2.0.0\n• Automation Engine dạng state machine, Strategy Manager, Phiên & Profile, Kaitun có nhiệm vụ, Nhật ký lỗi.\n• Sidebar theo ảnh mẫu.\n\nv1.1.0\n• Quét map, chụp banner, đọc quest từ game.\n• Theme Light/Auto, VIP qua vip.json, chọn unit, chiến thuật thích ứng, preset buff AA.\n\nv1.0.0\n• Giao diện mới theo thiết kế 9 mục.\n• Sửa bấm lung tung: không còn giả lập phím/chạm; chỉ bấm nút kết quả khi trận kết thúc.\n• Thư viện macro, tạm dừng, tốc độ, số lần lặp, đồng bộ wave, kiểm tra đặt unit.\n• Bỏ Anime Pixel Legends.", "v1.1.0\n• Map scan, banner capture, quest reading, themes, VIP, adaptive play.\n\nv1.0.0\n• New 9-section interface.\n• No more simulated keys/taps.\n• Macro library, pause, speed, repeat, wave sync, placement checks." },
}

local notice = { "" }
task.spawn(function()
	local ok, data = pcall(function() return app.Http:JSONDecode(game:HttpGet(app.BASE_URL .. "version.json")) end)
	if ok and type(data) == "table" and data.version then
		notice[1] = (data.version ~= app.VERSION and "🔔 " .. data.version .. " — " or "✅ ") .. tostring(data.notice or "")
	end
end)

app.builders.Lobby = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("lobby", "📖 Lobby", L("Trung tâm hướng dẫn  •  Game: ", "Documentation  •  Game: ") .. app.gameName)
	local news = text(p, "", 760, 28, 690, 24, 16, ui.C.gold, Enum.TextXAlignment.Right)
	ui.live("lobby", function() news.Text = notice[1] end)
	local left = ui.card(p, 266, 90, 340, 794)
	local search = ui.input(left, L("🔎 Tìm hướng dẫn", "🔎 Search docs"), 16, 16, 308, 48)
	local list = ui.list(left, 16, 76, 308, 704)
	local right = ui.card(p, 620, 90, 1042, 794)
	local title = text(right, "", 30, 20, 980, 40, 30, C.accent)
	local body = text(right, "", 30, 80, 980, 690, 21)
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.Font = Enum.Font.GothamMedium
	local function open(d)
		title.Text = L(d[1], d[2])
		body.Text = L(d[3], d[4])
	end
	local function render()
		ui.clear(list)
		local q = search.Text:lower()
		for _, d in ipairs(DOCS) do
			if q == "" or (L(d[1], d[2]) .. " " .. L(d[3], d[4])):lower():find(q, 1, true) then
				ui.button(list, L(d[1], d[2]), 0, 0, 296, 52, C.row).Activated:Connect(function() open(d) end)
			end
		end
	end
	ui.bind(search:GetPropertyChangedSignal("Text"), render)
	render()
	open(DOCS[1])
end
