local cfg = app.cfg
local FILE = "qqhub_strategies_" .. game.GameId .. ".json"
local book = app.load(FILE) or { current = 0, list = {} }
app.strategies = book
local KEYS = { "place", "upgrade", "ability", "buff", "autoSell", "sellWave", "maxUnits", "spacing", "placeOrder", "focus", "abilityEvery", "buffEvery", "abilityMode", "abilityWave", "adaptive", "lateWave", "moneyReserve" }

local function copy(value)
	return app.Http:JSONDecode(app.Http:JSONEncode(value))
end
local function keep() return app.store(FILE, book) end
local function snapshot(name)
	local settings = {}
	for _, key in ipairs(KEYS) do settings[key] = cfg[key] end
	return { name = name, settings = settings, learned = copy(app.smart.data), saved = os.date("%d/%m/%Y %H:%M") }
end
function app.strategyName()
	local s = book.list[book.current]
	return s and s.name or app.L("chưa lưu", "unsaved")
end
function app.createStrategy(name)
	table.insert(book.list, snapshot(name ~= "" and name or ("Strategy " .. (#book.list + 1))))
	book.current = #book.list
	return keep()
end
function app.updateStrategy(i)
	if not book.list[i] then return false end
	book.list[i] = snapshot(book.list[i].name)
	return keep()
end
function app.applyStrategy(i)
	local s = book.list[i]
	if not s then return false end
	for _, key in ipairs(KEYS) do
		if type(s.settings[key]) == type(app.defaults[key]) then app.set(key, s.settings[key]) end
	end
	app.setLearned(copy(s.learned))
	book.current = i
	return keep()
end
function app.deleteStrategy(i)
	if not book.list[i] then return false end
	table.remove(book.list, i)
	book.current = 0
	return keep()
end
function app.importStrategy(raw)
	local ok, s = pcall(app.Http.JSONDecode, app.Http, raw)
	if not ok or type(s) ~= "table" or type(s.name) ~= "string" or type(s.settings) ~= "table" or type(s.learned) ~= "table" then return false end
	table.insert(book.list, s)
	return keep()
end

app.builders.Strategy = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("strategy", "🧠 Strategy Manager", L("Mỗi game có danh sách chiến thuật riêng: cấu hình + thao tác đã dạy.", "Strategies are per game: settings plus taught actions."))
	local selected = math.max(1, book.current)
	local left = ui.card(p, 266, 90, 760, 794, L("Chiến thuật", "Strategies"))
	local list = ui.list(left, 16, 62, 728, 712)
	local right = ui.card(p, 1040, 90, 622, 794, L("Quản lý", "Manage"))
	local name = ui.input(right, L("Tên chiến thuật", "Strategy name"), 16, 62, 590, 50)
	local json = ui.input(right, L("JSON để Import / kết quả Export", "JSON for import / export"), 16, 520, 590, 190)
	json.MultiLine, json.TextWrapped, json.TextSize = true, true, 13
	local function render()
		ui.clear(list)
		for i, s in ipairs(book.list) do
			local b = ui.button(list, ("  %s%s\n  %d %s · %s"):format(i == book.current and "✔ " or "", s.name, #(s.learned.place or {}), L("vị trí đặt", "placements"), s.saved or "—"), 0, 0, 716, 68, i == selected and C.primary or C.row)
			b.TextXAlignment = Enum.TextXAlignment.Left
			ui.on(b, function()
				selected = i
				render()
			end)
		end
		if #book.list == 0 then text(list, L("Chưa có. Cấu hình ở Auto Play rồi bấm Tạo.", "None yet. Set up Auto Play, then press Create."), 0, 0, 716, 60, 18, C.secondary, ui.CENTER) end
	end
	local function done(ok, message)
		app.notify(ok and message or L("Không thực hiện được", "Failed"), ok and "success" or "warn")
		render()
	end
	ui.action(right, L("➕ Tạo từ cấu hình hiện tại", "➕ Create from current"), 16, 124, 590, 52, function()
		local ok = app.createStrategy(name.Text)
		selected, name.Text = #book.list, ""
		done(ok, L("Đã tạo", "Created"))
	end)
	ui.action(right, L("✔ Áp dụng", "✔ Apply"), 16, 188, 590, 52, function() done(app.applyStrategy(selected), L("Đã áp dụng", "Applied")) end)
	ui.action(right, L("💾 Ghi đè bằng cấu hình hiện tại", "💾 Overwrite with current"), 16, 252, 590, 52, function() done(app.updateStrategy(selected), L("Đã lưu", "Saved")) end, C.row)
	ui.action(right, L("✏️ Đổi tên", "✏️ Rename"), 16, 316, 590, 52, function()
		local s = book.list[selected]
		if not s or name.Text == "" then return done(false) end
		s.name, name.Text = name.Text, ""
		done(keep(), L("Đã đổi tên", "Renamed"))
	end, C.row)
	ui.action(right, L("🗑 Xóa", "🗑 Delete"), 16, 380, 590, 52, function()
		local ok = app.deleteStrategy(selected)
		selected = 1
		done(ok, L("Đã xóa", "Deleted"))
	end, C.row)
	ui.action(right, "📤 Export", 16, 724, 290, 52, function()
		local s = book.list[selected]
		if not s then return done(false) end
		json.Text = app.Http:JSONEncode(s)
		pcall(setclipboard, json.Text)
		done(true, L("Đã xuất", "Exported"))
	end, C.row)
	ui.action(right, "📥 Import", 316, 724, 290, 52, function() done(app.importStrategy(json.Text), L("Đã nhập", "Imported")) end, C.row)
	render()
end
