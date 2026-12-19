# Store listing

Mỗi file `<mã ngôn ngữ>.md` chứa nội dung để dán vào Google Play Console và App Store Connect. Chỉ dán phần trong khối `text`. Bản gốc là `en-US.md`. Mọi dữ kiện trong đó đã đối chiếu với code và spec:

- Số Level và kích thước theo `assets/levels/stage_*.json` (20 màn 3x3, 30 màn 4x4, 30 màn 5x5).
- Kích thước câu đố hằng ngày theo `packages/puzzle_core/lib/src/daily.dart`.
- Kiểu vỏ và điều kiện mở theo `lib/features/shell/`.
- Album theo `lib/features/toy_box/albums.dart`.
- Giới hạn bản miễn phí (3 Gợi ý, 1 ảnh mới mỗi ngày) theo `lib/core/config.dart`.
- Quyền lợi Bản đầy đủ theo các chuỗi `fullVersion*` trong ARB.

Khi app đổi tính năng, giới hạn bản miễn phí hay quyền lợi Bản đầy đủ, sửa `en-US.md` trước rồi sửa `vi.md`. Nếu thay đổi chạm tới dữ liệu app thu thập, sửa cả [privacy-answers.md](privacy-answers.md) và `docs/legal/`.

## Giới hạn

| Store | Trường | Tối đa | `en-US` | `vi` |
|---|---|---|---|---|
| Google Play | Tên ứng dụng | 30 ký tự | 24 | 27 |
| Google Play | Mô tả ngắn | 80 ký tự | 77 | 78 |
| Google Play | Mô tả đầy đủ | 4000 ký tự | 1980 | 2045 |
| App Store | Name | 30 ký tự | 24 | 27 |
| App Store | Subtitle | 30 ký tự | 26 | 27 |
| App Store | Promotional text | 170 ký tự | 139 | 136 |
| App Store | Keywords | 100 ký tự (giữ dưới 100 byte) | 93 | 72 ký tự, 98 byte |
| App Store | Description | 4000 ký tự | 2038 | 2116 |

Keywords của App Store được tính theo byte UTF-8 ở một số trường hợp, nên bản `vi` được giữ dưới 100 byte. Sửa từ khoá thì phải đếm lại.

## Trạng thái duyệt

- `en-US`, `vi`: sẵn sàng đăng.
- Từ khoá chọn theo spec (mục Risks: "retro", "childhood", "tuổi thơ", "đồ chơi xưa") và hiểu biết về thị trường, chưa đối chiếu với dữ liệu tìm kiếm thật trên hai store.

## Quy tắc nội dung

- Hướng tới người lớn nhớ món đồ chơi thời thơ ấu. Không dùng hình ảnh hay lời lẽ nhắm vào trẻ em. Độ tuổi 13+ được khai trong form của store, xem [privacy-answers.md](privacy-answers.md).
- Chỉ nêu tính năng có trong bản 1.0. Không nhắc tính năng của 1.1 hay 1.2 (Challenge, thông báo, bảng xếp hạng, 6x6).
- Không nêu giá Bản đầy đủ vì giá khác nhau theo từng nước.
- Không dùng emoji, không dùng "best", "#1", "top" hay lời so sánh với app khác.
- Từ khoá trong App Store Keywords không lặp lại từ đã có trong Name và Subtitle, vì Apple đã tự lập chỉ mục các từ đó.

## Điểm cần người duyệt xem

- "Hint" trong mô tả nói Gợi ý cho thấy "vài bước tiếp theo". Code hiện dẫn 5 bước (`AppConfig.hintSlides`). Nếu đổi thành 1 bước thì phải sửa câu này.
- Câu "Ads never appear during a Game" và "the same for every player" dựa trên spec. Bảng xếp hạng chưa có, nên không câu nào hứa so điểm với người khác.
- Câu về tranh chưa giải bị làm mờ khớp với `album_screen.dart` (blur và lớp tối). Spec gọi là "silhouette", nhưng code không vẽ hình bóng. Nếu đổi giao diện thì phải sửa câu này.

## Từ khoá theo ngôn ngữ

| File | Từ khoá |
|---|---|
| `en-US.md` | sliding puzzle, slide puzzle, 15 puzzle, tile puzzle, retro toy, childhood, nostalgia, photo puzzle, daily puzzle, brain game |
| `vi.md` | xếp hình, xếp hình trượt, trò chơi xếp hình, tuổi thơ, đồ chơi xưa, hoài niệm, ghép tranh, xếp số 15, câu đố mỗi ngày, trò chơi trí tuệ |
