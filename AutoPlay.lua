local cfg = app.cfg
local encode, decode, find = app.encode, app.decode, app.find
local FILE_AUTO = "qqhub_auto_" .. game.GameId .. ".json"
local T = app.load(FILE_AUTO) or {}
T.place = T.place or {}
T.buffs = T.buffs or {}
app.smart = { data = T, placed = 0, upgraded = 0, abilities = 0 }
local function keep() app.store(FILE_AUTO, T) end

local function encodeLearn(v, depth)
	if typeof(v) == "Instance" and v:IsA("Model") and v:IsDescendantOf(workspace) then
		local e = encode(v, 0)
		e.unit = true
		return e
	elseif typeof(v) == "table" and depth < 6 then
		local list = {}
		for k, x in pairs(v) do table.insert(list, { encode(k, 1), encodeLearn(x, depth + 1) }) end
		return { t = "t", l = list }
	end
	return encode(v, depth)
end
local function search(node, match)
	if type(node) ~= "table" then return end
	if match(node) then return node end
	if node.t == "t" then
		for _, pair in ipairs(node.l) do
			local found = search(pair[2], match)
			if found then return found end
		end
	end
end
local function find1(template, match)
	for i = 1, template.n do
		local found = search(template.a[i], match)
		if found then return found end
	end
end
local function isPosition(node)
	return (node.t == "cf" or node.t == "v") and math.abs(node.c[1]) + math.abs(node.c[2]) + math.abs(node.c[3]) > 5
end
local function isUnit(node)
	return node.t == "u" or node.unit == true
end

local function send(template, position, unit)
	local spot = position and find1(template, isPosition)
	local function build(node)
		if type(node) ~= "table" then return node end
		if node == spot then
			if node.t == "v" then return position end
			local original = CFrame.new(table.unpack(node.c))
			return original - original.Position + position
		end
		if unit and node.t == "u" then return unit.Name end
		if unit and node.unit then return unit end
		if node.t == "t" then
			local out = {}
			for _, pair in ipairs(node.l) do out[build(pair[1])] = build(pair[2]) end
			return out
		end
		return decode(node)
	end
	task.spawn(function()
		pcall(function()
			local remote = decode(template.r)
			local args = {}
			for i = 1, template.n do args[i] = build(template.a[i]) end
			if remote.ClassName == "RemoteFunction" then
				remote:InvokeServer(table.unpack(args, 1, template.n))
			else
				remote:FireServer(table.unpack(args, 1, template.n))
			end
		end)
	end)
end

local function units()
	local template = T.upgrade or T.sell or T.ability
	local node = template and find1(template, isUnit)
	if not node then return end
	local path = table.clone(node.p)
	if node.unit then table.remove(path) end
	local parent = find({ p = path })
	if not parent then return {} end
	local list = {}
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA("Model") then table.insert(list, child) end
	end
	return list
end


local offsets = { { 0, 0 } }
for ring = 1, 6 do
	for x = -ring, ring do
		for z = -ring, ring do
			if math.max(math.abs(x), math.abs(z)) == ring then table.insert(offsets, { x, z }) end
		end
	end
end

local attempts, turn, upgradeTurn, abilityAt, buffAt, buffIndex = 0, 0, 0, 0, 0, 0
local abilityTurn, lastHp, alarm = 0, nil, 0
function app.resetSmart()
	attempts, turn, upgradeTurn, buffIndex = 0, 0, 0, 0
	app.smart.placed, app.smart.upgraded, app.smart.abilities = 0, 0, 0
end

function app.learnAction(kind, done)
	app.learn(function(remote, args)
		local template = { r = encode(remote, 0), n = args.n, a = {} }
		for i = 1, args.n do template.a[i] = encodeLearn(args[i], 0) end
		if kind == "place" then
			if not find1(template, isPosition) then return false end
			table.insert(T.place, template)
		else
			local unit = find1(template, isUnit)
			if not unit then return false end
			if kind == "buff" then
				table.insert(T.buffs, template)
			else
				T[kind] = template
			end
		end
		keep()
		if done then task.defer(done) end
		return true
	end)
