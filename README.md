# KaryaHR Mobile (Flutter)

Aplikasi mobile **Android & iOS** untuk Employee Self-Service (ESS) dan Manager Self-Service (MSS) **KaryaHR**, terhubung ke backend Laravel 13 API v1 (`/Users/hoirilmochtar/Workspace/hris`).

Lihat [AGENTS.md](AGENTS.md) untuk kontrak API v1 lengkap, aturan keamanan, palet warna **Slate & Ocean Teal**, dan roadmap fitur.

## Menjalankan Aplikasi

```bash
# HP Android fisik via Cloudflare Tunnel HTTPS (disarankan)
flutter run --dart-define=API_BASE_URL=https://<subdomain>.trycloudflare.com/api/v1

# Android Emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1

# iOS Simulator (membutuhkan full Xcode + CocoaPods)
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

## Checklist Android (Prioritas Utama)

1. Pasang Android SDK (`cmdline-tools`, `platform-tools`, `platforms;android-36`, `build-tools`) ke `~/Library/Android/sdk` atau melalui Android Studio.
2. Jalankan `flutter doctor --android-licenses` dan setujui lisensi.
3. Aktifkan **USB Debugging** di HP Android, sambungkan kabel USB, lalu verifikasi dengan `adb devices` / `flutter devices`.
4. Jalankan `flutter run` dengan `--dart-define=API_BASE_URL=...`.

## Akun Demo Lokal

Password default semua akun seeder: `password123`
- Karyawan: `dimas@nusantaradigital.test`
- Branch Admin (`BDG`): `admin.bdg@nusantaradigital.test`
- HR Admin: `hr@nusantaradigital.test`
- Finance: `finance@nusantaradigital.test`
- Super Admin: `admin@nusantaradigital.test`
