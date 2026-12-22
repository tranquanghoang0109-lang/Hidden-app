# HideApp – BẢN ĐẦY ĐỦ (cần tài khoản Apple Developer 99$/năm)
Ẩn, khoá, hẹn giờ ẩn app khác + nguỵ trang 6 kiểu + kho ảnh và ghi chú bí mật

Bản này dùng quyền **Family Controls** của Apple nên **bắt buộc** tài khoản Apple Developer trả phí. Apple ID miễn phí sẽ báo lỗi ký app, khi đó dùng bản HideApp-MienPhi.

## Cách dùng
- Lần đầu mở: tạo mật khẩu 4–8 chữ số.
- Chọn 1 trong 6 kiểu nguỵ trang trong Kho bí mật → Cài đặt → **Nguỵ trang** (bấm vào hình icon). Màn hình nguỵ trang và icon trên màn hình chính đổi cùng lúc:

| Kiểu | Cách mở kho bí mật |
|---|---|
| Máy tính | Gõ mật khẩu rồi bấm **=** (nhấn giữ **=** để dùng Face ID) |
| Ghi chú | Kéo danh sách xuống nếu chưa thấy ô **Tìm kiếm**, gõ mật khẩu vào đó rồi bấm Tìm |
| Thời tiết | Chạm nhanh **3 lần** vào số nhiệt độ lớn → nhập mật khẩu |
| Đồng hồ | Ở tab Giờ thế giới, chạm nhanh **3 lần** vào giờ lớn trên cùng → nhập mật khẩu |
| Lịch | Chạm nhanh **3 lần** vào tên tháng → nhập mật khẩu |
| La bàn | Chạm nhanh **3 lần** vào số độ → nhập mật khẩu |

- Kho bí mật có 4 tab:
  - **Ẩn app**: lần đầu bấm "Cấp quyền Screen Time". Sau đó:
    - **Ẩn ứng dụng**: chọn app (Zalo, Facebook...) → bật "Đang ẩn" → app biến khỏi màn hình chính.
    - **Hẹn giờ ẩn**: ẩn ngay trong 15 phút → 1 ngày rồi tự hiện lại, hoặc lịch ẩn hằng ngày (ví dụ 22:00 → 07:00, dài ít nhất 15 phút). Phải chọn app ở mục "Ẩn ứng dụng" trước.
    - **Khoá ứng dụng**: chọn app → bật "Đang khoá" → mở app đó gặp màn hình chặn.
  - **Ảnh**, **Ghi chú**, **Cài đặt** (giống bản miễn phí).
- **Không hiện lại được app?** Vào tab Ẩn app, bấm **Hiện lại tất cả app ngay**. Nút này gỡ ẩn ở mọi nơi cùng lúc: công tắc "Đang ẩn", hẹn giờ, lịch hằng ngày và quy tắc theo vị trí. App hiện lại thường **chỉ nằm trong Thư viện ứng dụng**, vì iOS không trả app về chỗ cũ (lỗi của Apple). Bạn vuốt sang trái hết cỡ ở màn hình chính, tìm app rồi kéo ra lại.
- Ra màn hình chính là kho tự khoá lại. Màn hình đa nhiệm chỉ hiện màu đen.

### Máy tính giống iPhone thật
Bố cục phím giống app Máy tính của iOS 26:

```
 ⌫   AC   %   ÷
 7   8    9   ×
 4   5    6   −
 1   2    3   +
 ±   0    ,   =
```

- Gõ đến đâu hiện cả phép tính đến đó (vd `12+5×3`); nhân chia làm trước cộng trừ (= 27). Bấm **=** thì phép tính thu nhỏ lên trên, kết quả hiện to.
- **⌫** xoá từng chữ số (vuốt ngang trên dãy số cũng xoá được, nhấn giữ ⌫ là xoá hết). **C** xoá số đang gõ, **AC** xoá hết.
- `50+10%` = 55 như iPhone. Số có dấu chấm ngăn hàng nghìn, dấu phẩy thập phân theo vùng của máy.
- Nút **danh sách** góc trên trái mở lịch sử phép tính; nút **máy tính** góc trên phải mở menu chế độ như app thật.

### Tên dưới icon
iOS chỉ cho app tự đổi **icon**, không cho đổi **tên** của chính nó (không app nào làm được). Vì vậy khi chọn kiểu khác "Máy tính", Cài đặt có nút **Hiện tên "…" trên màn hình chính** hướng dẫn cách làm trong khoảng 1 phút:
1. Lưu icon của kiểu đó (app tạo sẵn ảnh).
2. Trong app **Phím tắt**: tạo lối tắt "Mở ứng dụng" → chọn app này → **Thêm vào Màn hình chính**, đặt tên (vd "Ghi chú") và chọn ảnh icon vừa lưu.
3. Nhấn giữ icon gốc → Xoá ứng dụng → **Xoá khỏi Màn hình chính** (KHÔNG chọn "Xoá ứng dụng", sẽ mất dữ liệu). App vẫn nằm trong Thư viện ứng dụng.

