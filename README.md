# Đêm Nguyện 🏮

Game roguelike sinh tồn (survivor-like) 3D góc nhìn từ trên xuống, lấy cảm hứng từ văn hoá dân gian Việt Nam. Bạn vào vai người canh đêm, cầm đèn lồng và bùa chú chống lại lũ ma quỷ kéo đến mỗi lúc một đông. Mỗi lượt chơi kéo dài khoảng 10-15 phút, độ khó tăng dần theo thời gian và từng đợt quái.

> Dự án cá nhân, đang phát triển. Làm bằng **Godot 4.8** và **GDScript**.

## Tính năng chính
- Vũ khí tự bắn, nhiều kỹ năng chủ động, vật phẩm bị động có cấp độ.
- Lên cấp chọn thẻ nâng cấp, có Đổi / Bỏ qua / Loại bỏ thẻ.
- Tiến hoá vũ khí: vũ khí cấp tối đa + vật phẩm đi cặp, mở rương là tiến hoá.
- Hệ hệ phái (trait) và bộ vật phẩm cho thưởng theo mốc 2/4/6.
- Quái tinh anh, đám đông bất chợt, trùm "Ma Chúa" mỗi 5 phút, thắng khi sống đủ 12 phút.
- Bản đồ sinh ngẫu nhiên: hồ nước, bãi đá, chướng ngại.
- Tiến trình lâu dài: vàng, cửa hàng nâng cấp vĩnh viễn, nhiều nhân vật, bộ sưu tập, thành tựu, chọn độ khó.
- Giao diện phong cách mực tàu, giấy dó, ấn đỏ; âm thanh tự tổng hợp bằng code.

## Điều khiển
| Phím | Tác dụng |
|---|---|
| W A S D / mũi tên | Di chuyển |
| Space | Lướt (dash) |
| Q, E, R, F, G, C, V, Z | Kỹ năng chủ động (tuỳ kỹ năng đã có) |
| 1-4 | Chọn thẻ khi lên cấp |
| Tab | Xem hệ phái và bộ vật phẩm đang kích hoạt |
| Esc | Tạm dừng |
| F1 | Bảng chỉnh thông số (debug) |

## Cách chạy
1. Cài [Godot 4.8](https://godotengine.org/download) (bản thường, không cần .NET).
2. Tải project này về: `git clone https://github.com/DuyLuong0406/dem-nguyen.git`
3. Mở Godot, bấm **Import**, chọn file `project.godot` trong thư mục vừa tải.
4. Bấm **F5** để chơi.

## Cấu trúc thư mục
| Thư mục | Nội dung |
|---|---|
| `scripts/` | Toàn bộ mã GDScript (người chơi, quái, vũ khí, kỹ năng, giao diện...) |
| `scenes/` | Các scene Godot |
| `assets/` | Mô hình 3D (.glb), biểu tượng SVG và script Blender tạo ra chúng |
| `fonts/` | Phông chữ Be Vietnam Pro và Dancing Script (giấy phép OFL) |
| `sounds/` | Âm thanh thay thế (nếu có) |
| `docs/` | Tài liệu kiến trúc, lộ trình và thiết kế |

## Tài liệu
- [Danh sách cập nhật](CHANGELOG.md)
- [Lộ trình phát triển](docs/roadmap.md)
- [Kiến trúc hệ thống](docs/architecture.md)
