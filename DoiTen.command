#!/bin/bash
# Chọn tên app (và icon gốc) rồi tạo lại project Xcode.
# Cách chạy: mở Terminal, gõ "bash " rồi kéo tệp này vào, Enter.
cd "$(dirname "$0")" || exit 1

echo "Bạn muốn app mang tên gì trên màn hình chính?"
echo "  1) Máy tính   2) Ghi chú   3) Thời tiết"
echo "  4) Đồng hồ    5) Lịch      6) La bàn"
choice="$1"
[ -n "$choice" ] || read -r -p "Gõ số 1-6 rồi Enter: " choice

case "$choice" in
  1) name="Máy tính";  icon="AppIcon" ;;
  2) name="Ghi chú";   icon="AppIcon-Notes" ;;
  3) name="Thời tiết"; icon="AppIcon-Weather" ;;
  4) name="Đồng hồ";   icon="AppIcon-Clock" ;;
  5) name="Lịch";      icon="AppIcon-Calendar" ;;
  6) name="La bàn";    icon="AppIcon-Compass" ;;
  *) echo "Chỉ nhận số từ 1 đến 6. Chưa đổi gì."; exit 1 ;;
esac

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "Chưa có XcodeGen. Cài bằng lệnh: brew install xcodegen — rồi chạy lại."
  exit 1
fi

others=""
for i in AppIcon AppIcon-Notes AppIcon-Weather AppIcon-Clock AppIcon-Calendar AppIcon-Compass; do
  [ "$i" = "$icon" ] || others="$others $i"
done

# Nhớ lại Team đã chọn trong Xcode để không phải chọn lại sau mỗi lần xcodegen
mine="Config/CuaToi.xcconfig"
team=""
if [ -f HideApp.xcodeproj/project.pbxproj ]; then
  team=$(sed -n 's/.*DEVELOPMENT_TEAM = "\{0,1\}\([A-Z0-9]\{10\}\)"\{0,1\};.*/\1/p' HideApp.xcodeproj/project.pbxproj | head -n 1)
fi
if [ -z "$team" ] && [ -f "$mine" ]; then
  team=$(sed -n 's/^DEVELOPMENT_TEAM = //p' "$mine" | head -n 1)
fi

{
  echo "APP_DISPLAY_NAME = $name"
  echo "APP_ICON_SET = $icon"
  echo "APP_OTHER_ICONS =$others"
  if [ -n "$team" ]; then echo "DEVELOPMENT_TEAM = $team"; fi
} > "$mine"

xcodegen || { echo "XcodeGen báo lỗi, xem dòng ở trên."; exit 1; }

echo
echo "Xong: app sẽ mang tên \"$name\"."
[ -n "$team" ] || echo "Trong Xcode, chọn Team cho cả 2 target Calculator và ScheduleMonitor."
echo "Cắm iPhone rồi bấm Run trong Xcode. Cài đè lên app cũ, ĐỪNG xoá app cũ (mất ảnh, ghi chú trong kho)."
if command -v open >/dev/null 2>&1; then open HideApp.xcodeproj; fi
