local app = {}
if shared.QQHub then return end
shared.QQHub = true
if not game:IsLoaded() then game.Loaded:Wait() end

app.VERSION = "v1.0.0"
app.BASE_URL = "https://raw.githubusercontent.com/zzollyan/QQ-Hub/main/"
app.Players = game:GetService("Players")
app.UIS = game:GetService("UserInputService")
app.Http = game:GetService("HttpService")
app.Tween = game:GetService("TweenService")
app.RunService = game:GetService("RunService")
app.Lighting = game:GetService("Lighting")
app.GuiService = game:GetService("GuiService")
app.Teleport = game:GetService("TeleportService")
app.player = app.Players.LocalPlayer

function app.load(file)
	local ok, data = pcall(function()
		if isfile(file) then return app.Http:JSONDecode(readfile(file)) end
	end)
	return ok and data or nil
end
function app.store(file, data)
	return (pcall(function() writefile(file, app.Http:JSONEncode(data)) end))
end

local AUTOMATION = { "replay", "nextStage", "lobby", "start", "skip", "claim", "clicker", "repeatClick", "virtual", "smart", "buff", "ability", "autoSell", "place", "upgrade", "play", "kaitun", "hideRewards" }
app.defaults = {
	lang = "vi", boost = false, noEffects = false, black = false, cap = true, afk = true, rejoin = true, auto = true, esp = false,
	notify = true, sound = false, anim = true, uiScale = 100,
	loop = false, speed = 1, repeats = 1, gap = 15, delay = 8, retryFor = 60, waveSync = false,
	focus = false, maxUnits = 4, spacing = 4, sellWave = 0, abilityEvery = 8, buffEvery = 10, placeOrder = 1,
	every = 5, kaitunJoin = 1, kaitunMode = 1, summonCount = 10, summonDelay = 2,
}
for _, key in ipairs(AUTOMATION) do app.defaults[key] = false end
app.defaults.place, app.defaults.upgrade, app.defaults.ability = true, true, true

app.FILE = "qqhub_config.json"
app.cfg = {}
for k, v in pairs(app.defaults) do app.cfg[k] = v end
local saved = app.load(app.FILE) or {}
for k, v in pairs(saved) do app.cfg[k] = v end
if saved.schema ~= 10 then
	for _, key in ipairs(AUTOMATION) do app.cfg[key] = app.defaults[key] end
	app.cfg.lang, app.cfg.schema = "vi", 10
end
function app.save() return app.store(app.FILE, app.cfg) end
app.save()

function app.L(vi, en)
	return app.cfg.lang == "en" and en or vi
end
function app.set(key, value)
	app.cfg[key] = value
	app.save()
	if app.onSet then app.onSet(key, value) end
end
app.notify = function() end

local queueTp = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
local queued = false
app.player.OnTeleport:Connect(function(state)
	if state == Enum.TeleportState.Failed then queued = false return end
	if queued or not app.cfg.auto or not queueTp then return end
	queued = true
	queueTp('loadstring(game:HttpGet("' .. app.BASE_URL .. 'QQHub.lua"))()')
end)

app.player.Idled:Connect(function()
	if not app.cfg.afk then return end
	local vu = game:GetService("VirtualUser")
	vu:CaptureController()
	vu:ClickButton2(Vector2.new())
end)

local rejoining = false
app.GuiService.ErrorMessageChanged:Connect(function(message)
	if message == "" or rejoining or not app.cfg.rejoin then return end
	rejoining = true
	for _ = 1, 5 do
		task.wait(10)
		if not app.cfg.rejoin then break end
		pcall(function() app.Teleport:Teleport(game.PlaceId, app.player) end)
	end
	rejoining = false
end)

;(function()
local RunService, Lighting, Players, player = app.RunService, app.Lighting, app.Players, app.player
local terrain = workspace.Terrain
local folder = Instance.new("Folder")
folder.Name = "QQDummy"
folder.Parent = workspace
local seen = setmetatable({}, { __mode = "k" })

local function colorOf(o, model)
	if not model then return o.Color end
	local plr = Players:GetPlayerFromCharacter(model)
	if not plr then return Color3.fromRGB(255, 170, 0) end
	return plr.Team and plr.TeamColor.Color or Color3.fromRGB(255, 60, 60)
end

local function dummy(o, model)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color, p.Transparency = o.Size, o.CFrame, colorOf(o, model), o.Transparency
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.Parent = o, p, p
	p.Parent = folder
	o.LocalTransparencyModifier = 1
	local conns = {}
	local function watch(prop, fn)
		table.insert(conns, o:GetPropertyChangedSignal(prop):Connect(fn))
	end
	watch("Transparency", function() p.Transparency = o.Transparency end)
	watch("Size", function() p.Size = o.Size end)
	watch("Color", function() p.Color = colorOf(o, model) end)
	table.insert(conns, o.AncestryChanged:Connect(function()
		if o:IsDescendantOf(workspace) then return end
		for _, c in ipairs(conns) do c:Disconnect() end
		p:Destroy()
		o.LocalTransparencyModifier = 0
		seen[o] = nil
	end))
end

local function characterOf(o)
	local a = o.Parent
	while a and a ~= workspace do
		if a:IsA("Model") and (a:FindFirstChildOfClass("Humanoid") or a:FindFirstChildOfClass("AnimationController")) then
			return a
		end
		a = a.Parent
	end
end

local function interactive(o)
	for _, x in ipairs({ o, o.Parent }) do
		if x:FindFirstChildWhichIsA("TouchTransmitter") or x:FindFirstChildWhichIsA("ClickDetector")
			or x:FindFirstChildWhichIsA("ProximityPrompt") then
			return true
		end
	end
	return false
end

local function isBlock(o)
	if o.ClassName == "Seat" or o.ClassName == "VehicleSeat" then return true end
	return (o.ClassName == "Part" or o.ClassName == "SpawnLocation") and o.Shape == Enum.PartType.Block
end

local function handle(o)
	if not o.Parent or seen[o] or o == folder or o:IsDescendantOf(folder) then return end
	local camera = workspace.CurrentCamera
	if camera and o:IsDescendantOf(camera) then return end
	if player.Character and o:IsDescendantOf(player.Character) then return end
	seen[o] = true
	if o:IsA("BasePart") and not o:IsA("Terrain") then
		o.Material = Enum.Material.SmoothPlastic
		o.Reflectance = 0
		o.CastShadow = false
		local shaped = not isBlock(o) or o:FindFirstChildWhichIsA("DataModelMesh") ~= nil
		if o:IsA("MeshPart") then o.TextureID = "" end
		local model = characterOf(o)
		if model then
			if o:FindFirstAncestorWhichIsA("Accessory") then
				o.LocalTransparencyModifier = 1
			else
				dummy(o, model)
			end
		elseif o.Transparency >= 1 then
			return
		elseif o.Anchored and not o.CanCollide and not interactive(o) then
			o.LocalTransparencyModifier = 1
		elseif shaped then
			dummy(o)
		end
	elseif o:IsA("DataModelMesh") or o:IsA("SurfaceAppearance") or o:IsA("Shirt") or o:IsA("Pants")
		or o:IsA("ShirtGraphic") or o:IsA("Atmosphere") or o:IsA("Clouds") or o:IsA("Sky") then
		o:Destroy()
	elseif o:IsA("Decal") then
		o.Transparency = 1
	elseif o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke")
		or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("PostEffect") or o:IsA("Light") then
		o.Enabled = false
	elseif o:IsA("Explosion") then
		o.Visible = false
	end
end

local queue, head, tail = {}, 1, 0
local function push(o)
	tail += 1
	queue[tail] = o
end

local boosted = false
local function startBoost()
	if boosted then return end
	boosted = true
	Lighting.GlobalShadows = false
	Lighting.FogEnd = 1e9
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(150, 150, 150)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
	pcall(function()
		terrain.WaterWaveSize = 0
		terrain.WaterWaveSpeed = 0
		terrain.WaterReflectance = 0
	end)
	pcall(function() terrain.Decoration = false end)
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	workspace.DescendantAdded:Connect(push)
	Lighting.DescendantAdded:Connect(push)
	for _, o in ipairs(Lighting:GetDescendants()) do push(o) end
	for _, o in ipairs(workspace:GetDescendants()) do push(o) end
end

app.frames = 0
RunService.Heartbeat:Connect(function()
	app.frames += 1
	local t = os.clock()
	while head <= tail and os.clock() - t < 0.003 do
		local o = queue[head]
		queue[head] = nil
		head += 1
		pcall(handle, o)
	end
end)


function app.enableBoost()
	app.set("boost", true)
	startBoost()
end
function app.toggleBoost()
	if app.cfg.boost then
		app.set("boost", false)
		app.notify(app.L("Đã tắt. Vào lại game để khôi phục đồ họa", "Off. Rejoin to restore graphics"))
	else
		app.enableBoost()
		app.notify(app.L("FPS Boost đã bật", "FPS Boost on"))
	end
end

local function isEffect(o)
	return o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles")
end
local muted, muteWatch = setmetatable({}, { __mode = "k" }), nil
function app.setEffects(off)
	if muteWatch then muteWatch:Disconnect() muteWatch = nil end
	local function mute(o)
		if isEffect(o) and o.Enabled then muted[o] = true o.Enabled = false end
	end
	if off then
		for _, o in ipairs(workspace:GetDescendants()) do mute(o) end
		muteWatch = workspace.DescendantAdded:Connect(mute)
	else
		for o in pairs(muted) do o.Enabled = true end
		table.clear(muted)
	end
end

local normalCap = 60
pcall(function() normalCap = getfpscap() end)
function app.applyScreen()
	local cfg = app.cfg
	if app.blackFrame then app.blackFrame.Visible = cfg.black end
	pcall(function() RunService:Set3dRenderingEnabled(not cfg.black) end)
	pcall(function() setfpscap((cfg.black and cfg.cap) and 15 or normalCap) end)
end
end)()

