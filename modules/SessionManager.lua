local cfg = app.cfg
local FILE = "qqhub_profiles.json"
local DIR = "QQ-Hub/sessions"
local book = app.load(FILE) or { current = "", list = {} }
app.profiles = book
app.began = os.clock()

local function keep() return app.store(FILE, book) end
local function settings()
	local out = {}
	for key in pairs(app.defaults) do out[key] = cfg[key] end
	return out
end
function app.createProfile(name)
	table.insert(book.list, { name = name ~= "" and name or ("Profile " .. (#book.list + 1)), game = app.gameName, settings = settings(), strategy = app.strategyName(), saved = os.date("%d/%m/%Y %H:%M") })
	book.current = book.list[#book.list].name
	return keep()
end
function app.saveProfile(i)
	local p = book.list[i]
	if not p then return false end
	p.settings, p.strategy, p.saved = settings(), app.strategyName(), os.date("%d/%m/%Y %H:%M")
	book.current = p.name
	return keep()
end
function app.loadProfile(i)
	local p = book.list[i]
	if not p then return false end
	app.auto.stop()
	for key, value in pairs(p.settings) do
		if app.defaults[key] ~= nil and type(value) == type(app.defaults[key]) then cfg[key] = value end
	end
	for _, key in ipairs({ "smart", "buff", "play", "kaitun", "paused" }) do cfg[key] = false end
	app.save()
	for s, strategy in ipairs(app.strategies.list) do
		if strategy.name == p.strategy then app.applyStrategy(s) end
	end
	book.current = p.name
	return keep()
end

local SYNC = "qqhub_sync.json"
local sync = app.load(SYNC) or { url = "" }
local remote, syncing = {}, false
app.syncStatus = ""

function app.request()
	return request or http_request or (syn and syn.request) or (http and http.request)
end
function app.setSync(url)
	url = url:gsub("%s", ""):gsub("%.json$", ""):gsub("/+$", "")
	if url ~= "" and not (url:match("^https://[%w%-%.]+%.firebaseio%.com") or url:match("^https://[%w%-%.]+%.firebasedatabase%.app")) then return false end
	sync.url, remote, app.syncStatus = url, {}, ""
	app.store(SYNC, sync)
	return true
end
function app.syncUrl() return sync.url end
local function call(method, path, body)
	local send = app.request()
	if not send then return nil end
	local ok, response = pcall(send, { Url = sync.url .. path, Method = method, Headers = { ["Content-Type"] = "application/json" }, Body = body })
	if ok and response and response.StatusCode and response.StatusCode >= 200 and response.StatusCode < 300 then return response.Body or "" end
	return nil
end
local function clip(value, limit)
	if type(value) ~= "string" then return nil end
	return value:sub(1, limit)
end
function app.syncNow(own)
	if sync.url == "" or syncing then return end
	syncing = true
	local sent = own and call("PUT", "/sessions/" .. app.player.UserId .. ".json", app.Http:JSONEncode(own))
	local body = call("GET", "/sessions.json")
	local ok, data = pcall(app.Http.JSONDecode, app.Http, body or "")
	if ok and type(data) == "table" then
		local out = {}
		for key, s in pairs(data) do
			if type(s) == "table" and type(s.at) == "number" then
				out[#out + 1] = {
					id = tostring(key), user = clip(s.user, 40), game = clip(s.game, 60), profile = clip(s.profile, 40) or "", status = clip(s.status, 20),
					runtime = tonumber(s.runtime), wave = tonumber(s.wave), win = tonumber(s.win), lose = tonumber(s.lose), errors = tonumber(s.errors), error = clip(s.error, 80),
					at = s.at, online = os.time() - s.at < 40, remote = true,
				}
			end
		end
		remote = out
	end
	app.syncStatus = (sent and body) and "OK" or app.L("lỗi kết nối", "connection failed")
	syncing = false
end

local function heartbeat()
	if not isfolder("QQ-Hub") then makefolder("QQ-Hub") end
	if not isfolder(DIR) then makefolder(DIR) end
	local own = {
		user = app.player.Name, game = app.gameName, profile = book.current, strategy = app.strategyName(),
		status = app.auto.state, runtime = math.floor(os.clock() - app.began), wave = app.wave(),
		win = app.stats.win, lose = app.stats.lose, errors = app.errorCount, error = app.lastError, at = os.time(),
	}
	app.store(DIR .. "/" .. app.player.UserId .. ".json", own)
	return own
end
function app.sessionList()
	local out = {}
	local ok, files = pcall(listfiles, DIR)
	if ok then
		for _, file in ipairs(files) do
			local data = app.load(file)
			if data and data.at then
				data.file, data.online = file, os.time() - data.at < 30
				table.insert(out, data)
			end
		end
	end
	local seen = {}
	for _, item in ipairs(out) do seen[tostring(item.user)] = true end
	for _, item in ipairs(remote) do
		if not seen[tostring(item.user)] then table.insert(out, item) end
	end
	table.sort(out, function(a, b) return tostring(a.user) < tostring(b.user) end)
	return out
end
task.spawn(function()
	while task.wait(5) do
		local ok, own = pcall(heartbeat)
		app.safe("sync", app.syncNow, ok and own or nil)
	end
end)

app.builders.Sessions = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("sessions", L("🗂️ Phiên & Profile", "🗂️ Sessions & Profiles"), L("Hiện các phiên QQ Hub trên máy này; thêm Firebase của bạn để thấy máy khác. Không tự đăng nhập tài khoản.", "Sessions on this device; add your Firebase for other devices. No login automation."))
	local selected = 1
	local left = ui.card(p, 266, 90, 620, 794, "PROFILES")
	local name = ui.input(left, L("Tên profile", "Profile name"), 16, 62, 588, 48)
	local list = ui.list(left, 16, 122, 588, 370)
	local json = ui.input(left, L("JSON Import / Export", "Import / export JSON"), 16, 630, 588, 90)
	json.MultiLine, json.TextWrapped, json.TextSize = true, true, 12
	local function render()
		ui.clear(list)
		for i, item in ipairs(book.list) do
			local b = ui.button(list, ("  %s%s\n  %s · %s · %s"):format(item.name == book.current and "✔ " or "", item.name, item.game or "?", item.strategy or "—", item.saved or ""), 0, 0, 576, 64, i == selected and C.primary or C.row)
			b.TextXAlignment, b.TextSize = Enum.TextXAlignment.Left, 16
			ui.on(b, function()
				selected = i
				render()
			end)
		end
		if #book.list == 0 then text(list, L("Chưa có profile.", "No profiles."), 0, 0, 576, 50, 18, C.secondary, ui.CENTER) end
	end
	local function done(ok, message)
		app.notify(ok and message or L("Không thực hiện được", "Failed"), ok and "success" or "warn")
		render()
	end
	ui.action(left, "➕ Create", 16, 502, 190, 52, function()
		local ok = app.createProfile(name.Text)
		selected, name.Text = #book.list, ""
		done(ok, L("Đã tạo", "Created"))
	end)
	ui.action(left, "💾 Save", 215, 502, 190, 52, function() done(app.saveProfile(selected), L("Đã lưu", "Saved")) end)
	ui.action(left, "📂 Load", 414, 502, 190, 52, function()
		local ok = app.loadProfile(selected)
		if ok then app.buildUI("sessions") end
		done(ok, L("Đã tải", "Loaded"))
	end)
	ui.action(left, "✏️ Rename", 16, 566, 290, 52, function()
		local item = book.list[selected]
		if not item or name.Text == "" then return done(false) end
		if book.current == item.name then book.current = name.Text end
		item.name, name.Text = name.Text, ""
		done(keep(), L("Đã đổi tên", "Renamed"))
	end, C.row)
	ui.action(left, "🗑 Delete", 314, 566, 290, 52, function()
		if not book.list[selected] then return done(false) end
		table.remove(book.list, selected)
		selected = 1
		done(keep(), L("Đã xóa", "Deleted"))
	end, C.row)
	ui.action(left, "📤 Export", 16, 732, 290, 46, function()
		if not book.list[selected] then return done(false) end
		json.Text = app.Http:JSONEncode(book.list[selected])
		pcall(setclipboard, json.Text)
		done(true, L("Đã xuất", "Exported"))
	end, C.row)
	ui.action(left, "📥 Import", 314, 732, 290, 46, function()
		local ok, data = pcall(app.Http.JSONDecode, app.Http, json.Text)
		if not ok or type(data) ~= "table" or type(data.name) ~= "string" or type(data.settings) ~= "table" then return done(false) end
		table.insert(book.list, data)
		done(keep(), L("Đã nhập", "Imported"))
	end, C.row)

	local summary = ui.card(p, 900, 90, 762, 110)
	local total = text(summary, "", 20, 0, 720, 110, 22, C.accent, ui.CENTER)
	local right = ui.card(p, 900, 214, 762, 670, "SESSION LIST")
	local sessions = ui.list(right, 16, 62, 730, 478)
	local url = ui.input(right, L("Link Firebase Realtime Database (để trống = tắt)", "Firebase Realtime Database URL (empty = off)"), 16, 550, 570, 48)
	url.Text, url.TextSize = app.syncUrl(), 14
	ui.action(right, L("🔗 Lưu link", "🔗 Save URL"), 598, 550, 148, 48, function()
		done(app.setSync(url.Text), L("Đã lưu link đồng bộ", "Sync URL saved"))
	end)
	ui.live("sessions", function()
		pcall(heartbeat)
		local all = app.sessionList()
		ui.clear(sessions)
		local online, wins, errors = 0, 0, 0
		for _, s in ipairs(all) do
			if s.online then online += 1 end
			wins += s.win or 0
			errors += s.errors or 0
			local row = ui.box(sessions, 0, 0, 718, 92, C.row, 12, 3)
			text(row, (s.online and "🟢 " or "⚪ ") .. tostring(s.user) .. "  •  " .. tostring(s.profile ~= "" and s.profile or "—"), 14, 6, 690, 26, 18)
			text(row, tostring(s.game) .. "  •  " .. tostring(s.status) .. "  •  wave " .. tostring(s.wave or "?") .. "  •  " .. math.floor((s.runtime or 0) / 60) .. L(" phút", " min"), 14, 34, 690, 24, 15, C.secondary)
			text(row, "W/L " .. (s.win or 0) .. "/" .. (s.lose or 0) .. "  •  " .. L("lỗi: ", "errors: ") .. (s.errors or 0) .. (s.remote and L("  •  máy khác", "  •  other device") or "") .. (s.error and ("  " .. s.error:sub(1, 60)) or ""), 14, 60, 690, 24, 14, (s.errors or 0) > 0 and C.red or C.accent)
		end
		if #all == 0 then text(sessions, L("Executor không đọc được thư mục phiên hoặc chưa có dữ liệu.", "No session data (listfiles unavailable?)."), 0, 0, 718, 60, 17, C.secondary, ui.CENTER) end
		total.Text = L("Phiên online: ", "Online: ") .. online .. "/" .. #all .. "     " .. L("Thắng: ", "Wins: ") .. wins .. "     " .. L("Lỗi: ", "Errors: ") .. errors .. (app.syncStatus ~= "" and ("     Sync: " .. app.syncStatus) or "")
	end)
	ui.action(right, L("🧹 Xóa phiên offline", "🧹 Remove offline"), 16, 610, 360, 46, function()
		for _, s in ipairs(app.sessionList()) do
			if not s.online and s.file then pcall(delfile, s.file) end
		end
		app.notify(L("Đã dọn", "Cleaned"), "success")
	end, C.row)
	ui.action(right, L("💾 Lưu cho game này", "💾 Save for this game"), 386, 610, 360, 46, function()
		done(app.saveGameProfile(), L("Đã lưu cho game này", "Saved for this game"))
	end, C.row)
	render()
end
