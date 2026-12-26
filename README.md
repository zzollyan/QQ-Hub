# QQ Hub v0.2.1

Hub Roblox: FPS Boost, treo máy, macro thủ thành, ESP, Teleport.

## Cấu trúc

```
QQ-Hub/
├── QQHub.lua
├── assets/
│   ├── banner.jpg
│   ├── logo.png
│   └── avatar.png
└── README.md
```

## Cài đặt

Cách 1 (thủ công): chép cả thư mục `QQ-Hub` vào thư mục `workspace` của executor, rồi chạy `QQHub.lua`.

Cách 2 (tự tải ảnh):

1. Đưa thư mục lên một repo GitHub công khai.
2. Sửa dòng đầu của `QQHub.lua`, thay `TEN_USER` và `TEN_REPO`:

```lua
local BASE_URL = "https://raw.githubusercontent.com/TEN_USER/TEN_REPO/main/"
```

3. Chạy `QQHub.lua`. Ảnh còn thiếu sẽ được tải vào `workspace/QQ-Hub/assets`.

`BASE_URL` phải trỏ tới thư mục chứa `assets`.

## Điều khiển

- Nút `QQ` hoặc `RightShift`: ẩn, hiện menu.
- Kéo phần đầu bảng để di chuyển.

## Yêu cầu executor

- `loadstring`
- `writefile`, `readfile`, `isfile`: lưu cài đặt và macro
- `getcustomasset`: hiện ảnh
- `isfolder`, `makefolder`: tự tải ảnh
- `hookmetamethod`, `getnamecallmethod`, `checkcaller`: ghi macro
- `queue_on_teleport`: tự chạy khi chuyển server

## Lưu ý

Macro, ESP và Teleport vi phạm điều khoản Roblox và có thể khiến tài khoản bị ban.
