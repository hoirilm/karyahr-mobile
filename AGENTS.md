# KaryaHR Mobile — Project & Backend Context (`AGENTS.md`)

Aplikasi mobile Flutter (Android & iOS, prioritas testing **Android**) untuk **KaryaHR**, terhubung ke backend Laravel 13 di repo terpisah.

> File ini menjadi konteks lintas-workspace agar agent langsung memahami backend HRIS saat bekerja di repo `karyahr-mobile` tanpa harus menebak.

---

## 1. Lokasi Repo & Dokumen Backend (Source of Truth)

- **Backend repo:** `/Users/hoirilmochtar/Workspace/hris` (branch `main`, API v1 sudah di-merge)
- **Referensi API v1:** `/Users/hoirilmochtar/Workspace/hris/docs/API_V1.md`
- **Postman Collection:** `/Users/hoirilmochtar/Workspace/hris/docs/postman/KaryaHR_API_v1.postman_collection.json`
- **Postman Environment (local):** `/Users/hoirilmochtar/Workspace/hris/docs/postman/KaryaHR_Local.postman_environment.json`
- **Routes sumber:** `/Users/hoirilmochtar/Workspace/hris/routes/api.php`
- **Controllers API v1:** `/Users/hoirilmochtar/Workspace/hris/app/Http/Controllers/Api/V1/`
- **Token warna web (acuan tema):** `/Users/hoirilmochtar/Workspace/hris/resources/css/app.css`

Semua endpoint `/api/v1/*` memakai `app/Services/*` yang sama dengan Web Inertia, sehingga validasi geofence, saldo cuti, plafon reimbursement, kasbon, keamanan upload, dan `audit_logs` identik 100%.

---

## 2. Lingkungan Lokal & Platform

- **Flutter SDK (resmi):** `/Users/hoirilmochtar/development/flutter` (v3.50.4 stable, Dart 3.14.4, macOS arm64)
- **Java JDK 17:** `/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home`
- **Android `adb`:** `/Users/hoirilmochtar/Library/Android/sdk/platform-tools/adb`
- **Android SDK:** terpasang ringan di `/Users/hoirilmochtar/Library/Android/sdk` (**525 MB**, API **36.0.0**, `cmdline-tools/latest`, `platform-tools`, `platforms;android-36`, `build-tools;36.0.0`). Tanpa NDK dan tanpa image emulator agar hemat ruang disk — fokus testing di **HP Android fisik** via USB Debugging.
- **Status `flutter doctor`:** `[✓]` Flutter 3.50.4, `[✓]` Android toolchain 36.0.0, `[✓]` Connected device, `[✓]` Network resources.
- **iOS:** folder `ios/` ikut digenerate (`--platforms android,ios`). Full Xcode & CocoaPods belum terpasang; fokus utama saat ini adalah **Android**.
- **Org / Package ID:** `id.karyahr` / `karyahr_mobile`

### Base URL API Saat Development
Gunakan `--dart-define=API_BASE_URL=...`:
- **HP Android fisik (disarankan):** URL Cloudflare Tunnel HTTPS (`https://<subdomain>.trycloudflare.com/api/v1`)
- **Android Emulator:** `http://10.0.2.2:8000/api/v1`
- **iOS Simulator:** `http://127.0.0.1:8000/api/v1`

### Akun Demo Seeder (Password: `password123`)
- Employee (ESS): `dimas@nusantaradigital.test`
- Branch Admin (`BDG`): `admin.bdg@nusantaradigital.test`
- HR Admin: `hr@nusantaradigital.test`
- Payroll & Finance: `finance@nusantaradigital.test`
- Super Admin: `admin@nusantaradigital.test`

---

## 3. Aturan Autentikasi & Keamanan Wajib

