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
	local owner = options.owner or "macro"
	if state.playing and state.owner ~= owner and not options.force then
		app.log("WARN", owner .. " skipped, busy: " .. tostring(state.owner))
		return false
	end
	state.owner = owner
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
			table.insert(library.list, { name = "Old macro " .. i, created = "", steps = old })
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
	return app.playSteps(m.steps, { owner = "macro", force = true, speed = cfg.speed, repeats = cfg.repeats, loop = cfg.loop, waveSync = cfg.waveSync })
end
function app.restartMacro()
	if state.recording or not app.cfg.play then return end
	app.stopPlayback()
	local mine = state.token
	task.delay(app.cfg.delay, function()
		if state.token == mine and app.cfg.play then app.playCurrent() end
	end)
end
