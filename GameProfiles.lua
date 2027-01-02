local cfg = app.cfg
local FILE = "qqhub_game_" .. game.GameId .. ".json"
local KEYS = { "replay", "nextStage", "lobby", "skip", "gfx", "noEffects", "lowTexture", "delay", "waveSync", "speed", "retryFor", "stallMinutes", "actionLimit" }
function app.saveGameProfile()
	local data = { name = app.gameName, settings = {} }
	for _, key in ipairs(KEYS) do data.settings[key] = cfg[key] end
	return app.store(FILE, data)
end
function app.loadGameProfile()
	local data = app.load(FILE)
	if not data or type(data.settings) ~= "table" then return false end
	for _, key in ipairs(KEYS) do
		local value = data.settings[key]
		if type(value) == type(app.defaults[key]) then cfg[key] = value end
	end
	app.save()
	return true
end
app.loadGameProfile()