- **Laravel Sanctum Bearer Token** (kedaluwarsa 30 hari, ability `['ess']`).
- Header wajib setiap request: `Accept: application/json` dan `Authorization: Bearer <token>`.
- Simpan token **hanya** di `flutter_secure_storage` (Keychain/Keystore), **jangan** di `SharedPreferences` atau log console.
- Tangani HTTP `401` (token kedaluwarsa/dicabut) dan `403` (akun nonaktif via `EnsureActiveApiUser`) dengan membersihkan token lokal dan mengarahkan ke halaman Login.
- **Jangan** cache response slip gaji, lampiran private (*signed URL* TTL 15 menit), atau data PII di storage persisten tidak terenkripsi.
- Slip gaji bersifat **strictly owner-only** di server (`GET /payslips/{public_id}` mengembalikan `403` untuk milik karyawan lain). Disarankan menyembunyikan nominal secara default dengan tombol intip.
- Kirim flag deteksi fake GPS dari `geolocator` (`position.isMocked`) ke field `is_mock_location` (`true`/`false`) saat `clock-in` dan `clock-out`. Jika `true`, backend otomatis menandai `needs_review = true` dan mencatat `attendance.mock_gps_detected` di `audit_logs`.

---

## 4. Ringkasan Kontrak API v1 (26 Endpoint)

Prefix: `/api/v1`

### Auth
- `POST /auth/login` (rate limit `10/min`) — JSON `{ email, password, device_name }` → `{ token, token_type, expires_at, user }`
  - `user.permissions`: `{ approve_team, manage_attendance, manage_reimbursements, view_compensation }`
  - `user.employee.branch`: `{ id, code, name, timezone, latitude, longitude, geofence_radius_m, require_selfie_wfo, require_selfie_wfa }`
- `GET /auth/me` → `{ user }`
- `POST /auth/logout` → cabut token perangkat aktif
- `POST /auth/logout-all` → cabut semua token perangkat user

### Attendance (ESS)
- `GET /attendance/today` → `{ server_now, today, timezone, schedule, record }`
- `GET /attendance/history?month=YYYY-MM` → `{ month, records }`
- `POST /attendance/clock-in` (`multipart/form-data`) — `work_mode` (`wfo`|`wfa`), `lat`, `lng`, `notes`, `is_mock_location`, `selfie` (jpg/jpeg/png/webp, max 4 MB)
- `POST /attendance/clock-out` (`multipart/form-data`) — `lat`, `lng`, `notes`, `is_mock_location`, `selfie`

### Leaves (ESS)
- `GET /leaves` → `{ balance, leave_types, delegates, requests }`
- `POST /leaves` (`multipart/form-data`) — `leave_type_id`, `start_date`, `end_date`, `reason`, `delegate_employee_id?`, `attachment?` (pdf/img, max 4 MB)
- `POST /leaves/{id}/cancel`

### Overtimes (ESS)
- `GET /overtimes`
- `POST /overtimes` — `{ work_date, start_time (HH:mm), end_time (HH:mm), reason }`
- `POST /overtimes/{id}/cancel`

### Approvals (MSS — tampilkan tab jika `permissions.approve_team` atau ada antrean)
- `GET /approvals` → `{ leaves, overtimes, reimbursements }`
- `POST /approvals/leaves/{id}` — `{ decision: "approve"|"reject", decision_note? }`
- `POST /approvals/overtimes/{id}` — `{ decision: "approve"|"reject", decision_note? }`
- `POST /approvals/reimbursements/{public_id}` — `{ decision: "approve"|"reject", decision_note?, payout_method?: "separate"|"payroll" }`

### Reimbursements (ESS)
- `GET /reimbursements` → `{ categories, claims }`
- `POST /reimbursements` (`multipart/form-data`) — `category_id`, `transaction_date`, `merchant`, `amount` (integer min 1000), `description`, `payout_method?`, `receipt?` (pdf/img, max 5 MB)
- `POST /reimbursements/{public_id}/cancel`

### Payslips & Loans (ESS)
- `GET /payslips` → `{ payslips }` (hanya status `finalized`/`paid`)
- `GET /payslips/{public_id}` → `{ payslip }` (dengan `lines[]`, komponen `ptkp_snapshot`, `ter_category`, `ter_rate`, `take_home_pay`)
- `GET /loans` → `{ loans }` (beserta `installments[]`)
- `POST /loans` — `{ loan_type: "kasbon"|"loan", principal_amount (min 50000), tenor_months (1..36), start_period (YYYY-MM), reason }`
- `POST /loans/{id}/cancel`

