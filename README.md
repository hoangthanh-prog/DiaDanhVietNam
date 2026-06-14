# Sắc màu Việt

Ứng dụng Flutter giới thiệu và khám phá các địa danh du lịch nổi bật tại Việt Nam. Dự án hiện tập trung vào trải nghiệm khám phá địa danh, gợi ý gần vị trí người dùng, bản đồ Google Maps, trang chi tiết có thư viện ảnh và hệ thống giao diện có thể đổi bộ màu.

## Tính năng đã làm

### 1. Điều hướng chính

Ứng dụng có 4 tab chính:

- **Khám phá**: danh sách địa danh nổi bật.
- **Gần tôi**: gợi ý địa danh theo vị trí hiện tại.
- **Bản đồ**: xem địa danh trên Google Maps.
- **Tài khoản**: layout tài khoản tạm để phát triển thêm sau.

### 2. Tab Khám phá

- Hiển thị danh sách địa danh Việt Nam từ dữ liệu local.
- Có bộ lọc theo loại địa danh:
  - Ẩm thực truyền thống
  - Kỳ quan thiên nhiên
  - Di sản hành trình
  - Văn hóa lịch sử
- Có Top 5 địa danh nổi bật dạng carousel tự trượt.
- Khi kéo xuống sẽ load thêm địa danh cho đến khi hết dữ liệu.
- Khi đang tìm kiếm, giao diện chuyển sang chế độ **Kết quả tìm kiếm**, không còn hiện Top 5 để tránh gây rối.
- Tìm kiếm hỗ trợ tiếng Việt có dấu/không dấu, ví dụ `Da Lat`, `Đà Lạt`, `dalat`.

### 3. Cách xếp hạng địa danh

Danh sách Khám phá được sắp xếp theo điểm xu hướng:

```text
trendingScore =
  rating * log(raterCount + 1)
  + seasonalCategoryBoost
  + nearbySoftBoost
  + weeklyRotationBoost
```

Ý nghĩa:

- `rating`: điểm đánh giá.
- `raterCount`: số lượng người đánh giá.
- `seasonalCategoryBoost`: ưu tiên loại địa danh theo mùa.
- `nearbySoftBoost`: tăng điểm nhẹ nếu gần vị trí người dùng.
- `weeklyRotationBoost`: thay đổi nhẹ theo tuần để danh sách không giống bảng xếp hạng cố định.

### 4. Tab Gần tôi

- Không mặc định vị trí Hà Nội.
- Nếu chưa có vị trí, tab sẽ hiển thị trạng thái trống và yêu cầu người dùng cấp quyền/định vị.
- Sau khi có vị trí, danh sách được sắp xếp theo khoảng cách gần người dùng.
- Có thể lấy địa điểm gần vị trí hiện tại qua Google Places Nearby Search.

### 5. Tab Bản đồ

- Tích hợp Google Maps thật bằng `google_maps_flutter`.
- Hiển thị marker cho các địa danh.
- Marker phân màu theo loại địa danh.
- Có marker vị trí hiện tại nếu người dùng cấp quyền.
- Có nút định vị lại vị trí bản thân.
- Có nút fit toàn bộ địa danh vào khung bản đồ.
- Khi chọn marker, hiển thị panel địa danh ở dưới:
  - Ảnh nhỏ
  - Tên địa danh
  - Vị trí
  - Khoảng cách
  - Ước tính thời gian di chuyển
  - Trạng thái tuyến đường
- Có gọi Google Directions API để vẽ đường đi thật.
- Nếu Directions API chưa trả được route, app không vẽ đường chim bay nữa, chỉ báo chưa có tuyến đường.

### 6. Trang chi tiết địa danh

- Mỗi địa danh có trang chi tiết riêng.
- Hero ảnh lớn ở đầu trang.
- Tên địa danh không còn đè lên ảnh để tránh khó đọc.
- Ảnh hero sáng hơn, ít bị phủ tối.
- Hiển thị:
  - Loại địa danh
  - Tên địa danh
  - Tỉnh/thành
  - Rating
  - Số lượt đánh giá
  - Khoảng cách nếu có vị trí người dùng
  - Mô tả
  - Địa chỉ
  - Điểm nổi bật
  - Nút xem trên bản đồ

### 7. Thư viện ảnh

- Trang chi tiết hỗ trợ nhiều ảnh cho một địa danh.
- Hero ảnh có thể vuốt ngang.
- Có chấm chỉ số ảnh.
- Có dải thumbnail ngang bên dưới thông tin địa danh.
- Bấm ảnh để mở fullscreen gallery.
- Fullscreen gallery hỗ trợ vuốt ảnh và zoom.
- Ảnh được lấy theo hướng:
  - Resolve `place_id` bằng Google Find Place.
  - Gọi Place Details bằng `place_id`.
  - Lấy danh sách `photos`.
  - Render Google Place Photos.
