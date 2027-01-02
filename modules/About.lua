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
