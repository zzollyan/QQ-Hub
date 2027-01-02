local LOG = "qqhub_log.txt"
app.log_ = {}
app.errorCount = 0
app.lastError = nil
local dirty = false
function app.log(level, message)
	local line = os.date("%d/%m %H:%M:%S") .. " [" .. level .. "] " .. tostring(message)
	table.insert(app.log_, 1, line)
	app.log_[121] = nil
	if level == "ERROR" then
		app.errorCount += 1
		app.lastError = tostring(message)
	end
	dirty = true
end
function app.safe(name, fn, ...)
	local result = table.pack(pcall(fn, ...))
	if not result[1] then
		app.log("ERROR", name .. ": " .. tostring(result[2]))
		return false, result[2]
	end
	return table.unpack(result, 1, result.n)
end
task.spawn(function()
	while task.wait(10) do
		if dirty then
			dirty = false
			pcall(writefile, LOG, table.concat(app.log_, "\n"))
		end
	end
end)
