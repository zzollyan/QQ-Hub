import pathlib
root = pathlib.Path(__file__).parent
order = ["Core", "Logger", "Boost", "Engine", "Clicker", "Scout", "UI", "Notifications", "Navigation", "Home", "JoinMap", "Teleport", "Lobby", "Gameplay", "Automation", "AutoPlay", "StrategyManager", "GameProfiles", "SessionManager", "Mis", "Macro", "Summon", "Kaitun", "Settings", "About", "Main"]
out = ["local app = {}\n"]
for name in order:
    body = (root / "modules" / f"{name}.lua").read_text()
    if name == "Core":
        out.append(body)
    else:
        out.append(f"\n;(function()\n{body}end)()\n")
(root / "QQHub.lua").write_text("".join(out))
