# QQ Hub v2.0.0

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/zzollyan/QQ-Hub/main/QQHub.lua"))()
```

## Files

- `QQHub.lua`: bundled script, generated from `modules/` with `python3 build.py`. Do not edit it directly.
- `assets/main.png`, `assets/cards.png`: UI images.
- `version.json`: update notice shown on the Lobby page.
- `vip.json` (optional): restrict Kaitun by UserId or Game Pass. Without it, Kaitun is open to everyone.

```json
{"users": [123456789], "gamepass": 0}
```

## Features

- English UI by default; Vietnamese can be selected in Settings.
- Automation Engine: Start, Pause, Resume, Stop, Restart, actions-per-minute limit, error recovery.
- Strategy Manager and per-game profiles.
- Macro, Smart Auto Play, guided teaching, Join Map, Summon, Quest.
- Kaitun: task list, priorities, progress, history.
- Session Manager: profiles and session status. No automated account login.
- Executor check on the Logs page.

## Limitations

- Not yet tested inside Roblox, only in a mock environment.
- Smart Auto Play must be taught once in each game.
- The VIP check runs on the client and can be bypassed.
- Summon skip works only when the game has a clickable Skip button or label.

## Multi-device session sync (optional)

1. Go to console.firebase.google.com, create a project and open Realtime Database.
2. Rules:

```json
{"rules": {"sessions": {".read": true, ".write": true}}}
```

3. Paste the database URL into the Sessions page on each device.

These rules let anyone who knows the URL read and write `sessions` (account name, game, status, errors). Do not share the URL and do not store other data in this database.

Use only in games and on accounts where you are allowed to. Automation may break a game's rules.
