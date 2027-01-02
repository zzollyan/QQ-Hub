local FILE = "qqhub_joins_" .. game.GameId .. ".json"
app.joins = app.load(FILE) or {}
local function keep() app.store(FILE, app.joins) end
app.joinStart = nil
local found = {}

local function swap(node, from, to)
	if node == from then return to end
	if type(node) ~= "table" then return node end
	local out = {}
	for k, v in pairs(node) do
		out[k] = (k == "p" or k == "r") and v or swap(v, from, to)
	end
	return out
end
local function mentions(node, value)
	if node == value then return true end
	if type(node) ~= "table" then return false end
	for _, v in pairs(node) do
		if mentions(v, value) then return true end
	end
	return false
end

local function root()
	local c = app.player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
function app.join(entry, target)
	if not entry then return false end
	if entry.place ~= game.PlaceId then
		app.notify(app.L("Map này được lưu ở sảnh khác", "Saved in a different place"))
		return false
	end
	local part = root()
	if part and entry.pos then
		app.player.Character:PivotTo(CFrame.new(table.unpack(entry.pos)))
	end
	local steps = entry.steps
	if target and entry.mapId then
		steps = {}
		for i, step in ipairs(entry.steps) do
			local copy = table.clone(step)
			copy.a = swap(step.a, entry.mapId, target)
			steps[i] = copy
		end
	end
	app.lastJoin = entry
	if #steps > 0 then
		task.delay(0.8, app.playSteps, steps, { speed = 1, owner = "join" })
	end
	return true
end

app.builders.Join = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("join", "📍 Join Map", L("Hub không đoán tên map: bạn dạy 1 lần cách vào map, sau đó bấm Join.", "No invented maps: teach how to join once, then press Join."))
	local CATS = { "Story", "Infinite", "Challenge", "Event" }
	local DIFF = { "Easy", "Normal", "Hard", "Nightmare" }
	local filter, selected, cat, diff, picked = 0, nil, 1, 2, nil

	local left = ui.card(p, 266, 90, 850, 794, L("Map đã lưu", "Saved maps"))
	local tabs = {}
	text(p, "🎮 " .. app.gameName, 700, 28, 700, 24, 16, C.accent, Enum.TextXAlignment.Right)
	local list = ui.list(left, 16, 114, 818, 664)
	local function render()
		ui.clear(list)
		if filter == 5 then
			for _, map in ipairs(found) do
				ui.button(list, "  " .. map.name .. (map.diff and ("  ·  " .. map.diff) or "") .. "  ·  " .. map.source, 0, 0, 806, 52, picked == map and C.primary or C.row).Activated:Connect(function()
					picked = map
					app.joinName.Text = map.name
					render()
				end)
			end
			if #found == 0 then text(list, L("Bấm 'Quét map' để đọc dữ liệu từ game đang chạy.", "Press Scan maps to read the running game."), 0, 0, 806, 60, 18, C.secondary, ui.CENTER) end
		end
		for i, entry in ipairs(app.joins) do
			if filter == 0 or filter < 5 and entry.cat == CATS[filter] then
				local here = entry.place == game.PlaceId
				local b = ui.button(list, ("  %s\n  %s · Stage %s · %s · %s"):format(entry.name, entry.cat, entry.stage, entry.diff, here and L("sẵn sàng", "ready") or L("khác sảnh", "other place")), 0, 0, 806, 70, selected == i and C.primary or C.row)
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.Activated:Connect(function()
					selected = i
					render()
				end)
			end
		end
		if #app.joins == 0 and filter < 5 then
			text(list, L("Chưa có map nào. Tạo ở bảng bên phải.", "No maps yet. Create one on the right."), 0, 0, 806, 60, 18, C.secondary, ui.CENTER)
		end
		for i, b in ipairs(tabs) do b.BackgroundColor3 = filter == i - 1 and C.primary or C.row end
	end
	for i, name in ipairs({ L("Tất cả", "All"), "Story", "Infinite", "Challenge", "Event", L("🔍 Quét map", "🔍 Scan maps") }) do
		tabs[i] = ui.action(left, name, 16 + (i - 1) * 137, 60, 130, 42, function()
			filter = i - 1
			if filter == 5 and #found == 0 then
				app.discover("map", function(out) found = out render() end)
			end
			render()
		end, C.row)
	end

	local right = ui.card(p, 1130, 90, 532, 794, L("Tạo map / Join", "Create / Join"))
	local name = ui.input(right, L("Tên map", "Map name"), 20, 66, 492, 50)
	app.joinName = name
	local stage = ui.input(right, "Stage / Act", 20, 126, 492, 50)
	local catButton, diffButton
	catButton = ui.action(right, L("Loại: ", "Type: ") .. CATS[cat], 20, 186, 240, 50, function()
		cat = cat % #CATS + 1
		catButton.Text = L("Loại: ", "Type: ") .. CATS[cat]
	end, C.row)
	diffButton = ui.action(right, L("Độ khó: ", "Difficulty: ") .. DIFF[diff], 272, 186, 240, 50, function()
		diff = diff % #DIFF + 1
		diffButton.Text = L("Độ khó: ", "Difficulty: ") .. DIFF[diff]
	end, C.row)
	ui.action(right, L("⏺ Bắt đầu dạy cách vào map", "⏺ Start teaching the join"), 20, 254, 492, 58, function()
		if app.startRecording() then
			app.joinStart = { place = game.PlaceId }
			app.setShown(false)
			app.notify(L("Đi tới pod, chọn map, rồi mở hub bấm Lưu", "Go to the pod, pick the map, then open hub and Save"))
		end
	end)
	ui.action(right, L("💾 Lưu map (khi đang đứng ở pod)", "💾 Save map (while at the pod)"), 20, 322, 492, 58, function()
		local part = root()
		local steps = app.state.recording and app.joinStart and app.stopRecording() or {}
		local pos = part and { part.CFrame:GetComponents() }
		if name.Text == "" or (not pos and #steps == 0) then
			app.notify(L("Hãy nhập tên map", "Enter a map name"))
			return
		end
		local mapId
		if picked and mentions(steps, picked.id) then mapId = picked.id end
		table.insert(app.joins, { mapId = mapId, name = name.Text, stage = stage.Text ~= "" and stage.Text or "1", cat = CATS[cat], diff = DIFF[diff], place = app.joinStart and app.joinStart.place or game.PlaceId, pos = pos, steps = steps })
		app.joinStart = nil
		selected = #app.joins
		keep()
		render()
	end)
	ui.action(right, "🚀 Join Map", 20, 416, 492, 80, function()
		if not selected then app.notify(L("Hãy chọn map", "Select a map")) return end
		local entry = app.joins[selected]
		app.join(entry, entry.mapId and picked and picked.id)
	end)
	ui.action(right, L("🗑 Xóa map đã chọn", "🗑 Delete selected"), 20, 508, 492, 50, function()
		if not selected then return end
		table.remove(app.joins, selected)
		selected = nil
		keep()
		render()
	end, C.row)
	text(right, L("Khi Join: hub dịch chuyển tới vị trí pod đã lưu rồi phát lại các lệnh chọn map. Muốn đổi map: quét map, chọn đúng map trước khi dạy; nếu lệnh game chứa ID map, hub thay được sang map khác đang chọn.", "Join teleports to the saved pod and replays your actions. To switch maps: scan, pick the map before teaching; if the call contains its ID the hub can swap it."), 24, 580, 484, 100, 16, C.secondary)
	render()
end
