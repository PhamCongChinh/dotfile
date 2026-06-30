# Cheatsheet - PowerShell Profile

Danh sách các lệnh/hàm có sẵn sau khi cài profile bằng [Setup-PSProfile.ps1](Setup-PSProfile.ps1).

Profile dùng chung cho **cả Windows PowerShell 5.1 lẫn PowerShell 7**, và chạy được dù mở terminal kiểu nào (console, terminal trong VS Code, ISE...). Lý do: profile được ghi vào file `profile.ps1` (loại "CurrentUserAllHosts") trong `Documents\WindowsPowerShell\` (cho 5.1) và `Documents\PowerShell\` (cho PowerShell 7) — loại file này tự nạp bất kể bạn mở shell bằng cách nào, khác với file `Microsoft.PowerShell_profile.ps1` (chỉ nạp khi mở đúng 1 kiểu terminal cụ thể).

## Cài đặt / quản lý profile

| Lệnh | Tác dụng |
|---|---|
| `.\Setup-PSProfile.ps1` | Tạo lại / ghi đè profile cho cả PowerShell 5.1 và PowerShell 7 (nếu máy có cài), tự backup bản cũ trước khi ghi |
| `reload` | Nạp lại profile vào phiên hiện tại (tương đương `. $PROFILE`) |
| `editprofile` | Mở file profile bằng Notepad để chỉnh sửa |

## Điều hướng thư mục

| Lệnh | Tác dụng |
|---|---|
| `..` | Lùi lên 1 cấp thư mục |
| `...` | Lùi lên 2 cấp thư mục |
| `....` | Lùi lên 3 cấp thư mục |
| `home` | Về thư mục home (`$HOME`) |
| `mkcd <thư mục>` | Tạo thư mục mới rồi `cd` vào luôn |
| `z` | Liệt kê top 10 thư mục hay ghé nhất (tự ghi nhớ theo tần suất dùng) |
| `z <từ khóa>` | Nhảy nhanh tới thư mục khớp từ khóa, hay dùng nhất sẽ được ưu tiên |

## Liệt kê file

| Lệnh | Tác dụng |
|---|---|
| `ll` | `Get-ChildItem` dạng bảng, căn chỉnh đẹp |
| `la` | Giống `ll` nhưng hiện cả file/thư mục ẩn |
| `touch <file>` | Tạo file mới, hoặc cập nhật thời gian sửa nếu file đã có |

## Thông tin hệ thống / mạng

| Lệnh | Tác dụng |
|---|---|
| `sysinfo` | Xem nhanh hệ điều hành, CPU, RAM đang dùng, dung lượng các ổ đĩa |
| `myip` | Xem IP public (gọi ra `api.ipify.org`, cần internet) |
| `which <lệnh>` | Tìm đường dẫn thực thi của 1 lệnh/cmdlet |
| `uptime` | Máy đã chạy (không restart) bao lâu rồi |
| `battery` | Xem % pin còn lại (laptop); báo không có pin nếu là desktop |
| `du [thư mục]` | Tổng dung lượng (MB) của thư mục, mặc định là thư mục hiện tại |
| `zip <nguồn> <đích.zip>` | Nén file/thư mục thành .zip |
| `unzip <file.zip> [đích]` | Giải nén file .zip, mặc định giải vào thư mục hiện tại |

## Git shortcuts & tìm kiếm

| Lệnh | Tác dụng |
|---|---|
| `gs` | `git status` |
| `gpull` | `git pull` |
| `gpush` | `git push` |
| `gadd [đường dẫn...]` | `git add`, không truyền gì thì add tất cả (`.`) |
| `gcmt "nội dung"` | `git commit -m "nội dung"` |
| `glog` | Xem 20 commit gần nhất dạng rút gọn, có graph |
| `ff <từ khóa>` | Tìm file theo tên (đệ quy) trong thư mục hiện tại |
| `grep <từ khóa> [thư mục]` | Tìm nội dung chứa từ khóa trong các file (đệ quy), mặc định thư mục hiện tại |

> Lưu ý: không đặt tên là `gc`/`gp` vì đó là alias có sẵn của PowerShell (`Get-Content`/`Get-ItemProperty`), đặt tên trùng sẽ bị PowerShell ưu tiên alias cũ và hàm git không chạy.

## Năng suất hàng ngày

| Lệnh | Tác dụng |
|---|---|
| `cb <chữ>` | Copy chuỗi vào clipboard. Cũng dùng được kiểu pipeline: `ls \| cb` |
| `pb` | Dán (in ra) nội dung đang có trong clipboard |
| `note "nội dung"` | Ghi nhanh 1 dòng ghi chú kèm timestamp vào `~\notes.txt` |
| `notes` | Xem toàn bộ ghi chú đã lưu |
| `genpass` | Tạo mật khẩu ngẫu nhiên 16 ký tự (chữ + số + ký hiệu) |
| `genpass -Length 24` | Tạo mật khẩu ngẫu nhiên với độ dài tùy chỉnh |
| `hash <file>` | Tính checksum SHA256 của file |
| `hash <file> -Algorithm MD5` | Tính checksum theo thuật toán khác |

## Prompt - đọc thông tin trên dòng nhắc lệnh

Định dạng: `[user@máy] [ADMIN nếu có] [HH:mm:ss] [đường dẫn] [nhánh git nếu có] [thời gian chạy nếu ≥1s]`

| Phần | Ý nghĩa |
|---|---|
| `[ADMIN]` màu đỏ | Terminal đang chạy quyền Administrator |
| `nhánh-git` | Tên nhánh git hiện tại; có dấu `*` nếu đang có thay đổi chưa commit |
| `[X.Xs]` | Lệnh vừa chạy mất bao lâu (chỉ hiện khi ≥ 1 giây) |
| `>` xanh / đỏ | Lệnh trước đó chạy thành công (xanh) hay lỗi (đỏ) |

## Phím tắt khi gõ lệnh (PSReadLine)

| Phím | Tác dụng |
|---|---|
| `↑` / `↓` | Tìm trong lịch sử theo những gì đã gõ (không phải toàn bộ lịch sử) |
| `Tab` | Mở menu gợi ý hoàn thành lệnh/đường dẫn |

## Ghi chú

- Toàn bộ chỉ dùng tính năng có sẵn của Windows 10 + PowerShell, **không cần cài thêm module/phần mềm**.
- Dữ liệu thư mục cho lệnh `z` lưu tại `~/.ps_zdirs.json`.
- Nếu PowerShell chặn chạy script, chạy 1 lần (không cần admin):
  ```powershell
  Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
  ```
- Comment trong các file `.ps1` (profile script) viết bằng tiếng Anh để tránh lỗi vỡ mã hóa ký tự khi PowerShell 5.1 đọc file không có BOM; riêng file cheatsheet này giữ tiếng Việt có dấu.
