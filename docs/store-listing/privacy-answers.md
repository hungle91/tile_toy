# Bản nháp Play Data safety, App Store privacy labels và khai báo độ tuổi

Soạn ngày 2026-12-17 cho issue #38. Đây là bản nháp: chủ dự án rà lại rồi tự nộp trên Play Console và App Store Connect. Nhãn `[HYP]` đánh dấu điều chưa xác minh với tài liệu hiện hành của Google hay Apple.

Bản nháp mô tả hành vi **đích** của bản 1.0. Hai chỗ code hiện chưa khớp, xem mục 5. Chính sách quyền riêng tư ở `docs/legal/privacy-policy/` phải khớp với các câu trả lời dưới đây.

## 1. Quyền và khai báo của hệ điều hành

### 1.1 Android

Manifest gộp của bản `prodRelease` (đọc ngày 2026-12-17 trong `build/app/intermediates/merged_manifests/`) có các quyền sau, đều do plugin thêm vào:

| Quyền | Nguồn |
|---|---|
| `INTERNET`, `ACCESS_NETWORK_STATE`, `WAKE_LOCK`, `FOREGROUND_SERVICE` | `google_mobile_ads`, Firebase, `connectivity_plus` |
| `com.google.android.gms.permission.AD_ID`, `ACCESS_ADSERVICES_AD_ID`, `ACCESS_ADSERVICES_ATTRIBUTION`, `ACCESS_ADSERVICES_TOPICS` | `google_mobile_ads` |
| `com.android.vending.BILLING` | `in_app_purchase_android` |
| `com.google.android.finsky.permission.BIND_GET_INSTALL_REFERRER_SERVICE` | Firebase Analytics |
| `com.xocami.tiletoy.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | AndroidX, nội bộ app |
| `POST_NOTIFICATIONS`, `VIBRATE`, `RECEIVE_BOOT_COMPLETED` | `flutter_local_notifications`, cho Nhắc nhở (#78, từ bản 1.1). Ba quyền này thêm vào sau lần đọc manifest ngày 2026-12-17. |

App chỉ xin một quyền lúc chạy: `POST_NOTIFICATIONS` trên Android 13 trở lên, và chỉ khi người chơi bật Nhắc nhở (sau lời mời ở màn Kết quả của câu đố hôm nay, hoặc bằng công tắc trong Cài đặt). `RECEIVE_BOOT_COMPLETED` để đặt lại lịch Nhắc nhở sau khi máy khởi động lại. Ảnh được chọn qua Photo Picker của hệ thống, và chụp ảnh qua app camera của hệ thống. App không xin quyền đọc bộ nhớ, camera, vị trí, danh bạ hay tài khoản.

Play Console › App content › Advertising ID: **Có dùng**, cho mục đích Advertising or marketing (AdMob). Firebase Analytics không đọc advertising ID, vì `google_analytics_adid_collection_enabled` là `false` trong `android/app/src/main/AndroidManifest.xml`.

### 1.2 iOS

`ios/Runner/Info.plist`:

| Khoá | Dùng cho |
|---|---|
| `NSCameraUsageDescription` | Chụp ảnh để làm câu đố (My Photos) |
| `NSPhotoLibraryUsageDescription` | Chọn ảnh để làm câu đố |
| `NSPhotoLibraryAddUsageDescription` | Lưu ảnh kết quả vào thư viện ảnh từ màn hình chia sẻ |
| `NSUserTrackingUsageDescription` | Hộp thoại App Tracking Transparency, hiện ở chỗ quảng cáo xen giữa đầu tiên |

Quyền thông báo của iOS không cần khoá `Info.plist`. App chỉ xin khi người chơi bật Nhắc nhở.

## 2. Google Play Data safety

Theo Google, "collect" là việc gửi dữ liệu ra khỏi thiết bị, kể cả do SDK gửi. Dữ liệu chỉ xử lý trên máy thì không phải khai. Bên xử lý thay mặt nhà phát triển (service provider) không tính là "share".

### 2.1 Câu hỏi chung

| Câu hỏi | Trả lời nháp |
|---|---|
| App có thu thập hoặc chia sẻ dữ liệu người dùng không? | Có (do SDK) |
| Mọi dữ liệu có được mã hoá khi truyền không? | Có (AdMob, Firebase và Play Billing đều dùng HTTPS/TLS) |
| Có cách để người dùng yêu cầu xoá dữ liệu không? | **Không.** App không có tài khoản. Dữ liệu của Firebase và AdMob chỉ gắn với ID ngẫu nhiên, nên chúng tôi không tìm được dữ liệu của một người cụ thể. Chính sách §8 giải thích giới hạn này và chỉ cách người dùng tự kiểm soát. |
| App có cho đăng nhập hay tạo tài khoản không? | Không |
| Dữ liệu có chỉ được xử lý tạm thời (ephemeral) không? | Không, cho mọi loại ở §2.2 `[HYP]` |

### 2.2 Loại dữ liệu phải khai

| Loại (Play) | Nguồn | Thu thập | Chia sẻ | Bắt buộc hay tuỳ chọn | Mục đích |
|---|---|---|---|---|---|
| Location › Approximate location | AdMob (suy ra từ địa chỉ IP) `[HYP]` | Có | Có | Bắt buộc | Advertising or marketing, Analytics, Fraud prevention, security, and compliance |
| App activity › App interactions | AdMob; Firebase Analytics (sự kiện ở §2.4) | Có | Có (AdMob) | Bắt buộc (do AdMob) | Advertising or marketing, Analytics, Fraud prevention, security, and compliance |
| Financial info › Purchase history | Firebase Analytics (sự kiện `iap_purchase` và sự kiện tự động `in_app_purchase`) `[HYP]` | Có | Không | Bắt buộc | Analytics |
| App info and performance › Crash logs | AdMob; Crashlytics | Có | Có (AdMob) | Bắt buộc (do AdMob) | Analytics, App functionality, Advertising or marketing, Fraud prevention, security, and compliance |
| App info and performance › Diagnostics | AdMob; Crashlytics | Có | Có (AdMob) | Bắt buộc (do AdMob) | Analytics, App functionality, Advertising or marketing, Fraud prevention, security, and compliance |
| Device or other IDs | AdMob (advertising ID, app set ID); ID cài đặt của Analytics và Crashlytics | Có | Có (AdMob) | Bắt buộc (do AdMob) | Advertising or marketing, Analytics, Fraud prevention, security, and compliance |

- Người dùng Bản đầy đủ không thấy quảng cáo xen giữa, nhưng app vẫn khởi tạo AdMob để họ xem quảng cáo có thưởng nếu muốn (lượt đóng băng). Form khai theo mọi người dùng.
- Dữ liệu ở EEA, Anh và Thụy Sĩ chỉ được gửi cho Analytics và Crashlytics khi người dùng đồng ý. Ở các vùng khác thì gửi mặc định. Cả hai trường hợp đều khai là "Bắt buộc", vì người dùng ngoài các vùng đó không tắt được.
- Cách xếp dữ liệu Analytics và Crashlytics vào loại của Play là suy luận. Phải đối chiếu với trang công bố dữ liệu của Firebase trước khi nộp `[HYP]`.

### 2.3 Không khai, và lý do

| Dữ liệu | Lý do |
|---|---|
| Photos and videos | Ảnh riêng chỉ được cắt, thu nhỏ và lưu trong thư mục riêng của app. Ảnh không bao giờ được gửi đi và bị loại khỏi backup của hệ điều hành (`FilePhotoStore`, `res/xml/*backup*`). |
| Ảnh kết quả được chia sẻ | Người dùng tự gửi qua màn hình chia sẻ của hệ điều hành tới app họ chọn. App không gửi ảnh cho chúng tôi. |
| Nhắc nhở | Thông báo local do máy tự hiện (`lib/core/reminders/`). Không có máy chủ hay dịch vụ push, không token thiết bị, không sự kiện analytics nào về Nhắc nhở. |
| Tải Chính sách quyền riêng tư và Điều khoản sử dụng | Khi người dùng mở một văn bản trong Settings, app gọi `GET https://tiletoy.xocami.com/legal/<doc>/<lang>.md` (`LegalLoader`). Request chỉ mang IP và ETag của bản đã giữ, không mã nhận dạng hay dữ liệu chơi. Cloudflare Pages phục vụ file tĩnh; log của Cloudflare (nếu có) theo chính sách của Cloudflare, nhà phát triển không dùng. Coi là xử lý tạm thời, chỉ để trả văn bản `[HYP]`. Chính sách §3.6 nêu việc này. |
| Tiến trình chơi, cài đặt | Chỉ nằm trong `save.json` trên máy. Backup của Android hay iCloud do hệ điều hành làm, theo tài khoản của người dùng, không gửi cho nhà phát triển. |
| Personal info, Contacts, Messages, Files and docs | App không đọc. |
| Payment info | Google Play xử lý thanh toán, app không nhận thông tin thẻ. |

### 2.4 Sự kiện analytics (App interactions)

Theo `lib/core/analytics/analytics_event.dart` và bảng Analytics events trong spec: `tutorial_complete` (duration_s), `level_start` (mode, size, level_id, variant), `level_complete` (mode, size, level_id, moves, time_s, stars, hints_used, undos), `level_quit` (mode, size, level_id, moves, time_s), `hint_used` (mode, size, source), `daily_complete` (date, size, moves, time_s, streak), `streak_lost` (streak_length), `photo_import` (size, source), `share_result` (mode, size), `shell_change` (style), `ad_shown` (type, placement), `iap_purchase` (product_id). Không sự kiện nào mang tên, đường dẫn hay nội dung của ảnh.

## 3. App Store privacy labels

Theo Apple, "tracking" là việc liên kết dữ liệu từ app với dữ liệu của công ty khác để quảng cáo, hoặc chia sẻ dữ liệu cho data broker. AdMob dùng IDFA khi người dùng cho phép trong hộp thoại ATT, nên app có tracking.

### 3.1 Data Used to Track You

| Loại | Nguồn |
|---|---|
| Identifiers › Device ID | AdMob (IDFA, chỉ khi người dùng cho phép theo dõi) |
| Usage Data › Advertising Data | AdMob `[HYP]` |

### 3.2 Data Linked to You

| Loại | Nguồn | Mục đích |
|---|---|---|
| Identifiers › Device ID | AdMob (IDFA, IDFV); ID cài đặt của Analytics và Crashlytics | Third-Party Advertising, Analytics |
| Location › Coarse Location | AdMob (suy ra từ địa chỉ IP) `[HYP]` | Third-Party Advertising, Analytics |
| Usage Data › Product Interaction | Firebase Analytics; AdMob | Analytics, Third-Party Advertising |
| Usage Data › Advertising Data | AdMob | Third-Party Advertising, Analytics |
| Purchases › Purchase History | Firebase Analytics (`iap_purchase`, `in_app_purchase`) `[HYP]` | Analytics |
| Diagnostics › Crash Data | Crashlytics; AdMob | App Functionality, Analytics |
| Diagnostics › Performance Data, Other Diagnostic Data | AdMob; Crashlytics `[HYP]` | App Functionality, Analytics, Third-Party Advertising |

Dữ liệu gắn với ID của thiết bị hay bản cài đặt được Apple tính là "linked". Cách khai này an toàn hơn so với "Not Linked" `[HYP]`.

### 3.3 Data Not Linked to You

Không có.

### 3.4 Không khai

Ảnh, ảnh kết quả, tiến trình chơi và cài đặt: cùng lý do như §2.3.

## 4. Độ tuổi và nội dung

| Store | Câu hỏi | Trả lời nháp |
|---|---|---|
| Google Play | Target audience | 13–15, 16–17, 18 trở lên. Không chọn nhóm dưới 13 để app không thuộc chính sách Families. |
| Google Play | App có hấp dẫn trẻ em không (Appeal to children) | Không. Nội dung và ảnh chụp store nhắm tới người lớn nhớ món đồ chơi thời thơ ấu. |
| Google Play | Ads | Có chứa quảng cáo |
| Google Play | Content rating (IARC) | Trả lời bảng hỏi theo nội dung thật: không bạo lực, không nội dung người lớn, không mua bán tự do giữa người dùng, có quảng cáo, có mua trong app |
| App Store | Age rating | Theo bảng hỏi nội dung, không override lên cao hơn. Không chọn Kids Category. |
| App Store | In-App Purchases | Full Version (`full_version`), non-consumable |
| AdMob | Max ad content rating | G (theo spec) |

Terms of Use đặt tuổi tối thiểu 13, hoặc 16 ở EEA. Mức này không mâu thuẫn với mức rating nội dung thấp hơn của App Store, vì rating mô tả nội dung, không phải đối tượng nhắm tới.

## 5. Điều kiện để các câu trả lời trên đúng

- **Đồng ý ở EEA, Anh, Thụy Sĩ.** Firebase Analytics và Crashlytics hiện bật theo `ConsentInformation.canRequestAds()` (`lib/core/monetization/ads_service.dart`). Hàm này trả `true` cả khi người dùng từ chối trong form UMP. Phải gate theo consent purpose của TCF trước khi đăng chính sách (#62).
- **iOS.** `Info.plist` chưa tắt Analytics, Crashlytics và việc Analytics thu advertising ID trước khi có đồng ý (#61).
- **Google Analytics.** Data retention 2 tháng (Admin › Data collection and modification › Data retention). Tắt mọi mục Data sharing settings. Tắt Google signals. Chính sách §3.3 và §7 dựa vào ba cài đặt này.
- **AdMob max ad content rating.** Đặt G (Blocking controls › Content rating). Chính sách §3.1 hứa quảng cáo phù hợp mọi đối tượng.
- **Crashlytics.** Không đặt custom key, log hay user ID chứa tên hay đường dẫn ảnh.
- **AdMob.** Bật thông báo UMP cho các bang Hoa Kỳ có luật quyền riêng tư (Privacy & messaging › US state regulations). Chính sách §3.1 và §8 hứa người dùng ở đó mở được "Ad privacy choices" trong Settings. Mục này chỉ hiện khi UMP báo `privacyOptionsRequired`.
- **Chính sách công khai.** URL nộp cho cả hai store: `https://tiletoy.xocami.com/privacy/` (bản tiếng Anh, sinh từ `docs/legal/privacy-policy/en.md`; bản tiếng Việt ở `/privacy/vi/`). Terms of Use ở `https://tiletoy.xocami.com/terms/`. Trang được đăng qua Cloudflare Pages (README, mục Website). Chính sách phải mở được từ trong app (#64). App vẽ văn bản từ markdown, tải bản mới từ `/legal/<doc>/<lang>.md`, và giữ bản đóng gói sẵn làm dự phòng; URL `/privacy/` và `/terms/` vẫn phải sống cho các bản app cũ.
- Form Data safety phải nộp trước closed testing. Chỉ internal testing được miễn.

## Nguồn

- [Play: Data safety](https://support.google.com/googleplay/android-developer/answer/10787469)
- [AdMob: Play data disclosure](https://developers.google.com/admob/android/privacy/play-data-disclosure)
- [AdMob: App Store data disclosure](https://developers.google.com/admob/ios/privacy/data-disclosure)
- [Firebase: Play data disclosure](https://firebase.google.com/docs/android/play-data-disclosure)
- [Firebase: App Store data collection](https://firebase.google.com/docs/ios/app-store-data-collection)
- [Apple: App privacy details](https://developer.apple.com/app-store/app-privacy-details/)
- [UMP: canRequestAds](https://developers.google.com/admob/android/privacy/api/reference/com/google/android/ump/ConsentInformation#canRequestAds())
