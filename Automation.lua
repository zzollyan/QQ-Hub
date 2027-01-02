local cfg = app.cfg
local auto = { state = "idle", since = os.clock(), runtime = 0, fails = 0, actions = {}, wave = nil, waveAt = os.clock(), busy = false, holdUntil = 0 }
app.auto = auto

local function enter(state)
	if auto.state == state then return end
	app.log("INFO", "state " .. auto.state .. " -> " .. state)
	auto.state, auto.since = state, os.clock()
end

function auto.allow(cost)
	local now = os.clock()
	for i = #auto.actions, 1, -1 do
		if now - auto.actions[i] > 60 then table.remove(auto.actions, i) end
	end
	if #auto.actions + (cost or 1) > cfg.actionLimit then return false end
	for _ = 1, cost or 1 do table.insert(auto.actions, now) end
	return true
end

function auto.start(mode)
	if cfg.paused then return auto.resume() end
	mode = mode or (cfg.autoMode == 1 and "smart" or "macro")
	if mode == "smart" and #app.smart.data.place == 0 then
		app.notify(app.L("Hãy dạy thao tác đặt unit trước", "Teach unit placement first"), "warn")
		return false
	end
	if mode == "macro" and not (app.current() and #app.current().steps > 0) then
		app.notify(app.L("Chưa có macro đã ghi", "No recorded macro"), "warn")
		return false
	end
	auto.fails, auto.runtime = 0, 0
	app.resetSmart()
	app.set("smart", mode == "smart")
	app.set("play", mode == "macro")
	app.set("replay", true)
	app.set("start", true)
	enter("starting")
	if mode == "macro" then app.playCurrent() end
	return true
end
function auto.pause()
	if auto.state == "idle" then return false end
	app.set("paused", true)
	app.state.paused = true
	enter("paused")
	return true
end
function auto.resume()
	if not cfg.paused then return false end
	app.set("paused", false)
	app.state.paused = false
	enter("starting")
	return true
end
function auto.stop(reason)
	enter("stopping")
	app.set("smart", false)
	app.set("buff", false)
	app.set("play", false)
	app.set("paused", false)
	app.stopPlayback()
	if reason then app.log("WARN", "stop: " .. reason) end
	enter("idle")
	return true
end
function auto.restart()
	local mode = cfg.play and "macro" or "smart"
	auto.stop()
	return auto.start(mode)
end

local function active()
	return cfg.smart or cfg.play or cfg.buff
end

local function tick()
	if cfg.paused then
		enter("paused")
		return
	end
	if not active() then
		if auto.state ~= "idle" and auto.state ~= "error" then enter("idle") end
		return
	end
	if app.state.learn or app.state.recording or os.clock() < auto.holdUntil then return end
	auto.runtime += 0.8
	local wave = app.wave()
	if wave ~= auto.wave then
		auto.wave, auto.waveAt = wave, os.clock()
	end
	enter(wave and "match" or "lobby")
	if wave and os.clock() - auto.waveAt > cfg.stallMinutes * 60 then
		auto.waveAt = os.clock()
		app.log("WARN", app.L("Wave không đổi quá lâu, đặt lại bộ đếm", "Wave stalled, counters reset"))
		app.resetSmart()
	end
	if cfg.smart then app.smartStep() end
	if cfg.buff then app.buffStep() end
end

function auto.cycle()
	if auto.busy then return end
	auto.busy = true
	local ok, err = pcall(tick)
	auto.busy = false
	if ok then
		auto.fails = 0
		return
	end
	auto.fails += 1
	app.log("ERROR", "automation: " .. tostring(err))
	if auto.fails >= 8 then
		auto.stop("too many errors")
		enter("error")
		app.notify(app.L("Đã dừng tự động vì lỗi liên tục, xem Nhật ký", "Automation stopped after repeated errors"), "error")
	elseif auto.fails >= 3 then
		enter("recovering")
		app.resetSmart()
		auto.holdUntil = os.clock() + 5
	end
end

task.spawn(function()
	while task.wait(0.8) do
		auto.cycle()
	end
end)