end
local WIZARD = {
	{ "place", "Bước 1/3: đặt 1 unit", "Step 1/3: place one unit" },
	{ "upgrade", "Bước 2/3: nâng cấp unit đó", "Step 2/3: upgrade that unit" },
	{ "ability", "Bước 3/3: dùng 1 kỹ năng (bỏ qua nếu không có)", "Step 3/3: use one ability (optional)" },
}
function app.teachWizard(index)
	index = index or 1
	local step = WIZARD[index]
	if not step then
		app.notify(app.L("Đã dạy xong, bấm Start được rồi", "Teaching done, press Start"), "success")
		return
	end
	app.learnAction(step[1], function()
		task.delay(2, app.teachWizard, index + 1)
	end)
	if app.state.learn then app.notify(app.L(step[2], step[3]), "warn") end
end
function app.clearLearned()
	table.clear(T)
	T.place, T.buffs = {}, {}
	keep()
	app.resetSmart()
end

function app.saveLearned() keep() end
function app.unitLabel(template, i)
	local name
	for k = 1, template.n do
		if type(template.a[k]) == "string" then name = template.a[k] break end
	end
	return "#" .. i .. "  " .. (name or "Unit")
end

local function lostStreak()
	local matches = app.matches or {}
	return matches[1] and matches[2] and matches[1].r == "lose" and matches[2].r == "lose" and matches[1].s == matches[2].s and matches[1].s
end