;(function()
local player = app.player
local spawned = {}
local function positionOf(i)
	if i:IsA("BasePart") or i:IsA("Model") then
		local p = i:GetPivot().Position
		return { p.X, p.Y, p.Z }
	end
end

local function encode(v, depth)
	local t = typeof(v)
	if t == "number" or t == "boolean" then return v end
	if t == "string" then
		local unit = spawned[v]
		if unit and unit.Parent then
			local path, cur = {}, unit.Parent
			while cur and cur ~= game do
				table.insert(path, 1, cur.Name)
				cur = cur.Parent
			end
			return { t = "u", p = path, x = positionOf(unit) }
		end
		if utf8.len(v) then return v end
		return { t = "s", c = { string.byte(v, 1, -1) } }
	end
	if t == "buffer" then
		return { t = "b", c = { string.byte(buffer.tostring(v), 1, -1) } }
	end
	if t == "Instance" then
		local path, cur = {}, v
		while cur and cur ~= game do
			table.insert(path, 1, cur.Name)
			cur = cur.Parent
		end
		if cur then return { t = "i", p = path, x = positionOf(v) } end
	elseif t == "Vector3" then
		return { t = "v", c = { v.X, v.Y, v.Z } }
	elseif t == "Vector2" then
		return { t = "v2", c = { v.X, v.Y } }
	elseif t == "CFrame" then
		return { t = "cf", c = { v:GetComponents() } }
	elseif t == "Color3" then
		return { t = "c", c = { v.R, v.G, v.B } }
	elseif t == "EnumItem" then
		return { t = "e", e = tostring(v.EnumType), n = v.Name }
	elseif t == "table" and depth < 6 then
		local list = {}
		for k, x in pairs(v) do
			table.insert(list, { encode(k, depth + 1), encode(x, depth + 1) })
		end
		return { t = "t", l = list }
	end
	return { t = "n" }
end

local function find(data)
	local cur = game
	for index, name in ipairs(data.p) do
		local found, best = nil, math.huge
		if index == #data.p and data.x then
			local target = Vector3.new(table.unpack(data.x))
			for _, child in ipairs(cur:GetChildren()) do
				local p = child.Name == name and positionOf(child)
				if p then
					local d = (Vector3.new(table.unpack(p)) - target).Magnitude
					if d < best then found, best = child, d end
				end
			end
		else
			found = cur:FindFirstChild(name)
		end
		if not found then return end
		cur = found
	end
	return cur
end

local function decode(v)
	if type(v) ~= "table" then return v end
	if v.t == "i" then
		local limit = os.clock() + 15
		repeat
			local found = find(v)
			if found then return found end
			task.wait(0.25)
		until os.clock() > limit
		error("missing")
	elseif v.t == "u" then
		local target = Vector3.new(table.unpack(v.x))
		local limit = os.clock() + 15
		repeat
			local parent = find({ p = v.p })
			local found, best = nil, 8
			for _, child in ipairs(parent and parent:GetChildren() or {}) do
				local p = child:IsA("Model") and positionOf(child)
				if p then
					local d = (Vector3.new(table.unpack(p)) - target).Magnitude
					if d < best then found, best = child, d end
				end
			end
			if found then return found.Name end
			task.wait(0.25)
		until os.clock() > limit
		error("missing unit")
	elseif v.t == "s" or v.t == "b" then
		local parts = {}
		for i, byte in ipairs(v.c) do parts[i] = string.char(byte) end
		local joined = table.concat(parts)
		if v.t == "b" then return buffer.fromstring(joined) end
		return joined
	elseif v.t == "v" then
		return Vector3.new(table.unpack(v.c))
	elseif v.t == "v2" then
		return Vector2.new(table.unpack(v.c))
	elseif v.t == "cf" then
		return CFrame.new(table.unpack(v.c))
	elseif v.t == "c" then
		return Color3.new(table.unpack(v.c))
	elseif v.t == "e" then
		return Enum[v.e][v.n]
	elseif v.t == "t" then
		local out = {}
		for _, pair in ipairs(v.l) do
			out[decode(pair[1])] = decode(pair[2])
		end
		return out
	end
	return nil
end


local state = { recording = false, playing = false, paused = false, status = "", learn = nil, hooked = false, token = 0, step = 0, total = 0, failed = 0 }
app.state = state
app.encode, app.decode, app.find, app.positionOf = encode, decode, find, positionOf

local recordStart, pausedAt, buffer_, appeared, watcher = 0, 0, {}, {}, nil
local rate, ignored = {}, {}

local function watchSpawns(on)
	if watcher then watcher:Disconnect() watcher = nil end
	if not on then return end
	table.clear(spawned)
	appeared = {}
	local function known(o)
		if o:IsA("Model") and #o.Name >= 6 and o.Name:find("%d") then spawned[o.Name] = o end
	end
	for _, o in ipairs(workspace:GetDescendants()) do known(o) end
	watcher = workspace.DescendantAdded:Connect(function(o)
		known(o)
		if o:IsA("Model") then table.insert(appeared, { os.clock(), o }) end
	end)
end

local function capture(remote, time, args)
	if state.learn then state.learn(remote, args) return end
	if not state.recording or state.paused or ignored[remote] then return end
	local r = rate[remote]
	if not r or time - r.at > 3 then r = { at = time, n = 0 } rate[remote] = r end
	r.n += 1
	if r.n > 12 then
		ignored[remote] = true
		for i = #buffer_, 1, -1 do
			if buffer_[i].remote == remote then table.remove(buffer_, i) end
		end
		return
	end
	local entry = { d = time - recordStart, r = encode(remote, 0), n = args.n, a = {} }
	for i = 1, args.n do entry.a[i] = encode(args[i], 0) end
	local wave = app.wave and app.wave()
	if wave then
		local first
		for _, item in ipairs(buffer_) do
			if item.entry.w == wave then first = item.entry break end
		end
		entry.w, entry.wd = wave, first and entry.d - first.d or 0
	end
	table.insert(buffer_, { entry = entry, remote = remote, time = time, name = remote.Name })
	state.total = #buffer_
end
local function watched(self)
	return (state.recording or state.learn ~= nil) and not checkcaller() and typeof(self) == "Instance"
end

if checkcaller then
	local wrap = newcclosure or function(f) return f end
	if hookmetamethod and getnamecallmethod then
		pcall(function()
			local old
			old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local method = getnamecallmethod()
				if (method == "FireServer" or method == "fireServer" or method == "InvokeServer" or method == "invokeServer") and watched(self) then
					local class = self.ClassName
					if class == "RemoteEvent" or class == "UnreliableRemoteEvent" or class == "RemoteFunction" then
						task.defer(capture, self, os.clock(), table.pack(...))
						if setnamecallmethod then setnamecallmethod(method) end
					end
				end
				return old(self, ...)
			end))
			state.hooked = true
		end)
	end
	if hookfunction then
		local done = {}
		for class, method in pairs({ RemoteEvent = "FireServer", UnreliableRemoteEvent = "FireServer", RemoteFunction = "InvokeServer" }) do
			pcall(function()
				local target = Instance.new(class)[method]
				if done[target] then return end
				done[target] = true
				local old
				old = hookfunction(target, wrap(function(self, ...)
					if watched(self) then
						task.defer(capture, self, os.clock(), table.pack(...))
					end
					return old(self, ...)
				end))
				state.hooked = true
			end)
		end
	end
end


local function positionIn(node)
	if type(node) ~= "table" then return end
	if (node.t == "cf" or node.t == "v") and math.abs(node.c[1]) + math.abs(node.c[2]) + math.abs(node.c[3]) > 5 then
		return { node.c[1], node.c[2], node.c[3] }
	elseif node.t == "t" then
		for _, pair in ipairs(node.l) do
			local p = positionIn(pair[2])
			if p then return p end
		end
	end
end
app.positionIn = positionIn

local function flat(a, b)
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[3] - b[3]) ^ 2)
end
local function expectations()
	local used = {}
	for _, item in ipairs(buffer_) do
		local at
		for i = 1, item.entry.n do
			at = at or positionIn(item.entry.a[i])
		end
		if at then
			for _, spawn in ipairs(appeared) do
				local model = spawn[2]
				local delta = spawn[1] - item.time
				if not used[model] and delta > -0.2 and delta < 3 and model.Parent then
					local p = positionOf(model)
					if p and flat(p, at) < 4 then
						used[model] = true
						item.entry.expect = { p = encode(model.Parent, 0).p, at = at }
						break
					end
				end
			end
		end
	end
end

function app.startRecording()
	if not state.hooked then
		app.notify(app.L("Executor không hỗ trợ ghi macro", "Executor cannot record"))
		return false
	end
	app.stopPlayback()
	buffer_, rate, ignored = {}, {}, {}
	watchSpawns(true)
	recordStart = os.clock()
	state.recording, state.paused, state.total = true, false, 0
	return true
end
function app.pauseRecording()
	if not state.recording then return end
	if state.paused then
		recordStart += os.clock() - pausedAt
	else
		pausedAt = os.clock()
	end
	state.paused = not state.paused
end
function app.stopRecording()
	if not state.recording then return end
	state.recording, state.paused = false, false
	task.wait(0.3)
	expectations()
	watchSpawns(false)
	local steps = {}
	for _, item in ipairs(buffer_) do
		item.entry.name = item.name
		table.insert(steps, item.entry)
	end
	return steps
end

function app.learn(accept)
	if not state.hooked then
		app.notify(app.L("Executor không hỗ trợ ghi macro", "Executor cannot record"))
		return
	end
	app.stopPlayback()
	watchSpawns(true)
	app.setShown(false)
	app.notify(app.L("Làm thao tác đó 1 lần trong game (15 giây)", "Do the action once in game (15 s)"))
	local handler
	local function finish(ok)
		if state.learn ~= handler then return end
		state.learn = nil
		watchSpawns(false)
		app.setShown(true)
		app.notify(ok and app.L("Đã học xong", "Learned") or app.L("Chưa học được thao tác nào", "Nothing learned"))
	end
	handler = function(remote, args)
		if accept(remote, args) then finish(true) end
	end
	state.learn = handler
	task.delay(15, finish, false)
end

local function near(expect)
	local parent = find({ p = expect.p })
	if not parent then return 0 end
	local count = 0
	for _, child in ipairs(parent:GetChildren()) do
		local p = child:IsA("Model") and positionOf(child)
		if p and flat(p, expect.at) < 4 then count += 1 end
	end
	return count
end

local function fire(entry, mine)
	local remote = decode(entry.r)
	local args = {}
	for i = 1, entry.n do args[i] = decode(entry.a[i]) end
	if state.token ~= mine then return true end
	if remote.ClassName == "RemoteFunction" then
		local done, result = false, nil
		task.spawn(function()
			local ok, value = pcall(remote.InvokeServer, remote, table.unpack(args, 1, entry.n))
			done, result = true, ok and value
		end)
		local limit = os.clock() + 8
		while not done and os.clock() < limit and state.token == mine do task.wait() end
		return not done or result ~= false
	end
	remote:FireServer(table.unpack(args, 1, entry.n))
	return true
end

local function execute(entry, mine)
	local limit = os.clock() + app.cfg.retryFor
	repeat
		local before = entry.expect and near(entry.expect)
		local ok, accepted = pcall(fire, entry, mine)
		if ok and accepted then
			if not entry.expect then return true end
			local check = os.clock() + 2.5
			repeat
				if near(entry.expect) > before then return true end
				task.wait(0.2)
			until os.clock() > check or state.token ~= mine
		end
		if state.token ~= mine then return true end
		task.wait(1)
	until os.clock() > limit
	return false
end

function app.stopPlayback()
	state.token += 1
	state.playing, state.paused = false, false
end
function app.playSteps(steps, options)
	if state.recording or not steps or #steps == 0 then return false end
	app.stopPlayback()
	local mine = state.token
	state.playing, state.failed = true, 0
	task.spawn(function()
		local speed = options.speed or 1
		local round = 0
		repeat
			round += 1
			local start = os.clock()
			local waveAt = {}
			for index, entry in ipairs(steps) do
				local function ready()
					if options.waveSync and entry.w and app.wave() then
						if app.wave() < entry.w then return false end
						waveAt[entry.w] = waveAt[entry.w] or os.clock()
						return os.clock() - waveAt[entry.w] >= entry.wd / speed
					end
					return os.clock() - start >= entry.d / speed
				end
				while state.paused or not ready() do
					if state.token ~= mine then return end
					if state.paused then
						start += task.wait()
					else
						task.wait()
					end
				end
				state.step, state.total = index, #steps
				local began = os.clock()
				if not execute(entry, mine) then state.failed += 1 end
				if state.token ~= mine then return end
				local late = os.clock() - began
				if late > 0.5 then start += late end
			end
			local again = options.loop or round < (options.repeats or 1)
			if again then
				local resume = os.clock() + app.cfg.gap
				while os.clock() < resume do
					if state.token ~= mine then return end
					task.wait(0.25)
				end
			end
		until not again
		state.playing = false
		if options.done then options.done(round) end
	end)
	return true
end

local FILE = "qqhub_macros_" .. game.GameId .. ".json"
local library = app.load(FILE)
if not library then
	library = { current = 1, list = {} }
	local files = { "qqhub_macro_" .. game.PlaceId .. ".json" }
	for i = 1, 5 do table.insert(files, "qqhub_macro_" .. game.GameId .. "_" .. i .. ".json") end
	for i, file in ipairs(files) do
		local old = app.load(file)
		if old and #old > 0 then
			table.insert(library.list, { name = "Macro cũ " .. i, created = "", steps = old })
		end
	end