Tên gốc "Máy tính" vẫn hiện trong Thư viện ứng dụng, Cài đặt iPhone và màn hình đa nhiệm.

**Đổi hẳn tên gốc (cần máy Mac có Xcode):**
1. Mở Terminal, `cd` vào thư mục project rồi chạy `bash DoiTen.command`.
2. Gõ số của tên muốn có (1 Máy tính, 2 Ghi chú, 3 Thời tiết, 4 Đồng hồ, 5 Lịch, 6 La bàn). Tệp này tự chạy `xcodegen`, giữ lại Team đã chọn và mở Xcode.
3. Cắm iPhone, bấm ▶︎ Run. App cài đè với tên và icon mới ở mọi nơi (màn hình chính, Thư viện ứng dụng, Cài đặt), dữ liệu trong kho còn nguyên.

Bấm Run mà chưa chạy `DoiTen.command` thì tên luôn là "Máy tính".

KHÔNG xoá app cũ trước khi cài, vì xoá là mất dữ liệu.


### Mật khẩu giả
- Vào Kho bí mật → Cài đặt → **Mật khẩu giả**, đặt một mật khẩu khác mật khẩu thật.
- Bị ép mở app thì nhập mật khẩu giả: app mở ra một **kho giả riêng** trông y như thật, nhưng không thấy ảnh/ghi chú thật, không có tab Ẩn app và các app đang ẩn vẫn ẩn.
- Nên cất vài ảnh, ghi chú bình thường vào kho giả cho tự nhiên.
- Face ID luôn mở kho thật.

### Ẩn/khoá theo vị trí (Nhà, Cơ quan...)
- Tab **Ẩn app** → mục **Theo vị trí**. Cho phép vị trí, chọn **"Luôn luôn"** để chạy cả khi app tắt.
- Đứng tại nơi muốn lưu (ví dụ ở nhà), đặt tên, chọn bán kính, bấm **Lưu vị trí hiện tại**.
- Bấm vào địa điểm để chọn: **Khoá** hay **Ẩn**, **khi ở trong** hay **khi ra khỏi** khu vực, và chọn app.
- Ví dụ: khoá Zalo khi ra khỏi nhà, ẩn Facebook khi ở cơ quan.
- Có thể chậm vài phút sau khi bạn vào/ra khu vực (iOS quyết định thời điểm). Bán kính tối thiểu 100 m.

## Lưu ý quan trọng
- Thêm ảnh vào kho **không xoá** ảnh gốc trong app Ảnh. Muốn giấu thì bạn tự xoá ảnh gốc (và xoá trong "Đã xoá gần đây").
- Ảnh và ghi chú chỉ nằm trên iPhone, không lên iCloud. **Xoá app là mất hết.**
- Xoá app này thì mọi app đã ẩn/khoá tự hiện lại bình thường.
- Với tài khoản trả phí, app chạy được **1 năm** mới phải cài lại.
- Quên mật khẩu: chỉ còn cách xoá app và cài lại (mất dữ liệu kho).

## Cài đặt
1. Mua và kích hoạt Apple Developer Program: https://developer.apple.com/programs/ (đợi Apple duyệt, thường 1–2 ngày).
2. Trong Xcode: Settings → Accounts → đăng nhập Apple ID đó (team sẽ hiện chữ không có "Personal Team").
3. Cài XcodeGen nếu chưa có: `brew install xcodegen`
4. Giải nén, `cd` vào thư mục `HideApp-DayDu`, chạy `bash DoiTen.command` rồi chọn tên app (tệp này tự chạy `xcodegen`).
5. Mở `HideApp.xcodeproj`. Với **cả 2 target** **Calculator** và **ScheduleMonitor** → Signing & Capabilities → Team: chọn team trả phí. Kiểm tra có **Family Controls** và **App Groups** (`group.com.hoang.calculator.pro`).
6. Cắm iPhone, bấm ▶︎ Run.

Bản này có bundle ID riêng (`com.hoang.calculator.pro`) nên cài song song được với bản miễn phí. Nếu Xcode báo trùng tên, đổi `com.hoang` thành tên khác ở `project.yml` và `Shared/Shared.swift`, rồi chạy lại `bash DoiTen.command`.