*Timezone catatan:* Backend memakai `Asia/Jakarta` (`TIMESTAMPTZ` ISO-8601 dengan offset). Gunakan field `server_now` dan `timezone` dari server untuk tampilan jam/hari absensi.

---

## 5. Arah Desain & Arsitektur Flutter yang Disepakati

- **Palet warna:** **Slate & Ocean Teal** (mengacu ke web KaryaHR):
  - Light: background cool-slate (`#F3F6F9`), card putih (`#FFFFFF`), primary Ocean Teal (`#0D7C72`-an, setara `oklch(0.5 0.125 184)`), foreground slate gelap.
  - Dark: **Midnight Slate** (bukan hitam pekat, setara `oklch(0.235 0.02 256)`), card terangkat (`oklch(0.28 0.022 256)`), primary soft luminous teal (`oklch(0.73 0.12 182)`), destructive tetap kontras WCAG AA (minimal 4.5:1).
- **Bahasa UI:** Bahasa Indonesia, ramah pengguna, mobile-first dengan touch target minimal 44–48 dp.
- **Stack rekomendasi:**
  - `flutter_riverpod` (state management)
  - `go_router` (routing + auth redirect)
  - `dio` (HTTP client + auth interceptor)
  - `flutter_secure_storage` (Bearer token)
  - `geolocator` (GPS + `position.isMocked`)
  - `image_picker` (kamera selfie & struk, kompresi gambar)
  - `device_info_plus` (`device_name` saat login)
  - `intl` (format Rupiah & tanggal Indonesia)
- **Struktur folder target:** *feature-first* di bawah `lib/`:
  - `lib/core/` (config, theme, network/dio, storage, utils)
  - `lib/features/auth/`
  - `lib/features/attendance/`
  - `lib/features/leaves/`
  - `lib/features/overtimes/`
  - `lib/features/approvals/`
  - `lib/features/reimbursements/`
  - `lib/features/payslips/`
  - `lib/features/loans/`

---

## 6. Roadmap Implementasi

1. **Fase 1:** Fondasi (`core/`), tema Light/Dark, `ApiClient`, Auth (Login, Session restore `/auth/me`, Logout).
2. **Fase 2:** Beranda & Absensi (status hari ini, jam server, Clock-In/Out WFO/WFA, jarak geofence, selfie, anti-mock GPS, riwayat bulanan).
3. **Fase 3:** Pengajuan ESS (Cuti & izin + delegasi + lampiran, Lembur, Reimbursement + plafon + struk).
4. **Fase 4:** MSS & Finansial Pribadi (Tab Persetujuan Tim, Slip Gaji owner-only + sensor nominal, Kasbon & cicilan).

---

## 7. Standar Desain & Skill UI/UX Baku (`.agents/skills/`)

Gunakan skill berikut saat membuat, merombak, atau mengaudit UI/UX, copywriting, dan animasi di **KaryaHR**:

1. **`anti-ai-slop`** (`.agents/skills/anti-ai-slop/SKILL.md`) — Larang klise AI (gradien ungu generik, blur-blob berlebih, card soup, duplikasi tombol, copy template); kunci ke token Slate & Ocean Teal / Midnight Slate.
2. **`impeccable`** (`.agents/skills/impeccable/SKILL.md`) — *Craft*, ritme tipografi/spasi, empty state seimbang, dan rubric audit 5 sumbu.
3. **`taste-skill`** (`.agents/skills/taste-skill/SKILL.md`) — *Art direction*, satu fokus hero per layar, *progressive disclosure*, dan ergonomi *thumb-zone*.
4. **`emil-design-engineering`** (`.agents/skills/emil-design-engineering/SKILL.md`) — Keputusan kapan tidak menganimasikan, durasi 150–300ms, `ease-out`, gesture+haptic, dan animasi finite (ramah `pumpAndSettle()`).
5. **`web-design-guide`** (`.agents/skills/web-design-guide/SKILL.md`) — Kontras WCAG AA, `Semantics`/`aria-label`, touch target 44–48dp, `tabular-nums`, format Rupiah/`id_ID`, ellipsis loading, dan error yang actionable.