local function abilities(list)
	if cfg.abilityMode == 2 then
		abilityTurn += 1
		send(T.ability, nil, list[(abilityTurn - 1) % #list + 1])
	elseif cfg.abilityMode == 3 then
		send(T.ability, nil, list[1])
	else
		for _, unit in ipairs(list) do send(T.ability, nil, unit) end
	end
	app.smart.abilities += 1
end

local function step()
	local list = units()
	local wave = app.wave()
	if cfg.autoSell and cfg.sellWave > 0 and T.sell and wave and wave >= cfg.sellWave then
		for _, unit in ipairs(list or {}) do send(T.sell, nil, unit) end
		return
	end
	turn += 1
	local enabled = {}
	for _, template in ipairs(T.place) do
		if not template.off then table.insert(enabled, template) end
	end
	local limit = cfg.maxUnits * #enabled
	local canPlace = cfg.place and #enabled > 0 and (not list or #list < limit)
	local canUpgrade = cfg.upgrade and T.upgrade and list and #list > 0

	local focus, preferPlace = cfg.focus, turn % 2 == 1
	local strategy = focus and "focus" or "spread"
	if cfg.adaptive then
		if lostStreak() == "spread" then focus = true elseif lostStreak() == "focus" then focus = false end
		strategy = focus and "focus" or "spread"
		if wave then preferPlace = wave < cfg.lateWave and turn % 4 ~= 0 or turn % 4 == 0 end
		local hp = app.read("hp")
		if hp and lastHp and hp < lastHp then
			alarm = os.clock() + 8
		end
		lastHp = hp or lastHp
		if os.clock() < alarm then
			preferPlace = true
			abilityAt = math.min(abilityAt, os.clock() - cfg.abilityEvery)
		end
		end
	local money = app.read("money")
	if money and money <= cfg.moneyReserve then canPlace, canUpgrade = false, false end
	app.strategy = strategy
	app.smart.phase = os.clock() < alarm and "defend" or (wave and wave >= cfg.lateWave) and "late" or "early"

	if (canPlace or canUpgrade) and not app.auto.allow(1) then
		app.smart.limited = true
	elseif canPlace and (preferPlace or not canUpgrade) then
		local slot = list and attempts or attempts % limit
		local index = cfg.placeOrder == 1 and slot % #enabled + 1 or (slot // cfg.maxUnits) % #enabled + 1
		local template = enabled[index]
		local origin = find1(template, isPosition).c
		local ring = cfg.placeOrder == 1 and slot // #enabled or slot
		local offset = offsets[ring % #offsets + 1]
		send(template, Vector3.new(origin[1] + offset[1] * cfg.spacing, origin[2], origin[3] + offset[2] * cfg.spacing))
		attempts += 1
		app.smart.placed += 1
	elseif canUpgrade then
		upgradeTurn += 1
		local index = focus and (upgradeTurn - 1) // 6 or upgradeTurn - 1
		send(T.upgrade, nil, list[index % #list + 1])
		app.smart.upgraded += 1
	end
	if cfg.ability and T.ability and list and #list > 0 and (cfg.abilityWave == 0 or (wave or 0) >= cfg.abilityWave) and os.clock() - abilityAt >= cfg.abilityEvery then
		abilityAt = os.clock()
		abilities(list)
	end
end

function app.presetBuff()
	local count = #T.buffs
	if count < 2 then
		app.notify(app.L("Hãy học ít nhất 2 unit buff (nên 4)", "Teach at least 2 buff units (4 is best)"))
		return
	end
	app.set("buffEvery", math.floor(60 / math.min(count, 5)))
	app.set("buff", true)
	app.notify(app.L("Preset AA: buff mỗi ", "AA preset: buff every ") .. app.cfg.buffEvery .. "s")
end
function app.buffLeft()
	return #T.buffs > 0 and math.max(0, math.ceil(app.cfg.buffEvery - (os.clock() - buffAt))) or nil
end

local function buffStep()
	if #T.buffs == 0 or os.clock() - buffAt < cfg.buffEvery then return end
	buffAt = os.clock()
	buffIndex = buffIndex % #T.buffs + 1
	local template = T.buffs[buffIndex]
	local node = find1(template, isUnit)
	local unit
	if node.x then
		local path = table.clone(node.p)
		if node.unit then table.remove(path) end
		local parent = find({ p = path })
		local target = Vector3.new(table.unpack(node.x))
		for _, child in ipairs(parent and parent:GetChildren() or {}) do
			local p = child:IsA("Model") and app.positionOf(child)
			if p and (Vector3.new(table.unpack(p)) - target).Magnitude < 4 then unit = child break end
		end
	end
	if unit then
		send(template, nil, unit)
		app.smart.abilities += 1
	end
end

app.smartStep = step
app.buffStep = buffStep
function app.setLearned(data)
	table.clear(T)
	for k, v in pairs(data) do T[k] = v end
	T.place, T.buffs = T.place or {}, T.buffs or {}
	keep()
	app.resetSmart()
end

local function winRate()
	local win, total = 0, #(app.matches or {})
	for _, match in ipairs(app.matches or {}) do
		if match.r == "win" then win += 1 end
	end
	local L = app.L
	if total == 0 then return L("Tỉ lệ thắng: chưa có dữ liệu", "Win rate: no data") end
	return L("Tỉ lệ thắng: ", "Win rate: ") .. math.floor(win / total * 100 + 0.5) .. "% (" .. win .. "/" .. total .. L(" trận)", " matches)")
end

local STATES = { idle = "Idle", starting = "Starting", lobby = "Lobby", match = "Match", paused = "Paused", stopping = "Stopping", recovering = "Recovering", error = "Error" }

app.builders.AutoPlay = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local auto = app.auto
	local p = ui.page("autoplay", "🤖 Auto Play", L("Automation Engine: một bộ điều khiển duy nhất, có giới hạn và tự phục hồi.", "One controller with limits and recovery."))
	local function block(x, y, w, h, title)
		local card = ui.card(p, x, y, w, h, title)
		local body = text(card, "", 18, 60, w - 36, h - 70, 17)
		body.TextYAlignment = Enum.TextYAlignment.Top
		return card, body
	end
	local _, status = block(266, 90, 456, 390, "AUTOMATION STATUS")
	local perf, monitor = block(266, 492, 456, 392, "PERFORMANCE MONITOR")
	ui.cycle(perf, 16, 270, 424, L("Giới hạn lệnh / phút", "Actions per minute"), "actionLimit", { 30, 60, 90, 150, 300 })
	ui.cycle(perf, 16, 330, 424, L("Cảnh báo kẹt wave (phút)", "Stall timeout (min)"), "stallMinutes", { 3, 5, 10, 20, 30 })
	monitor.Size = UDim2.fromOffset(420, 150)
	ui.action(perf, L("🧭 Dạy nhanh từng bước", "🧭 Guided teaching"), 16, 214, 424, 48, function() app.teachWizard() end)

	local control = ui.card(p, 736, 90, 456, 250, "AUTOMATION CONTROLLER")
	ui.cycle(control, 16, 62, 424, L("Chế độ", "Mode"), "autoMode", { 1, 2 }, { "Smart Auto Play", "Macro" })
	ui.action(control, "▶ Start", 16, 124, 138, 52, function()
		if auto.start() then app.notify(L("Đã bắt đầu", "Started"), "success") end
	end)
	ui.action(control, "⏸ Pause", 159, 124, 138, 52, function() if auto.pause() then app.notify(L("Tạm dừng", "Paused")) end end, C.row)
	ui.action(control, "⏯ Resume", 302, 124, 138, 52, function() if auto.resume() then app.notify(L("Tiếp tục", "Resumed"), "success") end end, C.row)
	ui.action(control, "⏹ Stop", 16, 184, 209, 52, function() auto.stop() app.notify(L("Đã dừng", "Stopped")) end, Color3.fromHex("B02A55"))
	ui.action(control, "↻ Restart", 231, 184, 209, 52, function() if auto.restart() then app.notify(L("Đã khởi động lại", "Restarted"), "success") end end, C.row)

	local unit = ui.card(p, 736, 352, 456, 532, "UNIT MANAGEMENT")
	local function learner(parent, x, y, w, kind, caption)
		return ui.action(parent, caption, x, y, w, 48, function() app.learnAction(kind) end, C.row)
	end
	learner(unit, 16, 60, 424, "place", L("📍 Dạy: Đặt unit", "📍 Teach: place"))
	learner(unit, 16, 116, 424, "upgrade", L("⬆️ Dạy: Nâng cấp", "⬆️ Teach: upgrade"))
	learner(unit, 16, 172, 424, "sell", L("💰 Dạy: Bán", "💰 Teach: sell"))
	ui.action(unit, "🎯 Unit Priority / Selection", 16, 228, 424, 48, function() app.show("gameplay") end, C.row)
	ui.cycle(unit, 16, 284, 424, L("Giữ lại tiền tối thiểu", "Money reserve"), "moneyReserve", { 0, 100, 500, 1000, 5000 })
	ui.action(unit, L("💵 Chọn ô tiền", "💵 Pick money"), 16, 344, 208, 48, function() app.pickLabel("money") end, C.row)
	ui.action(unit, L("❤️ Chọn ô máu", "❤️ Pick HP"), 232, 344, 208, 48, function() app.pickLabel("hp") end, C.row)
	ui.action(unit, L("🔢 Chọn ô wave", "🔢 Pick wave"), 16, 400, 208, 48, app.pickWave, C.row)
	ui.action(unit, L("🗑 Xóa đã dạy", "🗑 Clear taught"), 232, 400, 208, 48, app.clearLearned, C.row)
	ui.action(unit, "🧠 Strategy Manager", 16, 460, 424, 56, function() app.show("strategy") end)

	local a = ui.card(p, 1206, 90, 456, 450, "ABILITY / BUFF")
	ui.toggle(a, 16, 58, 208, "Ability", "ability")
	ui.toggle(a, 232, 58, 208, "Buff", "buff")
	learner(a, 16, 118, 208, "ability", L("✨ Dạy ability", "✨ Teach ability"))
	learner(a, 232, 118, 208, "buff", L("💥 Dạy buff", "💥 Teach buff"))
	ui.cycle(a, 16, 176, 424, L("Ability mỗi (giây)", "Ability every (s)"), "abilityEvery", { 1, 3, 5, 8, 12, 20, 30, 60 })
	ui.cycle(a, 16, 236, 424, L("Ability dùng cho", "Ability targets"), "abilityMode", { 1, 2, 3 }, { L("tất cả", "all"), L("luân phiên", "rotate"), L("unit đầu", "first") })
	ui.cycle(a, 16, 296, 424, L("Buff mỗi (giây)", "Buff every (s)"), "buffEvery", { 3, 5, 8, 10, 12, 15, 20, 30 })
	ui.action(a, L("⚔️ Preset Anime Adventures (hồi 60s)", "⚔️ Anime Adventures preset"), 16, 356, 424, 48, app.presetBuff, C.row)
	ui.toggle(a, 16, 410, 424, L("Chiến thuật thích ứng", "Adaptive strategy"), "adaptive")
	a.Size = UDim2.fromOffset(456, 474)

	local match = ui.card(p, 1206, 576, 456, 308, "MATCH MANAGEMENT")
	ui.toggle(match, 16, 56, 208, "Retry", "replay")
	ui.toggle(match, 232, 56, 208, "Next", "nextStage")
	ui.toggle(match, 16, 114, 208, "Start", "start")
	ui.toggle(match, 232, 114, 208, "Skip", "skip")
	ui.toggle(match, 16, 172, 208, L("Về sảnh", "Lobby"), "lobby")
	ui.toggle(match, 232, 172, 208, L("Nút riêng", "Custom"), "clicker")
	ui.action(match, L("➕ Chọn nút", "➕ Pick button"), 16, 236, 208, 48, app.pickButton, C.row)
	ui.action(match, L("🗂️ Phiên", "🗂️ Sessions"), 232, 236, 208, 48, function() app.show("sessions") end, C.row)

	ui.live("autoplay", function()
		local entry = app.lastJoin
		status.Text = table.concat({
			"Engine: " .. (STATES[auto.state] or auto.state),
			"Game: " .. app.gameName,
			"Map: " .. (entry and entry.name or "—"),
			"Wave: " .. tostring(app.wave() or "?"),
			"Session: " .. ("%02d:%02d"):format(math.floor(auto.runtime) // 60, math.floor(auto.runtime) % 60),
			"Strategy: " .. app.strategyName() .. (cfg.smart and app.smart.phase and (" · " .. app.smart.phase) or ""),
			"Error: " .. (app.lastError and app.lastError:sub(1, 70) or L("không", "none")),
			winRate(),
		}, "\n\n")
		local memory = "?"
		pcall(function() memory = math.floor(game:GetService("Stats"):GetTotalMemoryUsageMb()) .. " MB" end)
		monitor.Text = table.concat({
			"Runtime: " .. math.floor((os.clock() - app.began) / 60) .. L(" phút", " min"),
			"FPS: " .. tostring(app.fps or "?") .. "     Memory: " .. memory,
			"Errors: " .. app.errorCount,
			L("Lệnh trong 60s: ", "Actions in 60s: ") .. #auto.actions .. "/" .. cfg.actionLimit,
			L("Đặt / Nâng / Ability: ", "Place / Upgrade / Ability: ") .. app.smart.placed .. " / " .. app.smart.upgraded .. " / " .. app.smart.abilities,
			L("Đã dạy: ", "Taught: ") .. #app.smart.data.place .. " place · " .. (app.smart.data.upgrade and "✔" or "✖") .. " upgrade · " .. #app.smart.data.buffs .. " buff",
		}, "\n")
	end)
end
