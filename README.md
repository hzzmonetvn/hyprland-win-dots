# hyprland-win-dots

Backup cấu hình **Hyprland 0.57.x** + **Illogical Impulse (Quickshell)** + **Kitty** tối ưu theo trải nghiệm cửa sổ kiểu Windows 10/11, kèm script cài đặt 1 dòng.

## Cài đặt nhanh (1 dòng)

```bash
curl -fsSL https://raw.githubusercontent.com/hzzmonetvn/hyprland-win-dots/main/install.sh | bash
```

Hoặc clone thủ công:

```bash
git clone https://github.com/hzzmonetvn/hyprland-win-dots.git
cd hyprland-win-dots
./install.sh
```

## Yêu cầu hệ thống

- Arch Linux / CachyOS (hoặc distro tương đương)
- `hyprland` (nhánh `0.57.x` được pin commit `hyprbars` sẵn; các phiên bản khác dùng nhánh mặc định của `hyprland-plugins`)
- `base-devel`, `git`, `jq`, `python`, `pkgconf`
- (Tùy chọn cho shell/bar) Quickshell Illogical Impulse (`~/.config/quickshell/ii`)

Trên Arch/CachyOS:

```bash
sudo pacman -S --needed base-devel git jq python hyprland pkgconf
```

## Tính năng đã cấu hình

1. **Thanh tiêu đề kiểu Windows (`hyprbars`)**
   - Nút `─` (thu nhỏ xuống `special:special`), `□` (phóng to giữ taskbar), `✕` (đóng app), nền hơi trong suốt `rgba(1e1e24b8)`.
   - Kéo thanh tiêu đề để di chuyển, double-click thanh tiêu đề để phóng to/thu nhỏ.
   - Đã kèm [patch-barDeco.py](plugins/hyprbars/patch-barDeco.py) cắt render bằng `barClipRegion` (`28px`) giúp cửa sổ trong suốt như Kitty không bị dải đen `54px` ở phần đầu.
2. **Aero Snap native (`aerosnap`)**
   - Kéo cửa sổ chạm cạnh trái/phải → chia đôi màn hình (1/2).
   - Kéo chạm cạnh trên → phóng to (`maximized`).
   - Kéo vào 4 góc → chia 1/4 màn hình, kèm khung xanh mờ xem trước trước khi thả chuột.
3. **Điều khiển cửa sổ tự do như Windows**
   - Mặc định mọi cửa sổ ở chế độ `floating`, click để focus (`follow_mouse = 2`), dễ nắm viền/góc đổi kích thước (`extend_border_grab_area = 14`), tự hít cạnh (`general.snap`).
   - Phím tắt:
     - `Alt + F4`: Đóng cửa sổ
     - `Alt + Tab` / `Alt + Shift + Tab`: Chuyển cửa sổ
     - `Super + ↑`: Phóng to / khôi phục
     - `Super + ↓`: Khôi phục / thu gọn cửa sổ bị tràn hoặc thu nhỏ xuống scratchpad
     - `Super + ←` / `Super + →`: Snap nửa trái / nửa phải màn hình
     - `Super + S`: Mở/ẩn các cửa sổ đang thu nhỏ
     - `Super + F`: Fullscreen tràn viền
     - `Super + Alt + Space`: Chuyển đổi Floating / Tiling
4. **Illogical Impulse & Kitty**
   - Tắt mở sidebar khi rê chuột vào góc trên (`sidebar.cornerOpen.enable = false`).
   - Bật thanh trượt độ sáng & âm lượng trong bảng thông báo (`SidebarRight`), đặt ngay dưới nhóm nút Wi-Fi/Bluetooth và trên phần thông báo.
   - Cấu hình Kitty nền trong suốt (`background_opacity 0.7`, `no_blur = true`).

## Sao lưu & khôi phục

Khi chạy `install.sh`, toàn bộ cấu hình hiện có sẽ tự động được sao lưu vào `~/.config-backup-YYYYMMDD-HHMMSS/` trước khi ghi đè.