- Nếu Google không trả ảnh hoặc API bị chặn, app dùng fallback gallery theo danh mục.

### 8. Hệ thống giao diện và đổi màu

- Tên ứng dụng đã đổi thành **Sắc màu Việt**.
- Có hệ thống theme tập trung trong `lib/theme/app_theme.dart`.
- Theme dùng `AppPalette`, gồm:
  - Màu nền
  - Màu surface
  - Màu surface phụ
  - Màu chính
  - Màu accent
  - Brightness sáng/tối
- Có 8 bộ màu:
  - 4 bộ tối
  - 4 bộ sáng
- Các phần chính đã ăn theo theme:
  - App bar
  - Navigation bar
  - Search bar
  - Card địa danh
  - Trang chi tiết
  - Tab tài khoản
  - Panel bản đồ
- Đã xử lý tương phản để tránh chữ/icon bị chìm trong theme sáng hoặc tối.

### 9. Google APIs đang dùng

Ứng dụng dùng 2 nhóm API key, nhưng key thật không được hard-code trong source:

- Key Android app:
  - Dùng cho Google Maps SDK trên Android.
  - Được đọc từ `android/local.properties`.

- Key Web Service:
  - Dùng cho các request HTTP từ app.
  - Được truyền khi chạy bằng `--dart-define=GOOGLE_WEB_SERVICES_API_KEY=...`.
  - Cần bật các API:
    - Places API
    - Directions API

Các chức năng phụ thuộc Web Service key:

- Tìm `place_id`.
- Lấy Place Details.
- Lấy Place Photos.
- Nearby Search.
- Vẽ đường đi thật bằng Directions API.

Lưu ý: nếu Google Cloud project chưa bật Billing hoặc key bị restriction sai, các API HTTP sẽ trả `REQUEST_DENIED`, lúc đó app sẽ rơi về ảnh fallback hoặc không có tuyến đường thật.

### Cấu hình API key local

Android Maps SDK key:

1. Copy file mẫu:

```bash
copy android\local.properties.example android\local.properties
```

2. Điền key Android Maps SDK vào `android/local.properties`:

```properties
GOOGLE_MAPS_API_KEY=YOUR_ANDROID_MAPS_SDK_KEY
```

Web Service key cho Places/Directions:

1. Copy file mẫu:

```bash
copy dart_defines.example.json dart_defines.local.json
```

2. Điền key vào `dart_defines.local.json`:

```json
{
  "GOOGLE_WEB_SERVICES_API_KEY": "YOUR_PLACES_DIRECTIONS_KEY"
}
```

3. Chạy app bằng file cấu hình local:

```bash
flutter run --dart-define-from-file=dart_defines.local.json
```

Nếu chạy test không cần gọi Google API thật, có thể bỏ qua `--dart-define`.

iOS Maps SDK key:

- `ios/Runner/Info.plist` đọc giá trị `$(GOOGLE_MAPS_API_KEY)`.
- Có file mẫu `ios/Flutter/GoogleMapsKeys.xcconfig.example`.
- Khi phát triển iOS, tạo cấu hình local tương ứng và không commit key thật.

## Cấu trúc chính

```text
lib/
  controllers/
    landmark_controller.dart
  models/
    landmark.dart
  theme/
    app_theme.dart
  views/
    home_page.dart
    landmark_list_view.dart
    landmark_detail_page.dart
    landmark_map_view.dart
  main.dart
```

## Công nghệ sử dụng

- Flutter
- Provider
- Google Maps Flutter
- Geolocator
- HTTP
- Google Places API
- Google Directions API

## Chạy dự án

Cài dependencies:

```bash
flutter pub get
```

Chạy test:

```bash
flutter test
```

Chạy app:

```bash
flutter run --dart-define-from-file=dart_defines.local.json
```

Nếu vừa thêm plugin native như `geolocator` hoặc `google_maps_flutter`, nên stop app hoàn toàn rồi chạy lại thay vì chỉ hot reload.

## Lưu ý phát triển tiếp

- Nên đưa key Web Service lên backend thay vì gọi trực tiếp từ app khi chuẩn bị production.
- Nên lưu sẵn `place_id` chuẩn cho các địa danh nổi tiếng để ảnh chính xác hơn.
- Có thể phát triển tiếp tính năng tài khoản, lưu địa danh, bình luận và đánh giá.
- Có thể thêm backend riêng để quản lý địa danh, ảnh curated, review và user profile.