end
app.library = library
function app.saveLibrary() return app.store(FILE, library) end
function app.current() return library.list[library.current] end
function app.newMacro(name)
	table.insert(library.list, { name = name ~= "" and name or ("Macro " .. (#library.list + 1)), created = os.date("%d/%m/%Y %H:%M"), steps = {} })
	library.current = #library.list
	app.saveLibrary()
end
function app.playCurrent()
	local m = app.current()
	if not m or #m.steps == 0 then
		app.notify(app.L("Macro trống, hãy ghi trước", "Macro is empty, record first"))
		return false
	end
	local cfg = app.cfg
	return app.playSteps(m.steps, { speed = cfg.speed, repeats = cfg.repeats, loop = cfg.loop, waveSync = cfg.waveSync })
end
function app.restartMacro()
	if state.recording or not app.cfg.play then return end
	app.stopPlayback()
	local mine = state.token
	task.delay(app.cfg.delay, function()
		if state.token == mine and app.cfg.play then app.playCurrent() end
	end)
end
end)()

;(function()
local player, cfg = app.player, app.cfg
local BUTTONS = "qqhub_buttons_" .. game.GameId .. ".json"
local WAVE = "qqhub_wave_" .. game.GameId .. ".json"
app.savedButtons = app.load(BUTTONS) or {}
local wavePath = app.load(WAVE)
app.stats = { win = 0, lose = 0, clicks = 0, lastClick = "-" }

local function words(list)
	local out = {}
	for _, w in ipairs(list) do out[w] = true end
	return out
end
local KINDS = {
	replay = words({ "replay", "retry", "play again", "try again", "replay stage", "retry stage", "replay act", "retry act" }),
	nextStage = words({ "next", "next stage", "next map", "next level", "next act" }),
	lobby = words({ "lobby", "return to lobby", "back to lobby", "leave" }),
	start = words({ "start", "vote start", "start game", "ready" }),
	skip = words({ "skip wave", "vote skip", "vote to skip", "skip vote", "skip" }),
	claim = words({ "claim", "claim all", "collect all" }),
}
local WIN = words({ "victory", "you win", "you won", "stage completed", "stage complete", "stage cleared" })
local LOSE = words({ "defeat", "you lose", "you lost", "stage failed", "game over" })
local REWARD = { "endgift", "gift", "reward", "obtain", "showitem", "summonresult" }

local function clean(value)
	value = value:lower():gsub("<[^>]->", " "):gsub("%b()", " "):gsub("%b[]", " "):gsub("[%d%p]", " ")
	return (value:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end
local function isText(o)
	return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
end
local function onScreen(o)
	if o:IsA("GuiObject") and o.AbsoluteSize.X <= 0 then return false end
	while o and not o:IsA("LayerCollector") do
		if o:IsA("GuiObject") and not o.Visible then return false end
		o = o.Parent
	end
	return o ~= nil and o.Enabled
end
local function buttonOf(o)
	local current = o
	for _ = 1, 3 do
		if not current or current:IsA("LayerCollector") then break end
		if current:IsA("GuiButton") then return current end
		current = current.Parent
	end
	for _, sibling in ipairs(o.Parent:GetChildren()) do
		if sibling:IsA("GuiButton") then return sibling end
	end
end
local function context(o, word)
	local current = o.Parent
	for _ = 1, 3 do
		if not current or current:IsA("LayerCollector") then break end
		for _, d in ipairs(current:GetDescendants()) do
			if isText(d) and clean(d.Text):find(word, 1, true) then return true end
		end
		current = current.Parent
	end
	return false
end

local function pathOf(o, root)
	local path = {}
	while o and o ~= root do
		table.insert(path, 1, o.Name)
		o = o.Parent
	end
	return path
end
local function follow(path, root)
	for _, name in ipairs(path) do
		root = root and root:FindFirstChild(name)
	end
	return root
end
local function gui() return player:FindFirstChildOfClass("PlayerGui") end

local waveLabel, waveSearch = nil, 0
function app.wave()
	local root = gui()
	if not root then return end
	if wavePath then
		local o = follow(wavePath, root)
		return o and tonumber(o.Text:match("%d+"))
	end
	if waveLabel and waveLabel.Parent and onScreen(waveLabel) then
		local n = waveLabel.Text:lower():match("wave%D-(%d+)")
		if n then return tonumber(n) end
	end
	if os.clock() - waveSearch < 2 then return end
	waveSearch = os.clock()
	for _, o in ipairs(root:GetDescendants()) do
		if isText(o) and o.Text:lower():match("wave%D-%d+") and onScreen(o) and not o.Text:lower():find("skip") then
			waveLabel = o
			return tonumber(o.Text:lower():match("wave%D-(%d+)"))
		end
	end
end

local function press(b)
	if getconnections then
		for _, name in ipairs({ "Activated", "MouseButton1Click", "MouseButton1Down", "MouseButton1Up" }) do
			local ok, list = pcall(getconnections, b[name])
			if ok and #list > 0 then
				if firesignal then
					pcall(firesignal, b[name])
				else
					for _, c in ipairs(list) do pcall(function() c:Fire() end) end
				end
				return true
			end
		end
	elseif firesignal then
		pcall(firesignal, b.Activated)
		return true
	end
	if not cfg.virtual or app.shown() then return false end
	local at = b.AbsolutePosition + b.AbsoluteSize / 2
	local top = gui():GetGuiObjectsAtPosition(at.X, at.Y)[1]
	if not top or (top ~= b and not top:IsDescendantOf(b)) then return false end
	return (pcall(function()
		local input = game:GetService("VirtualInputManager")
		local screen = b:FindFirstAncestorWhichIsA("ScreenGui")
		local inset = (screen and screen.IgnoreGuiInset) and 0 or app.GuiService:GetGuiInset().Y
		input:SendMouseButtonEvent(at.X, at.Y + inset, 0, true, game, 0)
		task.wait(0.05)
		input:SendMouseButtonEvent(at.X, at.Y + inset, 0, false, game, 0)
	end))
end

local function hideRewards(root)
	local width = workspace.CurrentCamera.ViewportSize.X
	for _, o in ipairs(root:GetDescendants()) do
		if o:IsA("GuiObject") and not o:IsA("GuiButton") and o.Visible and o.AbsoluteSize.X > width * 0.25 and onScreen(o) then
			local name = o.Name:lower():gsub("[^%a]", "")
			for _, pattern in ipairs(REWARD) do
				if name:find(pattern, 1, true) then
					local keep = false
					for _, d in ipairs(o:GetDescendants()) do
						if isText(d) then
							local caption = clean(d.Text)
							if KINDS.replay[caption] or KINDS.nextStage[caption] then keep = true end
						end
					end
					if not keep then o.Visible = false end
					break
				end
			end
		end
	end
end

local presses = setmetatable({}, { __mode = "k" })
local ended, lastWave = false, nil
local function scan()
	local root = gui()
	if not root then return end
	if cfg.hideRewards then hideRewards(root) end
	local found, result = {}, nil
	for _, o in ipairs(root:GetDescendants()) do
		if isText(o) and not o:IsDescendantOf(app.gui) then
			local caption = clean(o.Text)
			if caption ~= "" and #caption <= 20 and onScreen(o) then
				if WIN[caption] then result = "win" elseif LOSE[caption] then result = "lose" end
				local kind
				for key, list in pairs(KINDS) do
					if list[caption] then kind = key break end
				end
				if caption == "yes" then
					if context(o, "skip") then kind = "skip" elseif context(o, "start the") then kind = "start" end
				end
				local b = kind and buttonOf(o)
				if b then found[b] = kind end
			end
		end
	end
	if result and not ended then
		app.stats[result] += 1
	end
	ended = result ~= nil

	local hasReplay, hasNext, hasLobby = false, false, false
	for _, kind in pairs(found) do
		if kind == "replay" then hasReplay = true end
		if kind == "nextStage" then hasNext = true end
		if kind == "lobby" then hasLobby = true end
	end
	local atEnd = ended or (hasReplay and (hasNext or hasLobby))
	local targets = {}
	for b, kind in pairs(found) do
		local allow = cfg[kind]
		if kind == "replay" or kind == "nextStage" or kind == "lobby" then allow = allow and atEnd end
		if kind == "replay" and ((hasNext and cfg.nextStage) or (hasLobby and cfg.lobby)) then allow = false end
		if kind == "nextStage" and hasLobby and cfg.lobby then allow = false end
		if allow then targets[b] = kind end
	end
	if cfg.clicker then
		for _, path in ipairs(app.savedButtons) do
			local b = follow(path, root)
			if b and b:IsA("GuiButton") and onScreen(b) then targets[b] = targets[b] or "custom" end
		end
	end
	for b in pairs(presses) do
		if not targets[b] then presses[b] = nil end
	end
	for b, kind in pairs(targets) do
		local p = presses[b] or { n = 0, at = 0 }
		presses[b] = p
		local wait = kind == "custom" and cfg.every or 2.5
		local limit = kind == "custom" and (cfg.repeatClick and math.huge or 1) or 3
		if p.n < limit and os.clock() - p.at >= wait then
			if press(b) then
				app.stats.clicks += 1
				app.stats.lastClick = kind .. " → " .. b.Name
				if p.n == 0 and (kind == "replay" or kind == "nextStage") then
					app.restartMacro()
					app.resetSmart()
				end
			end
			p.n += 1
			p.at = os.clock()
		end
	end
end

task.spawn(function()
	while task.wait(0.6) do
		pcall(scan)
		pcall(function()
			local wave = app.wave()
			if wave and lastWave and wave < lastWave and wave <= 1 then
				app.resetSmart()
				if not app.state.playing then app.restartMacro() end
			end
			lastWave = wave or lastWave
		end)
	end
end)

local function pick(filter, done, message)
	app.setShown(false)
	app.notify(message)
	local connection
	task.delay(0.4, function()
		connection = app.UIS.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			for _, o in ipairs(gui():GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)) do
				local hit = filter(o)
				if hit then
					connection:Disconnect()
					done(hit)
					app.setShown(true)
					return
				end
			end
		end)
	end)
	task.delay(12, function()
		if connection and connection.Connected then
			connection:Disconnect()
			app.setShown(true)
		end
	end)
end
function app.pickButton()
	pick(function(o) return o:IsA("GuiButton") and o or o:FindFirstAncestorWhichIsA("GuiButton") end, function(b)
		table.insert(app.savedButtons, pathOf(b, gui()))
		app.store(BUTTONS, app.savedButtons)
		app.notify(app.L("Đã thêm nút: ", "Added: ") .. b.Name)
	end, app.L("Chạm vào nút trong game", "Tap a game button"))
end
function app.clearButtons()
	table.clear(app.savedButtons)
	app.store(BUTTONS, app.savedButtons)
end
function app.pickWave()
	pick(function(o) return o:IsA("TextLabel") and o.Text:match("%d") and o end, function(o)
		wavePath = pathOf(o, gui())
		app.store(WAVE, wavePath)
		app.notify(app.L("Đã chọn ô wave", "Wave label saved"))
	end, app.L("Chạm vào số wave trong game", "Tap the wave number"))
end
function app.scanButtons()
	local root = gui()
	local lines = {}
	for _, o in ipairs(root:GetDescendants()) do
		if not o:IsDescendantOf(app.gui) and (isText(o) or o:IsA("ImageButton")) and onScreen(o) then
			table.insert(lines, o.ClassName .. " | " .. (isText(o) and o.Text or "") .. " | " .. table.concat(pathOf(o, root), "."))
		end
	end
	pcall(function() setclipboard(table.concat(lines, "\n")) end)
	local ok = pcall(writefile, "qqhub_scan_" .. game.GameId .. ".txt", table.concat(lines, "\n"))
	app.notify(ok and (app.L("Đã lưu file quét: ", "Scan saved: ") .. #lines) or app.L("Không ghi được file", "Cannot write file"))
end
end)()

;(function()
local cfg, L, player, UIS = app.cfg, app.L, app.player, app.UIS
local ui = {}
app.ui = ui
app.pages = {}

local function rgb(hex) return Color3.fromHex(hex) end
local C = {
	bg = rgb("0B0618"), panel = rgb("160D2B"), primary = rgb("8B35FF"), secondary = rgb("C084FC"),
	accent = rgb("E5B5FF"), white = Color3.new(1, 1, 1), green = rgb("46EB82"), red = rgb("FF6E82"),
	gold = rgb("FFC857"), dark = rgb("10081F"), row = rgb("231343"),
}
ui.C = C
local CENTER, LEFT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Left
ui.CENTER = CENTER

function ui.make(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	i.Parent = parent
	return i
end
local make = ui.make
function ui.tween(i, time, goal, style)
	if not cfg.anim then
		for k, v in pairs(goal) do i[k] = v end
		return
	end
	app.Tween:Create(i, TweenInfo.new(time, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal):Play()
end
local tween = ui.tween
function ui.round(i, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 16) }, i)
	return i
end
local round = ui.round
function ui.stroke(i, color, transparency, thickness)
	return make("UIStroke", { Color = color or C.primary, Transparency = transparency or 0, Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i)
end
local stroke = ui.stroke
function ui.gradient(i, top, bottom, rotation)
	i.BackgroundColor3 = C.white
	make("UIGradient", { Rotation = rotation or 90, Color = ColorSequence.new(top, bottom) }, i)
	return i
end
function ui.box(parent, x, y, w, h, color, r, z)
	return round(make("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or C.panel, BorderSizePixel = 0, ZIndex = z or 1 }, parent), r)
end
local box = ui.box
function ui.text(parent, value, x, y, w, h, size, color, align, z)
	return make("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = value, TextSize = size or 20, TextColor3 = color or C.white, Font = Enum.Font.GothamBold, TextXAlignment = align or LEFT, TextWrapped = true, ZIndex = z or 3 }, parent)
end
local text = ui.text

local function press(b)
	local zoom = make("UIScale", {}, b)
	b.Activated:Connect(function()
		if cfg.sound then
			pcall(function()
				local s = make("Sound", { SoundId = "rbxasset://sounds/clickfast.wav", Volume = 0.6 }, game:GetService("SoundService"))
				s:Play()
				task.delay(1, function() s:Destroy() end)
			end)
		end
		if cfg.anim then
			zoom.Scale = 0.95
			tween(zoom, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
end
local function glow(b, target)
	local line = target:FindFirstChildOfClass("UIStroke")
	if not line then return end
	local rest = line.Transparency
	b.MouseEnter:Connect(function() tween(line, 0.2, { Transparency = 0, Thickness = 4 }) end)
	b.MouseLeave:Connect(function() tween(line, 0.2, { Transparency = rest, Thickness = 2 }) end)
end

function ui.button(parent, value, x, y, w, h, color, r, z)
	local b = round(make("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or C.primary, BorderSizePixel = 0, Text = value, TextSize = 20, TextColor3 = C.white, Font = Enum.Font.GothamBold, AutoButtonColor = false, TextWrapped = true, ZIndex = z or 3 }, parent), r or 14)
	stroke(b, C.secondary, 0.55)
	press(b)
	glow(b, b)
	return b
end
local button = ui.button
function ui.action(parent, value, x, y, w, h, fn, color)
	local b = button(parent, value, x, y, w, h, color or C.primary)
	b.Activated:Connect(fn)
	return b
end

function ui.tooltip(widget, value)
	if not value then return end
	widget.MouseEnter:Connect(function()
		ui.tip.Text = value
		ui.tip.Visible = true
	end)
	widget.MouseLeave:Connect(function() ui.tip.Visible = false end)
end

function ui.card(parent, x, y, w, h, title, color)
	local f = box(parent, x, y, w, h, C.panel, 20, 2)
	f.BackgroundTransparency = 0.04
	stroke(f, color or C.primary, 0.35)
	if title then
		text(f, title, 20, 12, w - 40, 30, 22, color and color or C.accent)
		local line = box(f, 20, 48, w - 40, 2, color or C.primary, 1, 3)
		line.BackgroundTransparency = 0.6
	end
	return f
end

function ui.toggle(parent, x, y, w, caption, key, tip)
	local b = button(parent, "", x, y, w, 52, C.row, 12)
	text(b, caption, 16, 0, w - 96, 52, 18, C.white, LEFT, 4)
	local track = box(b, w - 74, 12, 58, 28, C.dark, 14, 4)
	local knob = box(track, 3, 3, 22, 22, C.white, 11, 5)
	local function paint()
		tween(track, 0.2, { BackgroundColor3 = cfg[key] and C.primary or C.dark })
		tween(knob, 0.2, { Position = UDim2.fromOffset(cfg[key] and 33 or 3, 3) })
	end
	b.Activated:Connect(function()
		app.set(key, not cfg[key])
	end)
	ui.tooltip(b, tip)
	table.insert(ui.painters, paint)
	paint()
	return b
end
function ui.cycle(parent, x, y, w, caption, key, values, labels)
	local b = button(parent, "", x, y, w, 52, C.row, 12)
	local function paint()
		local value = cfg[key]
		local shown = labels and labels[table.find(values, value) or 1] or tostring(value)
		b.Text = caption .. ":  " .. shown .. "  ›"
	end
	b.Activated:Connect(function()
		app.set(key, values[((table.find(values, cfg[key]) or 0) % #values) + 1])
	end)
	table.insert(ui.painters, paint)
	paint()
	return b
end
function ui.input(parent, placeholder, x, y, w, h)
	local t = round(make("TextBox", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C.dark, BorderSizePixel = 0, Text = "", PlaceholderText = placeholder, PlaceholderColor3 = C.secondary, TextColor3 = C.white, TextSize = 18, Font = Enum.Font.GothamMedium, ClearTextOnFocus = false, ClipsDescendants = true, ZIndex = 3 }, parent), 12)
	stroke(t, C.primary, 0.4)
	return t
end
function ui.list(parent, x, y, w, h)
	local s = make("ScrollingFrame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3 }, parent)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	make("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3) }, s)
	return s
end
function ui.clear(list)
	for _, o in ipairs(list:GetChildren()) do
		if o:IsA("GuiObject") then o:Destroy() end
	end
end

local assets = {}
local function isImage(data)
	return type(data) == "string" and #data > 1000 and data:sub(2, 4) == "PNG"
end
local function fetch(name)
	if assets[name] ~= nil then return assets[name] end
	local getAsset = getcustomasset or getsynasset
	if not getAsset or not writefile or not isfile then return false end
	pcall(function()
		if not isfolder("QQ-Hub") then makefolder("QQ-Hub") end
		if not isfolder("QQ-Hub/assets") then makefolder("QQ-Hub/assets") end
	end)
	local path = "QQ-Hub/assets/u1_" .. name
	local ok, cached = pcall(function() return isfile(path) and isImage(readfile(path)) end)
	if not (ok and cached) then
		local saved = false
		for _, url in ipairs({ app.BASE_URL .. "assets/" .. name, app.BASE_URL .. name }) do
			local got, data = pcall(function() return game:HttpGet(url) end)
			if got and isImage(data) then
				saved = pcall(writefile, path, data)
				break
			end
		end
		if not saved then return false end
	end
	local made, id = pcall(getAsset, path)
	assets[name] = made and id or false
	return assets[name]
end
function ui.art(parent, name, rx, ry, rw, rh, x, y, w, h, r, z)
	local label = round(make("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Stretch, ImageRectOffset = Vector2.new(rx, ry), ImageRectSize = Vector2.new(rw, rh), ZIndex = z or 2 }, parent), r or 0)
	task.spawn(function()
		local id = fetch(name)
		if id then
			label.Image = id
		else
			app.imageError = name
		end
	end)
	return label
end

local NAV = {
	{ "home", "🏠", "Trang Chủ", "Home" },
	{ "join", "📍", "Join Map", "Join Map" },
	{ "teleport", "🌀", "Teleport", "Teleport" },
	{ "lobby", "📖", "Lobby", "Lobby" },
	{ "gameplay", "⚔️", "Gameplay", "Gameplay" },
	{ "autoplay", "🤖", "Auto Play", "Auto Play" },
	{ "mis", "⚙️", "Mis", "Mis" },
	{ "macro", "🎬", "Macro", "Macro" },
	{ "summon", "⭐", "Summon", "Summon" },
	{ "kaitun", "👑", "Kaitun VIP", "Kaitun VIP" },
}

function app.buildUI(start)
	if app.gui then app.gui:Destroy() end
	for _, connection in ipairs(app.binds or {}) do connection:Disconnect() end
	app.binds, ui.painters, ui.refresh, app.pages = {}, {}, {}, {}
	local function bind(signal, fn)
		table.insert(app.binds, signal:Connect(fn))
	end
	ui.bind = bind

	local gui = make("ScreenGui", { Name = "QQHubGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	if not pcall(function() gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) then
		gui.Parent = player:WaitForChild("PlayerGui")
	end
	app.gui = gui
	app.blackFrame = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Active = true, Visible = cfg.black }, gui)
	local blackInfo = text(app.blackFrame, "", 0, 0, 400, 200, 18, C.secondary, CENTER)
	blackInfo.AnchorPoint = Vector2.new(0.5, 0.5)
	blackInfo.Position = UDim2.fromScale(0.5, 0.5)

	local main = box(gui, 0, 0, 1672, 941, C.bg, 28, 2)
	main.AnchorPoint = Vector2.new(0.5, 0.5)
	main.Position = UDim2.fromScale(0.5, 0.5)
	main.Active = true
	stroke(main, C.primary, 0, 3)
	local scale = make("UIScale", {}, main)
	local shown, maximized = true, true
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		return math.min(v.X / 1672, v.Y / 941) * cfg.uiScale / 100 * (maximized and 0.98 or 0.82)
	end
	scale.Scale = fit()
	function app.shown() return shown end
	function app.setShown(value)
		shown = value
		if value then
			main.Visible = true
			tween(scale, 0.3, { Scale = fit() }, Enum.EasingStyle.Back)
		else
			tween(scale, 0.15, { Scale = 0 })
			task.delay(cfg.anim and 0.16 or 0, function()
				if not shown then main.Visible = false end
			end)
		end
	end
	bind(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
		if shown then scale.Scale = fit() end
	end)
	app.rescale = function() if shown then scale.Scale = fit() end end

	local side = box(main, 4, 4, 244, 933, C.dark, 26, 2)
	ui.gradient(side, rgb("1C0A45"), rgb("0B0322"))
	stroke(side, C.primary, 0.4)
	text(side, "👑\nQQ", 42, 24, 160, 130, 40, C.white, CENTER, 3)
	ui.art(side, "main.png", 0, 300, 240, 250, 42, 4, 160, 167, 18, 4)

	local highlight = box(side, 10, 176, 224, 46, C.primary, 14, 3)
	stroke(highlight, C.accent, 0.2)
	local order, current = {}, "home"
	local function show(name)
		current = name
		for key, page in pairs(app.pages) do page.Visible = key == name end
		local target = order[name]
		highlight.Visible = target ~= nil
		if target then tween(highlight, 0.25, { Position = UDim2.fromOffset(10, target) }) end
		local page = app.pages[name]
		if page then
			page.Position = UDim2.fromOffset(40, 0)
			tween(page, 0.3, { Position = UDim2.fromOffset(0, 0) })
		end
		ui.tip.Visible = false
	end
	app.show = show
	for i, item in ipairs(NAV) do
		local y = 176 + (i - 1) * 51
		order[item[1]] = y
		text(side, item[2], 22, y, 40, 46, 24, C.white, CENTER, 4)
		text(side, L(item[3], item[4]), 74, y, 160, 46, 21, C.white, LEFT, 4)
		local b = make("TextButton", { Position = UDim2.fromOffset(10, y), Size = UDim2.fromOffset(224, 46), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, side)
		press(b)
		b.Activated:Connect(function() show(item[1]) end)
		b.MouseEnter:Connect(function() tween(b, 0.2, { Position = UDim2.fromOffset(14, y) }) end)
		b.MouseLeave:Connect(function() tween(b, 0.2, { Position = UDim2.fromOffset(10, y) }) end)
	end
	for i, item in ipairs({ { "settings", "🔧", L("Cài đặt", "Settings") }, { "about", "ℹ️", L("Thông tin", "About") }, { "exit", "🚪", L("Thoát", "Exit") } }) do
		local b = button(side, item[2] .. "\n" .. item[3], 10 + (i - 1) * 76, 692, 72, 62, C.row, 14, 4)
		b.TextSize = 14
		b.Activated:Connect(function()
			if item[1] == "exit" then ui.exit.Visible = true else show(item[1]) end
		end)
	end
	ui.art(side, "main.png", 244, 300, 232, 196, 16, 758, 212, 148, 18, 3)
	text(side, "Play Better • Enjoy More!", 0, 908, 244, 22, 14, C.accent, CENTER, 4)

	ui.tip = text(main, "", 560, 852, 700, 34, 17, C.white, CENTER, 40)
	ui.tip.BackgroundTransparency = 0.05
	ui.tip.BackgroundColor3 = C.row
	ui.tip.Visible = false
	round(ui.tip, 10)

	local function page(name, title, subtitle)
		local p = make("Frame", { Size = UDim2.fromOffset(1672, 941), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, main)
		app.pages[name] = p
		if title then
			text(p, title, 272, 16, 700, 40, 34)
			text(p, subtitle, 272, 56, 1100, 24, 17, C.secondary)
		end
		return p
	end
	ui.page = page

	function ui.live(name, fn)
		ui.refresh[name] = ui.refresh[name] or {}
		table.insert(ui.refresh[name], fn)
		pcall(fn)
	end
	local status = box(main, 260, 894, 1400, 40, C.dark, 14, 6)
	stroke(status, C.primary, 0.4)
	local statusText = text(status, "", 16, 0, 900, 40, 17, C.green, LEFT, 7)
	local clockText = text(status, "", 920, 0, 464, 40, 16, C.accent, Enum.TextXAlignment.Right, 7)

	for _, key in ipairs({ "Home", "Join", "Teleport", "Lobby", "Gameplay", "AutoPlay", "Mis", "Macro", "Summon", "Kaitun", "Settings", "About" }) do
		local ok, err = pcall(app.builders[key])
		if not ok then
			warn("QQ Hub " .. key .. ": " .. tostring(err))
			local p = app.pages[string.lower(key)] or page(string.lower(key))
			text(p, "Error: " .. tostring(err), 280, 440, 1300, 120, 20, C.red, CENTER, 20)
		end
	end

	for _, item in ipairs({ { "–", 1488, function() app.setShown(false) end }, { "▢", 1546, function() maximized = not maximized app.rescale() end }, { "✕", 1604, function() app.setShown(false) end } }) do
		local b = button(main, item[1], item[2], 12, 52, 38, C.dark, 12, 12)
		b.Activated:Connect(item[3])
	end
	local grip = make("Frame", { Position = UDim2.fromOffset(260, 0), Size = UDim2.fromOffset(1200, 70), BackgroundTransparency = 1, Active = true, ZIndex = 1 }, main)
	local open = button(gui, "👑", 0, 0, 52, 52, C.primary, 26, 30)
	open.AnchorPoint = Vector2.new(0.5, 0.5)
	open.Position = app.openAt or UDim2.new(0, 40, 0.28, 0)
	local function draggable(handle, target, tap)
		local active, begin, origin, moved
		bind(handle.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				active, begin, origin, moved = input, input.Position, target.Position, false
			end
		end)
		bind(UIS.InputChanged, function(input)
			if not active or (input ~= active and input.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
			local d = input.Position - begin
			if d.Magnitude > 8 then moved = true end
			if moved then target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y) end
		end)
		bind(UIS.InputEnded, function(input)
			if active and (input == active or input.UserInputType == Enum.UserInputType.MouseButton1) then
				active = nil
				if not moved and tap then tap() end
				if target == open then app.openAt = open.Position end
			end
		end)
	end
	draggable(grip, main)
	draggable(open, open, function() app.setShown(not shown) end)
	bind(UIS.InputBegan, function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.RightShift then app.setShown(not shown) end
	end)

	ui.exit = make("TextButton", { Size = UDim2.fromOffset(1672, 941), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30 }, main)
	round(ui.exit, 28)
	local dialog = ui.card(ui.exit, 536, 300, 600, 320)
	text(dialog, "🚪", 0, 24, 600, 70, 56, C.white, CENTER)
	text(dialog, L("Thoát QQ Hub?", "Exit QQ Hub?"), 0, 108, 600, 40, 32, C.white, CENTER)
	text(dialog, L("Mọi chức năng tự động sẽ dừng. Muốn mở lại phải vào lại game.", "All automation stops. Rejoin to open again."), 40, 158, 520, 50, 17, C.secondary, CENTER)
	ui.action(dialog, L("Hủy", "Cancel"), 50, 228, 240, 60, function() ui.exit.Visible = false end, C.row)
	ui.action(dialog, L("Xác nhận thoát", "Confirm"), 310, 228, 240, 60, function()
		for _, key in ipairs({ "replay", "nextStage", "lobby", "start", "skip", "claim", "clicker", "smart", "buff", "play", "kaitun", "esp", "black", "afk", "rejoin", "auto", "hideRewards", "autoSell" }) do
			cfg[key] = false
		end
		app.stopPlayback()
		app.state.recording = false
		app.applyScreen()
		app.setEffects(false)
		if app.updateEsp then app.updateEsp() end
		gui:Destroy()
	end, rgb("A32050"))

	local toast = box(main, 1262, 828, 390, 58, C.primary, 16, 35)
	stroke(toast, C.accent)
	toast.Visible = false
	local toastText = text(toast, "", 12, 0, 366, 58, 18, C.white, CENTER, 36)
	local toastId = 0
	app.notify = function(message)
		if not cfg.notify then return end
		toastId += 1
		local mine = toastId
		toastText.Text = message
		toast.Visible = true
		toast.Position = UDim2.fromOffset(1672, 828)
		tween(toast, 0.3, { Position = UDim2.fromOffset(1262, 828) })
		task.delay(3, function()
			if mine == toastId then toast.Visible = false end
		end)
	end

	app.onSet = function(key)
		for _, paint in ipairs(ui.painters) do paint() end
		if key == "black" or key == "cap" then app.applyScreen() end
		if key == "noEffects" then app.setEffects(cfg.noEffects) end
		if key == "uiScale" then app.rescale() end
	end

	local began = os.clock()
	local tick = (app.tick or 0) + 1
	app.tick = tick
	task.spawn(function()
		while app.tick == tick and gui.Parent do
			local state = app.state
			local line = state.recording and (state.paused and L("Tạm dừng ghi", "Recording paused") or L("Đang ghi: ", "Recording: ") .. state.total)
				or state.playing and L("Đang phát: ", "Playing: ") .. state.step .. "/" .. state.total .. (state.failed > 0 and ("  •  " .. L("lỗi ", "failed ") .. state.failed) or "")
				or L("Sẵn sàng sử dụng!", "Ready!")
			statusText.Text = "⚡ " .. L("Trạng thái: ", "Status: ") .. line
			clockText.Text = "📅 " .. os.date("%d/%m/%Y") .. "   |   QQ Hub " .. app.VERSION
			if app.blackFrame.Visible then
				blackInfo.Text = "AFK\n" .. line .. "\n" .. math.floor((os.clock() - began) / 60) .. " min"
			end
			if app.updateEsp then app.updateEsp() end
			for name, list in pairs(ui.refresh) do
				if name == current and shown then
					for _, fn in ipairs(list) do pcall(fn) end
				end
			end
			task.wait(0.4)
		end
	end)
	show(start or "home")
	app.liveReady = true
end
end)()

;(function()
app.builders = app.builders or {}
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
	text(p, L("Xin chào, ", "Hello, ") .. app.player.DisplayName .. "! ✅", 436, 66, 480, 36, 29, C.white, nil, 5)
	text(p, L("Cùng QQ Hub chinh phục mọi tựa game Thủ Thành! ⭐", "Conquer every tower defense game! ⭐"), 436, 108, 460, 44, 17, C.white, nil, 5)
	local chip = box(p, 436, 166, 340, 42, C.dark, 12, 5)
	ui.stroke(chip, C.primary, 0.2)
	text(chip, "⭐ " .. L("Phiên bản: ", "Version: ") .. app.VERSION .. "   |   👑 QQ Team", 0, 0, 340, 42, 16, C.white, ui.CENTER, 6)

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
		local f = box(p, x, y, 458, 178, C.panel, 16, 3)
		ui.stroke(f, gold and C.gold or C.primary, 0.1)
		ui.art(f, "cards.png", (i - 1) % 2 * 434, (i - 1) // 2 * 178, 434, 176, 0, 0, 458, 178, 16, 3)
		text(f, d[2] .. "  ➜", 154, 22, 200, 34, 27, gold and C.gold or C.white, nil, 5)
		text(f, d[3], 154, 62, 196, 50, 15, C.white, nil, 5).TextYAlignment = Enum.TextYAlignment.Top
		local b = ui.button(f, "▶  " .. d[4], 154, 120, 190, 40, gold and Color3.fromHex("7A3BD6") or C.primary, 12, 6)
		b.TextSize = 17
		ui.button(f, "", 0, 0, 150, 178, C.panel, 16, 6).BackgroundTransparency = 1
		for _, child in ipairs(f:GetChildren()) do
			if child:IsA("TextButton") and child.Text == "" then
				child:FindFirstChildOfClass("UIStroke").Transparency = 1
				child.Activated:Connect(function() app.show(d[1]) end)
			end
		end
		b.Activated:Connect(function() app.show(d[1]) end)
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
end)()

;(function()
local FILE = "qqhub_joins_" .. game.GameId .. ".json"
app.joins = app.load(FILE) or {}
local function keep() app.store(FILE, app.joins) end
app.joinStart = nil

local function root()
	local c = app.player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
function app.join(entry)
	if not entry then return false end
	if entry.place ~= game.PlaceId then
		app.notify(app.L("Map này được lưu ở sảnh khác", "Saved in a different place"))
		return false
	end
	local part = root()
	if part and entry.pos then
		app.player.Character:PivotTo(CFrame.new(table.unpack(entry.pos)))
	end
	if #entry.steps > 0 then
		task.delay(0.8, app.playSteps, entry.steps, { speed = 1 })
	end
	return true
end

app.builders.Join = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("join", "📍 Join Map", L("Hub không đoán tên map: bạn dạy 1 lần cách vào map, sau đó bấm Join.", "No invented maps: teach how to join once, then press Join."))
	local CATS = { "Story", "Infinite", "Challenge", "Event" }
	local DIFF = { "Easy", "Normal", "Hard", "Nightmare" }
	local filter, selected, cat, diff = 0, nil, 1, 2

	local left = ui.card(p, 266, 90, 850, 794, L("Map đã lưu", "Saved maps"))
	local tabs = {}
	local list = ui.list(left, 16, 114, 818, 664)
	local function render()
		ui.clear(list)
		for i, entry in ipairs(app.joins) do
			if filter == 0 or entry.cat == CATS[filter] then
				local here = entry.place == game.PlaceId
				local b = ui.button(list, ("  %s\n  %s · Stage %s · %s · %s"):format(entry.name, entry.cat, entry.stage, entry.diff, here and L("sẵn sàng", "ready") or L("khác sảnh", "other place")), 0, 0, 806, 70, selected == i and C.primary or C.row)
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.Activated:Connect(function()
					selected = i
					render()
				end)
			end
		end
		if #app.joins == 0 then
			text(list, L("Chưa có map nào. Tạo ở bảng bên phải.", "No maps yet. Create one on the right."), 0, 0, 806, 60, 18, C.secondary, ui.CENTER)
		end
		for i, b in ipairs(tabs) do b.BackgroundColor3 = filter == i - 1 and C.primary or C.row end
	end
	for i, name in ipairs({ L("Tất cả", "All"), table.unpack(CATS) }) do
		tabs[i] = ui.action(left, name, 16 + (i - 1) * 165, 60, 156, 42, function()
			filter = i - 1
			render()
		end, C.row)
	end

	local right = ui.card(p, 1130, 90, 532, 794, L("Tạo map / Join", "Create / Join"))
	local name = ui.input(right, L("Tên map", "Map name"), 20, 66, 492, 50)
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
		table.insert(app.joins, { name = name.Text, stage = stage.Text ~= "" and stage.Text or "1", cat = CATS[cat], diff = DIFF[diff], place = app.joinStart and app.joinStart.place or game.PlaceId, pos = pos, steps = steps })
		app.joinStart = nil
		selected = #app.joins
		keep()
		render()
	end)
	ui.action(right, "🚀 Join Map", 20, 416, 492, 80, function()
		if not selected then app.notify(L("Hãy chọn map", "Select a map")) return end
		app.join(app.joins[selected])
	end)
	ui.action(right, L("🗑 Xóa map đã chọn", "🗑 Delete selected"), 20, 508, 492, 50, function()
		if not selected then return end
		table.remove(app.joins, selected)
		selected = nil
		keep()
		render()
	end, C.row)
	text(right, L("Khi Join: hub dịch chuyển tới vị trí pod đã lưu rồi phát lại các lệnh chọn map. Độ khó và stage chỉ là nhãn do bạn đặt.", "Join teleports to the saved pod and replays your actions. Difficulty and stage are your own labels."), 24, 580, 484, 100, 16, C.secondary)
	render()
end
end)()

;(function()
local FILE = "qqhub_places_" .. game.PlaceId .. ".json"
local places = app.load(FILE) or {}

app.builders.Teleport = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("teleport", "🌀 Teleport", L("Dịch chuyển nhân vật của bạn. Một số game sẽ kéo nhân vật về.", "Moves your character. Some games pull you back."))
	local function move(cf)
		local c = app.player.Character
		if not c then app.notify(L("Chưa tải được nhân vật", "No character")) return end
		c:PivotTo(cf)
		app.notify(L("Đã dịch chuyển", "Teleported"))
	end

	local left = ui.card(p, 266, 90, 690, 794, L("Địa điểm", "Locations"))
	local name = ui.input(left, L("Tên vị trí đang đứng", "Name this spot"), 16, 60, 450, 48)
	local list = ui.list(left, 16, 120, 658, 660)
	local selected
	local function render()
		ui.clear(list)
		local all = {}
		for i, item in ipairs(places) do table.insert(all, { name = "📌 " .. item.name, cf = CFrame.new(table.unpack(item.cf)), index = i }) end
		local seen = 0
		for _, o in ipairs(workspace:GetDescendants()) do
			if o:IsA("SpawnLocation") and seen < 12 then
				seen += 1
				table.insert(all, { name = "🏁 " .. o.Name .. " " .. seen, cf = o.CFrame + Vector3.new(0, 5, 0) })
			end
		end
		for _, item in ipairs(all) do
			local b = ui.button(list, item.name, 0, 0, 646, 52, C.row)
			b.Activated:Connect(function()
				selected = item
				for _, other in ipairs(list:GetChildren()) do
					if other:IsA("TextButton") then other.BackgroundColor3 = other == b and C.primary or C.row end
				end
			end)
		end
	end
	ui.action(left, L("➕ Lưu", "➕ Save"), 476, 60, 96, 48, function()
		local c = app.player.Character
		if not c then return end
		table.insert(places, { name = name.Text ~= "" and name.Text or ("#" .. (#places + 1)), cf = { c:GetPivot():GetComponents() } })
		app.store(FILE, places)
		render()
	end, C.row)
	ui.action(left, "🗑", 580, 60, 94, 48, function()
		if selected and selected.index then
			table.remove(places, selected.index)
			selected = nil
			app.store(FILE, places)
			render()
		end
	end, C.row)
	ui.action(left, "🌀 Teleport", 16, 722, 658, 58, function()
		if selected then move(selected.cf) else app.notify(L("Hãy chọn địa điểm", "Select a location")) end
	end)
	list.Size = UDim2.fromOffset(658, 590)

	local right = ui.card(p, 970, 90, 692, 794, L("Người chơi", "Players"))
	local search = ui.input(right, L("🔎 Tìm người chơi", "🔎 Search players"), 16, 60, 660, 48)
	local people = ui.list(right, 16, 120, 660, 590)
	local target
	local function refresh()
		ui.clear(people)
		for _, other in ipairs(app.Players:GetPlayers()) do
			local label = other.DisplayName .. " (@" .. other.Name .. ")"
			if other ~= app.player and label:lower():find(search.Text:lower(), 1, true) then
				local humanoid = other.Character and other.Character:FindFirstChildOfClass("Humanoid")
				local state = not humanoid and L("chưa tải", "not loaded") or humanoid.Health > 0 and L("đang chơi", "alive") or L("đã gục", "down")
				local b = ui.button(people, label .. "  •  " .. state, 0, 0, 646, 52, target == other and C.primary or C.row)
				b.Activated:Connect(function()
					target = other
					refresh()
				end)
			end
		end
	end
	ui.action(right, "🌀 Teleport", 16, 722, 660, 58, function()
		if target and target.Character then
			move(target.Character:GetPivot() * CFrame.new(0, 0, 4))
		else
			app.notify(L("Hãy chọn người chơi", "Select a player"))
		end
	end)
	ui.bind(search:GetPropertyChangedSignal("Text"), refresh)
	ui.bind(app.Players.PlayerAdded, refresh)
	ui.bind(app.Players.PlayerRemoving, function() task.defer(refresh) end)
	render()
	refresh()
end
end)()

;(function()
local DOCS = {
	{ "Giới thiệu", "About", "QQ Hub là hub cho các game thủ thành trên Roblox. Mọi tính năng tự động đều TẮT cho tới khi bạn bật.\nGame hỗ trợ: cơ chế chung cho Anime Adventures, Anime Crusaders, Meme Defense và game thủ thành dùng RemoteEvent/RemoteFunction. Chưa có game nào được xác nhận đã chạy thử đầy đủ.", "QQ Hub targets Roblox tower defense games. Automation is OFF until you enable it.\nGeneric support for games using RemoteEvent/RemoteFunction. No game is confirmed as fully tested." },
	{ "Macro", "Macro", "1. Vào trận, mở Macro, bấm Tạo mới.\n2. Bấm Ghi NGAY đầu trận rồi chơi bình thường.\n3. Hết trận bấm Dừng và lưu.\n4. Trận sau bấm Phát, hoặc bật Tự phát.\nĐồng bộ theo wave: nếu hub đọc được số wave, mỗi lệnh chờ đúng wave đã ghi.\nLệnh đặt unit được kiểm tra: chưa thấy unit (thiếu tiền) thì thử lại.", "1. Open Macro, press New.\n2. Press Record at match start and play.\n3. Press Stop and save.\n4. Press Play next match, or enable autoplay.\nWave sync waits for the recorded wave. Placements are verified and retried." },
	{ "Auto Play", "Auto Play", "Bấm Học: Đặt unit rồi đặt 1 con. Học: Nâng cấp rồi nâng 1 con. Bật Smart Auto Play.\nBuff: bấm Học buff rồi dùng kỹ năng buff của 1 unit; lặp lại cho từng unit buff. Hub dùng luân phiên theo chu kỳ bạn chọn.", "Teach a placement and an upgrade, then enable Smart Auto Play.\nBuff: teach each support unit's ability; the hub rotates them on your interval." },
	{ "Join Map", "Join Map", "Nhập tên, bấm Bắt đầu dạy, đi vào pod và chọn map, mở hub bấm Lưu. Lần sau chỉ cần chọn và Join.", "Enter a name, start teaching, enter the pod and pick the map, then Save." },
	{ "FPS Boost", "FPS Boost", "Gameplay > Graphics. Performance bật FPS Boost và tắt hiệu ứng. Tắt FPS Boost cần vào lại game để khôi phục.", "Gameplay > Graphics. Rejoin after disabling FPS Boost." },
	{ "Mẹo", "Tips", "• Ghi macro bằng đội hình và vị trí cố định.\n• Nút game không được bấm? Mis > Quét nút, gửi file qqhub_scan.\n• Nhấn RightShift hoặc nút 👑 để ẩn/hiện hub.", "• Keep the same team when using a macro.\n• Buttons not pressed? Mis > Scan buttons.\n• RightShift or 👑 toggles the hub." },
	{ "Changelog", "Changelog", "v1.0.0\n• Giao diện mới theo thiết kế 9 mục.\n• Sửa bấm lung tung: không còn giả lập phím/chạm; chỉ bấm nút kết quả khi trận kết thúc.\n• Thư viện macro, tạm dừng, tốc độ, số lần lặp, đồng bộ wave, kiểm tra đặt unit.\n• Bỏ Anime Pixel Legends.", "v1.0.0\n• New 9-section interface.\n• No more simulated keys/taps.\n• Macro library, pause, speed, repeat, wave sync, placement checks." },
}

app.builders.Lobby = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("lobby", "📖 Lobby", L("Trung tâm hướng dẫn", "Documentation center"))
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
end)()

;(function()
app.builders.Gameplay = function()
	local ui, L, cfg, set = app.ui, app.L, app.cfg, app.set
	local C, text = ui.C, ui.text
	local p = ui.page("gameplay", "⚔️ Gameplay", L("Đồ họa, quản lý unit và điều khiển trận", "Graphics, units and match control"))

	local g = ui.card(p, 266, 90, 456, 590, "GRAPHICS")
	local boost = ui.action(g, "", 16, 62, 424, 52, app.toggleBoost, C.row)
	table.insert(ui.painters, function() boost.Text = "FPS Boost:  " .. (cfg.boost and L("BẬT", "ON") or L("TẮT", "OFF")) end)
	ui.painters[#ui.painters]()
	ui.toggle(g, 16, 124, 424, L("Tắt hiệu ứng hạt", "Remove particles"), "noEffects")
	ui.toggle(g, 16, 186, 424, L("Màn hình đen (treo máy)", "Black screen (AFK)"), "black")
	ui.toggle(g, 16, 248, 424, L("Giới hạn 15 FPS khi đen", "Cap 15 FPS when black"), "cap")

	local u = ui.card(p, 736, 90, 456, 590, "UNIT MANAGEMENT")
	ui.toggle(u, 16, 62, 424, "Auto Place Unit", "place", L("Dùng khi Smart Auto Play bật", "Used by Smart Auto Play"))
	ui.cycle(u, 16, 124, 424, L("Thứ tự đặt", "Placement order"), "placeOrder", { 1, 2 }, { L("Xen kẽ", "Alternate"), L("Hết loại 1 trước", "Type 1 first") })
	ui.toggle(u, 16, 186, 424, "Auto Upgrade", "upgrade")
	ui.cycle(u, 16, 248, 424, L("Ưu tiên nâng", "Upgrade priority"), "focus", { false, true }, { L("Chia đều", "Spread"), L("Dồn từng con", "Focus") })
	ui.toggle(u, 16, 310, 424, "Auto Sell", "autoSell", L("Cần học thao tác Bán ở Auto Play", "Teach Sell in Auto Play first"))
	ui.cycle(u, 16, 372, 424, L("Bán ở wave", "Sell at wave"), "sellWave", { 0, 10, 15, 20, 25, 30, 40, 50 })
	ui.cycle(u, 16, 434, 424, L("Số unit mỗi loại", "Units per type"), "maxUnits", { 1, 2, 3, 4, 5, 6, 8 })
	ui.cycle(u, 16, 496, 424, L("Khoảng cách đặt", "Spacing"), "spacing", { 3, 4, 5, 7, 10 })

	local m = ui.card(p, 1206, 90, 456, 590, "MATCH CONTROL")
	ui.toggle(m, 16, 62, 424, "Auto Retry", "replay")
	ui.toggle(m, 16, 124, 424, "Auto Next", "nextStage")
	ui.toggle(m, 16, 186, 424, L("Tự rời về sảnh", "Auto leave to lobby"), "lobby")
	ui.toggle(m, 16, 248, 424, "Auto Start", "start")
	ui.toggle(m, 16, 310, 424, "Auto Skip Wave", "skip")
	ui.toggle(m, 16, 372, 424, L("Tự nhận thưởng", "Auto claim"), "claim")
	ui.toggle(m, 16, 434, 424, L("Ẩn bảng quà", "Hide reward popups"), "hideRewards")
	ui.toggle(m, 16, 496, 424, L("Cho phép chạm giả lập", "Allow virtual tap"), "virtual", L("Chỉ bật khi executor thiếu getconnections", "Only if the executor lacks getconnections"))

	local presets = ui.card(p, 266, 694, 1396, 190, "CONFIGURATION PRESETS")
	for i, item in ipairs({
		{ "⚡ Performance", function() app.enableBoost() set("noEffects", true) end },
		{ "⚖️ Balanced", function() if cfg.boost then app.toggleBoost() end set("noEffects", true) set("black", false) end },
		{ "💎 Quality", function() if cfg.boost then app.toggleBoost() end set("noEffects", false) set("black", false) end },
	}) do
		ui.action(presets, item[1], 16 + (i - 1) * 458, 66, 446, 60, item[2])
	end
	text(presets, L("FPS Boost đã bật rồi tắt thì cần vào lại game để khôi phục đồ họa.", "Rejoin to restore graphics after disabling FPS Boost."), 16, 138, 1360, 30, 16, C.secondary)
end
end)()

;(function()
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
function app.clearLearned()
	table.clear(T)
	T.place, T.buffs = {}, {}
	keep()
	app.resetSmart()
end

local function step()
	local list = units()
	local wave = app.wave()
	if cfg.autoSell and cfg.sellWave > 0 and T.sell and wave and wave >= cfg.sellWave then
		for _, unit in ipairs(list or {}) do send(T.sell, nil, unit) end
		return
	end
	turn += 1
	local limit = cfg.maxUnits * #T.place
	local canPlace = cfg.place and #T.place > 0 and (not list or #list < limit)
	local canUpgrade = cfg.upgrade and T.upgrade and list and #list > 0
	if canPlace and (turn % 2 == 1 or not canUpgrade) then
		local slot = list and attempts or attempts % limit
		local index = cfg.placeOrder == 1 and slot % #T.place + 1 or (slot // cfg.maxUnits) % #T.place + 1
		local template = T.place[index]
		local origin = find1(template, isPosition).c
		local ring = cfg.placeOrder == 1 and slot // #T.place or slot
		local offset = offsets[ring % #offsets + 1]
		send(template, Vector3.new(origin[1] + offset[1] * cfg.spacing, origin[2], origin[3] + offset[2] * cfg.spacing))
		attempts += 1
		app.smart.placed += 1
	elseif canUpgrade then
		upgradeTurn += 1
		local index = cfg.focus and (upgradeTurn - 1) // 6 or upgradeTurn - 1
		send(T.upgrade, nil, list[index % #list + 1])
		app.smart.upgraded += 1
	end
	if cfg.ability and T.ability and list and os.clock() - abilityAt >= cfg.abilityEvery then
		abilityAt = os.clock()
		for _, unit in ipairs(list) do send(T.ability, nil, unit) end
		app.smart.abilities += 1
	end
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

task.spawn(function()
	while task.wait(0.8) do
		if not app.state.learn then
			if cfg.smart then pcall(step) end
			if cfg.buff then pcall(buffStep) end
		end
	end
end)

app.builders.AutoPlay = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local p = ui.page("autoplay", "🤖 Auto Play", L("Dạy 1 lần, hub tự làm tiếp. Không có cam kết tỉ lệ thắng.", "Teach once, the hub repeats. No win-rate promises."))

	local s = ui.card(p, 266, 90, 456, 530, "SMART AUTO PLAY")
	ui.toggle(s, 16, 62, 424, "Smart Auto Play", "smart")
	local function learner(parent, x, y, w, kind, caption)
		return ui.action(parent, caption, x, y, w, 52, function() app.learnAction(kind) end, C.row)
	end
	learner(s, 16, 124, 424, "place", L("📍 Học: Đặt unit", "📍 Teach: place"))
	learner(s, 16, 186, 424, "upgrade", L("⬆️ Học: Nâng cấp", "⬆️ Teach: upgrade"))
	learner(s, 16, 248, 424, "sell", L("💰 Học: Bán", "💰 Teach: sell"))
	ui.action(s, L("🔢 Chọn ô số wave", "🔢 Pick wave label"), 16, 310, 424, 52, app.pickWave, C.row)
	ui.action(s, L("🗑 Xóa dữ liệu đã học", "🗑 Clear taught data"), 16, 372, 424, 52, app.clearLearned, C.row)
	ui.action(s, L("🚀 CHẠY AUTO PLAY", "🚀 RUN AUTO PLAY"), 16, 448, 424, 66, function()
		if #app.smart.data.place == 0 then app.notify(L("Hãy học đặt unit trước", "Teach placement first")) return end
		app.stopPlayback()
		app.resetSmart()
		app.set("play", false)
		app.set("smart", true)
		app.set("replay", true)
		app.set("start", true)
		app.setShown(false)
	end)

	local a = ui.card(p, 736, 90, 456, 530, "AUTO ABILITY / BUFF")
	ui.toggle(a, 16, 62, 424, "Auto Ability", "ability")
	learner(a, 16, 124, 424, "ability", L("✨ Học: Ability", "✨ Teach: ability"))
	ui.cycle(a, 16, 186, 424, L("Dùng ability mỗi (giây)", "Ability every (s)"), "abilityEvery", { 1, 3, 5, 8, 12, 20, 30, 60 })
	ui.toggle(a, 16, 270, 424, "Auto Buff", "buff")
	learner(a, 16, 332, 424, "buff", L("💥 Học buff (mỗi unit 1 lần)", "💥 Teach buff (per unit)"))
	ui.cycle(a, 16, 394, 424, L("Chuỗi buff mỗi (giây)", "Buff chain every (s)"), "buffEvery", { 3, 5, 8, 10, 12, 15, 20, 30 })
	text(a, L("Anime Adventures: học 3–4 unit tăng damage, đặt chu kỳ bằng thời gian buff để nối chuỗi.", "Anime Adventures: teach 3–4 damage buffers and match the interval to the buff duration."), 16, 452, 424, 68, 15, C.secondary)

	local d = ui.card(p, 1206, 90, 456, 530, "AI DASHBOARD")
	local info = text(d, "", 20, 64, 420, 450, 19)
	info.TextYAlignment = Enum.TextYAlignment.Top
	ui.live("autoplay", function()
		local data = app.smart.data
		info.Text = table.concat({
			L("Trạng thái: ", "State: ") .. (cfg.smart and L("đang chạy", "running") or L("tắt", "off")),
			"Wave: " .. tostring(app.wave() or "?"),
			L("Đã học đặt: ", "Placements taught: ") .. #data.place,
			L("Nâng / Skill / Bán: ", "Upgrade / Ability / Sell: ") .. (data.upgrade and "✔" or "✖") .. " / " .. (data.ability and "✔" or "✖") .. " / " .. (data.sell and "✔" or "✖"),
			L("Unit buff: ", "Buff units: ") .. #data.buffs,
			L("Lệnh đặt đã gửi: ", "Place calls sent: ") .. app.smart.placed,
			L("Lệnh nâng đã gửi: ", "Upgrade calls sent: ") .. app.smart.upgraded,
			L("Thắng / Thua đã thấy: ", "Wins / losses seen: ") .. app.stats.win .. " / " .. app.stats.lose,
			L("Chiến thuật: ", "Strategy: ") .. (cfg.focus and L("dồn nâng", "focus") or L("chia đều", "spread")),
			L("Nút bấm gần nhất: ", "Last click: ") .. app.stats.lastClick,
		}, "\n\n")
	end)

	local match = ui.card(p, 266, 634, 1396, 250, L("Khi hết trận", "When a match ends"))
	ui.toggle(match, 16, 64, 446, "Auto Retry", "replay")
	ui.toggle(match, 474, 64, 446, "Auto Next", "nextStage")
	ui.toggle(match, 932, 64, 446, "Auto Start", "start")
	ui.toggle(match, 16, 126, 446, "Auto Skip Wave", "skip")
	ui.toggle(match, 474, 126, 446, L("Về sảnh", "Return to lobby"), "lobby")
	ui.toggle(match, 932, 126, 446, L("Bấm nút đã chọn", "Click chosen buttons"), "clicker")
	ui.action(match, L("➕ Chọn nút game", "➕ Pick a button"), 16, 188, 446, 48, app.pickButton, C.row)
	ui.action(match, L("Xóa nút đã chọn", "Clear picked buttons"), 474, 188, 446, 48, app.clearButtons, C.row)
	ui.cycle(match, 932, 188, 446, L("Bấm lại mỗi (giây)", "Repeat every (s)"), "every", { 2, 5, 10, 30 })
end
end)()

;(function()
local TASKS = "qqhub_tasks.json"
local PROFILE = "qqhub_config_profile.json"
local tasks = app.load(TASKS) or {}
local began = os.clock()
local espFolder
local frames, lastAt, fps = 0, os.clock(), 0

local function applyProfile(data)
	if type(data) ~= "table" then return false end
	for key, value in pairs(data) do
		if app.defaults[key] ~= nil and type(value) == type(app.defaults[key]) then app.cfg[key] = value end
	end
	app.save()
	app.buildUI("mis")
	return true
end

function app.updateEsp()
	if espFolder then espFolder:ClearAllChildren() end
	if not app.cfg.esp or not app.gui then return end
	if not espFolder or espFolder.Parent ~= app.gui then espFolder = app.ui.make("Folder", {}, app.gui) end
	for _, p in ipairs(app.Players:GetPlayers()) do
		local root = p ~= app.player and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local tag = app.ui.make("BillboardGui", { Adornee = root, Size = UDim2.fromOffset(160, 20), StudsOffset = Vector3.new(0, 4, 0), AlwaysOnTop = true }, espFolder)
			app.ui.make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = p.Team and p.TeamColor.Color or Color3.fromRGB(255, 90, 90), TextStrokeTransparency = 0.3, Text = p.DisplayName }, tag)
		end
	end
end

app.builders.Mis = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local p = ui.page("mis", "⚙️ Mis", L("Config, nhiệm vụ và tiện ích", "Config, tasks and utilities"))

	local c = ui.card(p, 266, 90, 456, 794, "CONFIG")
	ui.action(c, L("💾 Lưu cấu hình", "💾 Save config"), 16, 62, 424, 52, function()
		app.notify(app.store(PROFILE, cfg) and L("Đã lưu", "Saved") or L("Không ghi được file", "Cannot write"))
	end)
	ui.action(c, "📂 Load Config", 16, 124, 424, 52, function()
		if not applyProfile(app.load(PROFILE)) then app.notify(L("Chưa có config", "No saved config")) end
	end, C.row)
	ui.action(c, "🗑 Delete Config", 16, 186, 424, 52, function()
		app.notify(pcall(delfile, PROFILE) and L("Đã xóa", "Deleted") or L("Không xóa được", "Cannot delete"))
	end, C.row)
	local box = ui.input(c, L("Dán config vào đây để Import", "Paste config here"), 16, 260, 424, 180)
	box.TextSize = 13
	box.TextWrapped = true
	box.MultiLine = true
	ui.action(c, "📥 Import", 16, 452, 206, 52, function()
		local ok, data = pcall(app.Http.JSONDecode, app.Http, box.Text)
		if not (ok and applyProfile(data)) then app.notify(L("Config không hợp lệ", "Invalid config")) end
	end, C.row)
	ui.action(c, "📤 Export", 234, 452, 206, 52, function()
		box.Text = app.Http:JSONEncode(cfg)
		pcall(setclipboard, box.Text)
		app.notify(L("Đã xuất config", "Exported"))
	end, C.row)

	local t = ui.card(p, 736, 90, 456, 794, "TASK")
	local input = ui.input(t, L("Nhiệm vụ mới", "New task"), 16, 62, 320, 48)
	local stats = text(t, "", 16, 744, 424, 30, 18, C.accent, ui.CENTER)
	local list = ui.list(t, 16, 122, 424, 560)
	local function render()
		ui.clear(list)
		local done = 0
		for _, item in ipairs(tasks) do
			if item.done then done += 1 end
			ui.button(list, (item.done and "✅ " or "⬜ ") .. item.name, 0, 0, 412, 50, C.row).Activated:Connect(function()
				item.done = not item.done
				app.store(TASKS, tasks)
				render()
			end)
		end
		stats.Text = L("Hoàn thành ", "Done ") .. done .. " / " .. #tasks
	end
	ui.action(t, "➕", 346, 62, 94, 48, function()
		if input.Text == "" then return end
		table.insert(tasks, { name = input.Text, done = false })
		input.Text = ""
		app.store(TASKS, tasks)
		render()
	end)
	ui.action(t, L("Xóa mục đã xong", "Clear finished"), 16, 690, 424, 46, function()
		for i = #tasks, 1, -1 do
			if tasks[i].done then table.remove(tasks, i) end
		end
		app.store(TASKS, tasks)
		render()
	end, C.row)
	render()

	local u = ui.card(p, 1206, 90, 456, 794, "UTILITY")
	local info = text(u, "", 20, 62, 420, 330, 18)
	info.TextYAlignment = Enum.TextYAlignment.Top
	ui.live("mis", function()
		local s = math.floor(os.clock() - began)
		info.Text = table.concat({
			"FPS Monitor: " .. fps,
			"Ping: " .. math.floor(app.player:GetNetworkPing() * 1000) .. " ms",
			"Session: " .. ("%02d:%02d:%02d"):format(s // 3600, s % 3600 // 60, s % 60),
			L("Người chơi: ", "Players: ") .. #app.Players:GetPlayers(),
			"PlaceId: " .. game.PlaceId,
			"GameId: " .. game.GameId,
			"QQ Hub " .. app.VERSION,
			L("Ảnh: ", "Images: ") .. (app.imageError and (L("lỗi ", "error ") .. app.imageError) or "OK"),
		}, "\n\n")
	end)
	ui.toggle(u, 16, 412, 424, L("ESP tên người chơi", "Player name ESP"), "esp")
	ui.toggle(u, 16, 474, 424, "Anti AFK", "afk")
	ui.toggle(u, 16, 536, 424, L("Tự vào lại khi bị kick", "Rejoin when kicked"), "rejoin")
	ui.toggle(u, 16, 598, 424, L("Tự chạy khi đổi server", "Run after teleport"), "auto")
	ui.action(u, L("🔍 Quét nút trên màn hình", "🔍 Scan buttons"), 16, 660, 424, 52, function()
		app.setShown(false)
		task.delay(1, function()
			app.scanButtons()
			app.setShown(true)
		end)
	end, C.row)
end

app.RunService.Heartbeat:Connect(function()
	frames += 1
	local now = os.clock()
	if now - lastAt >= 1 then
		fps, frames, lastAt = math.floor(frames / (now - lastAt) + 0.5), 0, now
	end
end)
end)()

;(function()
app.builders.Macro = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local lib, state = app.library, app.state
	local p = ui.page("macro", "🎬 Macro Manager", L("Bấm Ghi ngay đầu trận. Lệnh chạy đúng thứ tự, đặt unit được kiểm tra và thử lại.", "Record from match start. Steps run in order; placements are verified."))

	local left = ui.card(p, 266, 90, 560, 794, "MACRO LIBRARY")
	local search = ui.input(left, L("🔎 Tìm macro", "🔎 Search"), 16, 62, 528, 46)
	local list = ui.list(left, 16, 120, 528, 532)
	local name = ui.input(left, L("Tên macro", "Macro name"), 16, 666, 528, 46)
	local confirm = false
	local function busy()
		if state.recording then app.notify(L("Đang ghi, hãy dừng trước", "Stop recording first")) return true end
		return false
	end
	local function render()
		ui.clear(list)
		for i, m in ipairs(lib.list) do
			if m.name:lower():find(search.Text:lower(), 1, true) then
				local last = m.steps[#m.steps]
				local seconds = last and math.floor(last.d) or 0
				local b = ui.button(list, ("  %s\n  %d %s · %d:%02d · %s"):format(m.name, #m.steps, L("thao tác", "steps"), seconds // 60, seconds % 60, m.created ~= "" and m.created or "—"), 0, 0, 516, 68, i == lib.current and C.primary or C.row)
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.TextSize = 17
				b.Activated:Connect(function()
					if busy() then return end
					app.stopPlayback()
					lib.current = i
					app.saveLibrary()
					render()
				end)
			end
		end
	end
	ui.action(left, L("➕ Tạo mới", "➕ New"), 16, 726, 170, 50, function()
		if busy() then return end
		app.newMacro(name.Text)
		name.Text = ""
		render()
	end)
	ui.action(left, L("✏️ Đổi tên", "✏️ Rename"), 195, 726, 170, 50, function()
		local m = app.current()
		if m and name.Text ~= "" then
			m.name = name.Text
			name.Text = ""
			app.saveLibrary()
			render()
		end
	end, C.row)
	local remove
	remove = ui.action(left, L("🗑 Xóa", "🗑 Delete"), 374, 726, 170, 50, function()
		if busy() or not app.current() then return end
		if not confirm then
			confirm = true
			remove.Text = L("Bấm lần nữa", "Tap again")
			task.delay(3, function()
				confirm = false
				remove.Text = L("🗑 Xóa", "🗑 Delete")
			end)
			return
		end
		confirm = false
		remove.Text = L("🗑 Xóa", "🗑 Delete")
		app.stopPlayback()
		table.remove(lib.list, lib.current)
		lib.current = math.max(1, lib.current - 1)
		app.saveLibrary()
		render()
	end, C.row)

	local rec = ui.card(p, 840, 90, 822, 250, "RECORD")
	ui.action(rec, L("⏺ Ghi", "⏺ Record"), 16, 64, 190, 70, function()
		if state.recording then return end
		if not app.current() then app.newMacro(name.Text) end
		local m = app.current()
		if #m.steps > 0 then app.newMacro(m.name .. " (2)") end
		if app.startRecording() then
			render()
			app.setShown(false)
			app.notify(L("Đang ghi. Bấm 👑 để mở lại hub", "Recording. Tap 👑 to reopen"))
		end
	end, Color3.fromHex("B02A55"))
	ui.action(rec, L("⏸ Tạm dừng / Tiếp", "⏸ Pause / Resume"), 215, 64, 290, 70, app.pauseRecording, C.row)
	ui.action(rec, L("⏹ Dừng và lưu", "⏹ Stop and save"), 514, 64, 292, 70, function()
		if not state.recording then return end
		local steps = app.stopRecording()
		local m = app.current()
		m.steps = steps
		app.notify(app.saveLibrary() and (L("Đã lưu ", "Saved ") .. #steps .. L(" thao tác", " steps")) or L("Không lưu được file", "Save failed"))
		render()
	end)
	local live = text(rec, "", 20, 146, 786, 92, 18, C.accent)
	live.TextYAlignment = Enum.TextYAlignment.Top

	local play = ui.card(p, 840, 354, 822, 370, "PLAYBACK")
	ui.action(play, L("▶ Phát Macro", "▶ Play"), 16, 64, 390, 70, function()
		if app.playCurrent() then app.setShown(false) end
	end)
	ui.action(play, L("⏹ Dừng phát", "⏹ Stop"), 416, 64, 390, 70, function()
		app.set("play", false)
		app.stopPlayback()
	end, C.row)
	ui.toggle(play, 16, 146, 390, "Loop Macro", "loop")
	ui.toggle(play, 416, 146, 390, L("Tự phát mỗi trận", "Auto play each match"), "play")
	ui.cycle(play, 16, 208, 390, L("Tốc độ", "Speed"), "speed", { 0.5, 0.75, 1, 1.25, 1.5, 2 })
	ui.cycle(play, 416, 208, 390, L("Số lần lặp", "Repeat count"), "repeats", { 1, 2, 3, 5, 10, 25 })
	ui.toggle(play, 16, 270, 390, L("Đồng bộ theo wave", "Sync to wave"), "waveSync")
	ui.cycle(play, 416, 270, 390, L("Thử lại tối đa (giây)", "Retry up to (s)"), "retryFor", { 0, 20, 60, 180, 600 })

	local more = ui.card(p, 840, 738, 822, 146)
	ui.cycle(more, 16, 16, 390, L("Trễ trước tự phát", "Start delay"), "delay", { 3, 5, 8, 15, 30 })
	ui.cycle(more, 416, 16, 390, L("Nghỉ giữa vòng", "Gap between loops"), "gap", { 5, 10, 15, 30, 60, 120 })
	ui.action(more, L("↩ Xóa thao tác cuối", "↩ Remove last step"), 16, 80, 390, 50, function()
		local m = app.current()
		if m and not state.recording and #m.steps > 0 then
			table.remove(m.steps)
			app.saveLibrary()
			render()
		end
	end, C.row)
	ui.action(more, L("🔢 Chọn ô số wave", "🔢 Pick wave label"), 416, 80, 390, 50, app.pickWave, C.row)

	ui.bind(search:GetPropertyChangedSignal("Text"), render)
	ui.live("macro", function()
		local m = app.current()
		live.Text = (state.hooked and L("Hook: sẵn sàng", "Hook: ready") or L("Hook: executor không hỗ trợ ghi", "Hook: unsupported executor"))
			.. "  •  " .. L("Đang chọn: ", "Selected: ") .. (m and m.name or "—")
			.. "\n" .. (state.recording and (L("Đã ghi: ", "Captured: ") .. state.total) or state.playing and (L("Bước ", "Step ") .. state.step .. "/" .. state.total .. L("  •  lỗi: ", "  •  failed: ") .. state.failed) or L("Trạng thái: chờ", "Idle"))
			.. "  •  Wave: " .. tostring(app.wave() or "?")
	end)
	ui.live("macro", (function()
		local seen = 0
		return function()
			local m = app.current()
			local n = m and #m.steps or 0
			if n ~= seen then
				seen = n
				render()
			end
		end
	end)())
	render()
end
end)()

;(function()
local FILE = "qqhub_summon_" .. game.GameId .. ".json"
local data = app.load(FILE) or { list = {}, history = {} }
local run = 0

app.builders.Summon = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local p = ui.page("summon", "⭐ Summon Manager", L("Đứng ở banner, dạy 1 lượt quay. Hub chưa đọc được ảnh, unit và tỉ lệ của banner.", "Teach one summon at the banner. Banner art, units and rates are not read yet."))
	local selected = 1
	local left = ui.card(p, 266, 90, 620, 794, L("Banner đã học", "Taught banners"))
	local list = ui.list(left, 16, 60, 588, 600)
	local name = ui.input(left, L("Tên banner", "Banner name"), 16, 672, 588, 46)
	local function render()
		ui.clear(list)
		for i, banner in ipairs(data.list) do
			ui.button(list, banner.name .. "  •  " .. #banner.steps .. L(" lệnh", " calls"), 0, 0, 576, 56, i == selected and C.primary or C.row).Activated:Connect(function()
				selected = i
				render()
			end)
		end
	end
	ui.action(left, L("⏺ Dạy lượt quay", "⏺ Teach summon"), 16, 728, 290, 50, function()
		if app.startRecording() then
			app.setShown(false)
			app.notify(L("Quay 1 lần, rồi mở hub bấm Lưu", "Summon once, then open hub and Save"))
		end
	end)
	ui.action(left, L("💾 Lưu", "💾 Save"), 314, 728, 140, 50, function()
		if not app.state.recording then return end
		local steps = app.stopRecording()
		if #steps == 0 then app.notify(L("Chưa bắt được lệnh nào", "Nothing captured")) return end
		table.insert(data.list, { name = name.Text ~= "" and name.Text or ("Banner " .. (#data.list + 1)), steps = steps })
		selected = #data.list
		app.store(FILE, data)
		render()
	end)
	ui.action(left, L("🗑 Xóa", "🗑 Delete"), 462, 728, 142, 50, function()
		table.remove(data.list, selected)
		selected = 1
		app.store(FILE, data)
		render()
	end, C.row)

	local right = ui.card(p, 900, 90, 762, 330, "AUTO SUMMON")
	ui.cycle(right, 16, 62, 360, L("Số lượt", "Count"), "summonCount", { 1, 5, 10, 25, 50, 100 })
	ui.cycle(right, 386, 62, 360, L("Giãn cách (giây)", "Delay (s)"), "summonDelay", { 1, 2, 3, 5, 8 })
	ui.toggle(right, 16, 124, 730, L("Ẩn bảng kết quả để quay nhanh", "Hide result popups"), "hideRewards")
	local progress = text(right, "", 16, 186, 730, 36, 20, C.accent, ui.CENTER)
	ui.action(right, "▶ Auto Summon", 16, 234, 360, 70, function()
		local banner = data.list[selected]
		if not banner then app.notify(L("Hãy dạy 1 banner", "Teach a banner first")) return end
		run += 1
		local mine, total, done = run, cfg.summonCount, 0
		task.spawn(function()
			while mine == run and done < total do
				if not app.playSteps(banner.steps, { speed = 1 }) then break end
				repeat task.wait(0.2) until not app.state.playing or mine ~= run
				if mine ~= run then break end
				done += 1
				progress.Text = done .. " / " .. total
				task.wait(cfg.summonDelay)
			end
			table.insert(data.history, 1, os.date("%d/%m %H:%M") .. "  " .. banner.name .. "  × " .. done)
			data.history[31] = nil
			app.store(FILE, data)
		end)
	end)
	ui.action(right, "⏹ Stop Summon", 386, 234, 360, 70, function()
		run += 1
		app.stopPlayback()
	end, C.row)
	local hist = ui.card(p, 900, 434, 762, 450, L("Lịch sử (số lượt đã gửi)", "History (calls sent)"))
	local log = text(hist, "", 20, 62, 722, 370, 18)
	log.TextYAlignment = Enum.TextYAlignment.Top
	ui.live("summon", function() log.Text = table.concat(data.history, "\n", 1, math.min(#data.history, 14)) end)
	render()
end
end)()

;(function()
local joinedAt, startedFor, began = 0, false, os.clock()

task.spawn(function()
	while task.wait(3) do
		local cfg = app.cfg
		if cfg.kaitun then
			pcall(function()
				local entry = app.joins[cfg.kaitunJoin]
				local wave = app.wave()
				if wave then
					if not startedFor then
						startedFor = true
						if cfg.kaitunMode == 1 then
							if not app.state.playing then app.playCurrent() end
						else
							app.set("smart", true)
						end
					end
				else
					startedFor = false
					if entry and entry.place == game.PlaceId and os.clock() - joinedAt > 45 and os.clock() - began > 10 and not app.state.playing and not app.state.recording then
						joinedAt = os.clock()
						app.join(entry)
					end
				end
			end)
		else
			startedFor = false
		end
	end
end)

app.builders.Kaitun = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local p = ui.page("kaitun", "👑 Kaitun VIP", L("Chưa có hệ thống xác thực VIP nên mọi tính năng đều mở.", "No VIP authentication exists yet; everything is unlocked."))
	local badge = ui.card(p, 266, 90, 1396, 130, nil, C.gold)
	text(badge, "👑  VIP DASHBOARD", 30, 20, 700, 46, 36, C.gold)
	text(badge, L("Trạng thái VIP: chưa áp dụng (không có backend)", "VIP status: not applicable (no backend)"), 30, 74, 900, 32, 19, C.accent)

	local set = ui.card(p, 266, 236, 690, 648, "KAITUN CONFIGURATION", C.gold)
	local names = {}
	for i, entry in ipairs(app.joins) do names[i] = entry.name end
	local values = {}
	for i = 1, math.max(1, #app.joins) do values[i] = i end
	ui.cycle(set, 16, 66, 658, "Auto Farming map", "kaitunJoin", values, #names > 0 and names or { L("chưa có (tạo ở Join Map)", "none (create in Join Map)") })
	ui.cycle(set, 16, 128, 658, L("Cách đánh", "Fight with"), "kaitunMode", { 1, 2 }, { "Macro", "Smart Auto Play" })
	ui.toggle(set, 16, 190, 658, "Auto Upgrade", "upgrade")
	ui.toggle(set, 16, 252, 658, "Auto Next (Auto Progress)", "nextStage")
	ui.toggle(set, 16, 314, 658, "Auto Retry (Farm)", "replay")
	ui.toggle(set, 16, 376, 658, L("Về sảnh sau trận", "Lobby after match"), "lobby")
	ui.toggle(set, 16, 438, 658, L("Auto Quest: tự nhận thưởng", "Auto Quest: claim only"), "claim")
	ui.action(set, "▶ START KAITUN", 16, 520, 322, 80, function()
		app.set("start", true)
		app.set("auto", true)
		if not cfg.nextStage and not cfg.lobby then app.set("replay", true) end
		app.set("kaitun", true)
		app.setShown(false)
	end, Color3.fromHex("B07A12"))
	ui.action(set, "⏹ STOP", 352, 520, 322, 80, function()
		app.set("kaitun", false)
		app.set("smart", false)
		app.stopPlayback()
	end, C.row)

	local track = ui.card(p, 970, 236, 692, 648, "PROGRESS TRACKER / SESSION", C.gold)
	local info = text(track, "", 24, 70, 644, 550, 22)
	info.TextYAlignment = Enum.TextYAlignment.Top
	ui.live("kaitun", function()
		local s = math.floor(os.clock() - began)
		info.Text = table.concat({
			"Kaitun: " .. (cfg.kaitun and L("đang chạy", "running") or L("tắt", "off")),
			L("Thời gian phiên: ", "Session: ") .. ("%02d:%02d:%02d"):format(s // 3600, s % 3600 // 60, s % 60),
			"Wave: " .. tostring(app.wave() or "?"),
			L("Thắng đã thấy: ", "Wins seen: ") .. app.stats.win,
			L("Thua đã thấy: ", "Losses seen: ") .. app.stats.lose,
			L("Nút đã bấm: ", "Buttons pressed: ") .. app.stats.clicks,
		}, "\n\n")
	end)
end
end)()

;(function()
app.builders.Settings = function()
	local ui, L, cfg = app.ui, app.L, app.cfg
	local C, text = ui.C, ui.text
	local p = ui.page("settings", L("🔧 Cài đặt", "🔧 Settings"), L("Tùy chỉnh trải nghiệm", "Customize your experience"))
	local f = ui.card(p, 266, 90, 1396, 560)
	text(f, "Theme", 30, 24, 300, 46, 22)
	ui.action(f, "Dark ✔", 340, 24, 180, 46, function() end)
	ui.action(f, L("Light (chưa có)", "Light (n/a)"), 532, 24, 220, 46, function() app.notify(L("Chưa làm giao diện sáng", "Light theme not built yet")) end, C.dark)
	ui.action(f, L("Auto (chưa có)", "Auto (n/a)"), 764, 24, 220, 46, function() app.notify(L("Chưa làm chế độ Auto", "Auto theme not built yet")) end, C.dark)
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
end)()

;(function()
app.builders.About = function()
	local ui, L = app.ui, app.L
	local C, text = ui.C, ui.text
	local p = ui.page("about", L("ℹ️ Thông tin", "ℹ️ About"), "QQ Hub")
	local f = ui.card(p, 266, 90, 1396, 794)
	ui.art(f, "main.png", 0, 300, 240, 250, 60, 40, 240, 250, 24, 3)
	for i, row in ipairs({
		{ "Version", app.VERSION },
		{ "Developer", "QQ Team" },
		{ L("Game hỗ trợ", "Supported games"), L("Game thủ thành dùng Remote (chưa xác nhận từng game)", "Remote-based tower defense (not verified per game)") },
		{ "Changelog", L("Xem ở mục Lobby", "See the Lobby page") },
		{ "Community", "github.com/zzollyan/QQ-Hub" },
		{ "Feedback", "github.com/zzollyan/QQ-Hub/issues" },
	}) do
		text(f, row[1], 340, 40 + (i - 1) * 56, 260, 46, 22, C.secondary)
		text(f, row[2], 610, 40 + (i - 1) * 56, 760, 46, 20)
	end
	local function copy(value)
		app.notify(pcall(setclipboard, value) and L("Đã sao chép", "Copied") or L("Không sao chép được", "Cannot copy"))
	end
	ui.action(f, L("📋 Sao chép script", "📋 Copy script"), 40, 420, 640, 70, function()
		copy('loadstring(game:HttpGet("' .. app.BASE_URL .. 'QQHub.lua"))()')
	end)
	ui.action(f, L("✈️ Sao chép link phản hồi", "✈️ Copy feedback link"), 700, 420, 640, 70, function()
		copy("https://github.com/zzollyan/QQ-Hub/issues")
	end, C.row)
end
end)()

;(function()
local splash = Instance.new("ScreenGui")
splash.Name = "QQHubLoading"
splash.DisplayOrder = 1000000
if not pcall(function() splash.Parent = gethui and gethui() or game:GetService("CoreGui") end) then
	splash.Parent = app.player:WaitForChild("PlayerGui")
end
local loading = Instance.new("TextLabel")
loading.AnchorPoint = Vector2.new(0.5, 0.5)
loading.Position = UDim2.fromScale(0.5, 0.5)
loading.Size = UDim2.fromOffset(320, 80)
loading.BackgroundColor3 = Color3.fromHex("160D2B")
loading.TextColor3 = Color3.fromHex("E5B5FF")
loading.Font = Enum.Font.GothamBold
loading.TextSize = 22
loading.Text = "👑 QQ Hub  •  Loading..."
loading.Parent = splash

local ok, err = pcall(app.buildUI, "home")
if ok then
	splash:Destroy()
else
	loading.Size = UDim2.fromOffset(520, 160)
	loading.TextWrapped = true
	loading.Text = "QQ Hub error: " .. tostring(err)
	shared.QQHub = nil
end

app.applyScreen()
if app.cfg.boost then app.enableBoost() end
if app.cfg.noEffects then app.setEffects(true) end
if app.cfg.play then app.restartMacro() end
end)()
