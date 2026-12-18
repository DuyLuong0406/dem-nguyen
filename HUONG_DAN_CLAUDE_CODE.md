# Hướng dẫn dùng Claude Code cho project Godot

## 1. Cài đặt

1. Giải nén toàn bộ vào **thư mục gốc project** (cùng chỗ với `project.godot`). Nếu đã có `CLAUDE.md` cũ thì **thay** bằng file mới (bản cũ dài, tốn token mỗi lượt). Nếu đã có `.gitignore` thì gộp nội dung vào.
2. Mở `.claude/agents/godot-tester.md`, thay **cả hai** chỗ `<GODOT_PATH>` (dòng "Godot executable" và dòng lệnh chạy) bằng đường dẫn file chạy Godot của bạn. Ví dụ Windows: `C:/Godot/Godot_v4.8-stable_win64_console.exe` (dùng dấu `/`; trên Windows nên dùng bản **console** để thấy được lỗi).
3. Mở lại Claude Code trong thư mục project (agent mới chỉ được nhận khi mở phiên mới).
4. Kiểm tra: gõ `/context` để thấy `CLAUDE.md` đã nạp. Hỏi thử "có những agent nào trong project?".
5. Nên khởi tạo Git: nhờ Claude "khởi tạo git cho project và commit lần đầu". Agent review dùng `git diff`.

## 2. Các agent và khi nào dùng

| Agent | Model | Làm gì | Khi nào |
|---|---|---|---|
| `godot-tester` | Haiku (rẻ) | Chạy Godot headless, chỉ trả về lỗi | Sau mỗi lần sửa code (Claude tự gọi) |
| `godot-reviewer` | Sonnet | Soát lỗi trong phần code vừa đổi | Khi xong một tính năng, trước khi commit |
| `game-designer` | Sonnet | Viết bản thiết kế vào `docs/design/` | Trước một hệ thống lớn (boss, tiến hóa vũ khí...) |
| `Explore` | Haiku (rẻ) | Tìm code trong nhiều file, chỉ trả vị trí | Khi phải tìm khắp project |

Vì sao tiết kiệm: agent làm việc "ồn ào" (đọc log, quét nhiều file) trong ngữ cảnh riêng, chỉ gửi về vài dòng kết quả. Phiên chính không bị phình to. Agent rẻ dùng Haiku; `godot-tester` và `Explore` không nạp `CLAUDE.md` để bớt thêm token.

Lưu ý: mỗi lần gọi agent tốn một khoản "khởi động". Với việc nhỏ (sửa 1-2 file), để phiên chính tự làm thì rẻ hơn. `CLAUDE.md` đã dặn Claude điều này.

## 3. Thói quen tiết kiệm token (quan trọng nhất)

Token tốn chủ yếu vì **ngữ cảnh dài**: mỗi tin nhắn gửi lại toàn bộ lịch sử phiên. Vì vậy:

1. **Một tác vụ, một phiên.** Xong việc thì gõ `/clear`.
2. **Dừng giữa chừng?** Gõ `/handoff` (lưu trạng thái vào `docs/handoff.md`), rồi `/clear`. Phiên mới: "tiếp tục từ docs/handoff.md".
3. **Phiên dài nhưng vẫn cần ngữ cảnh?** Dùng `/compact` kèm chỉ dẫn, ví dụ: `/compact giữ lại quyết định về boss và lỗi chưa sửa`.
4. **Claude đi sai hướng?** Dùng `/rewind` quay về trước đó, thay vì nhắn qua lại nhiều lượt để sửa.
5. **Chọn model:** Sonnet cho việc hằng ngày. Chỉ dùng Opus cho thiết kế hệ thống lớn hoặc lỗi khó.
6. **Nêu tên file và hàm cụ thể.** Tránh "xem toàn bộ project rồi...".
7. **Dán lỗi gọn:** chỉ dòng lỗi và dòng `at:`, không dán cả log.
8. **Tính năng lớn:** bật chế độ Plan trước, duyệt kế hoạch rồi mới cho viết code. Từ chối một kế hoạch rẻ hơn nhiều so với từ chối cả đống code.
9. **Theo dõi:** `/usage` xem mức dùng, `/context` xem cái gì đang chiếm ngữ cảnh.

Các file cho Claude đọc (`CLAUDE.md`, agent, `docs/`) viết bằng tiếng Anh vì tiếng Việt tốn token hơn đáng kể. Claude vẫn luôn trả lời bạn bằng tiếng Việt.

## 4. Mẫu câu lệnh

**Bắt đầu phiên đầu tiên (chỉ một lần):**
> Đọc docs/architecture.md, đối chiếu nhanh với code thật (chỉ grep, không đọc hết file). Liệt kê tối đa 5 chỗ code khác với tài liệu và sửa tài liệu cho khớp.

**Tính năng nhỏ:**
> Trong `scripts/enemy.gd`, cho Ma trơi đổi hướng ngẫu nhiên mỗi 2 giây. Thêm thông số vào menu F1. Không đụng file khác.

**Tính năng lớn (theo lộ trình):**
> Dùng game-designer viết spec cho giai đoạn 4 (boss + rương). Chỉ viết spec, chưa code.

rồi sau khi đọc và đồng ý spec:
> Làm bước 1 trong docs/design/stage-4-boss.md. Xong thì chạy godot-tester.

**Sửa lỗi:**
> Lỗi: `scripts/player.gd:212 - Invalid access to property 'level'`. Xảy ra khi bấm "Gỡ" vũ khí trong menu F1. Sửa tối thiểu, không refactor.

**Cân bằng game:**
> Trâu ma quá trâu ở đợt 6. Đề xuất 2 phương án chỉnh số trong ENEMY_TYPES, mỗi phương án 1 dòng. Chưa sửa.

**Kết thúc tính năng:**
> Chạy godot-reviewer. Sửa các mục [BUG]. Cập nhật docs/roadmap.md rồi commit.

## 5. Cấu trúc bộ cài

```
CLAUDE.md                  Quy tắc ngắn, nạp mỗi phiên
docs/architecture.md       Kiến trúc chi tiết, chỉ đọc khi cần
docs/roadmap.md            Tiến độ + lộ trình
docs/design/               Nơi game-designer ghi spec
.claude/agents/            4 agent
.claude/skills/handoff/    Lệnh /handoff
.claude/settings.json      Chặn đọc .godot/, *.import, *.uid (rác, tốn token)
.gitignore
```
