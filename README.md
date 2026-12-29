# Shinobi Duo (Godot 4.8 — PC & Android)

Game đối kháng 2D anime đa vũ trụ **24 võ sĩ**, **96 chiêu thức độc bản** (`768×576` VFX), hỗ trợ **PC** (bàn phím / tay cầm) và **Android** (nút cảm ứng đa chạm tự bật).

## Tải APK thẳng về điện thoại (không cần cài Android SDK trên laptop)

Dự án đã có sẵn GitHub Actions tại [`.github/workflows/build-android.yml`](.github/workflows/build-android.yml). Mỗi lần push lên nhánh `main` (hoặc bấm **Actions → Build Android APK → Run workflow**), GitHub tự:
1. Tải **Godot 4.8** + **Export Templates** + **JDK 17** + **Android SDK 35** trên máy ảo đám mây (0 GB tốn ổ cứng laptop).
2. Import toàn bộ tài nguyên và build `build/ShinobiDuo.apk` (`arm64-v8a`).
3. Đăng thẳng lên mục **Releases → `latest`** và **Actions Artifacts** để bạn mở GitHub trên điện thoại và tải file `.apk` về cài trực tiếp.

## Đẩy code lần đầu lên GitHub

1. Tạo một repository mới (ví dụ: `shinobi-duo`) trên GitHub (không tick tạo README).
2. Chạy trong thư mục `shinobi-duo/`:

```powershell
git remote add origin https://github.com/danghg1104/shinobi-duo.git
git push -u origin main
```

3. Đợi tab **Actions** chạy xong (~4–6 phút lần đầu, các lần sau nhanh hơn nhờ cache), rồi vào **Releases** trên điện thoại tải **`ShinobiDuo.apk`** về cài đặt.
