# CHANGELOG — PetCare Mobile (Flutter)

Semua perubahan penting pada aplikasi ini akan didokumentasikan di sini.
Format mengikuti [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

---

## [Unreleased]

> Fitur yang sedang dalam pengembangan atau belum dirilis ke versi stabil.

- Tidak ada perubahan yang tertunda saat ini.

---

## [1.0.0] — 2026-07-04

> Versi final presentasi Tugas Akhir. Semua fitur inti selesai dan terhubung ke backend live di cloud.

### ✅ Added
- Koneksi ke backend produksi (cloud hosting via Railway)
- Package `flutter_local_notifications: ^22.0.1` untuk notifikasi in-app
- Halaman `notifikasi_screen.dart` — pusat notifikasi pengguna
- Halaman `bantuan_screen.dart` — FAQ dan bantuan pengguna
- Halaman `pengaturan_screen.dart` — toggle Dark Mode / Light Mode
- Halaman `forgot_password_screen.dart` — alur lupa password
- Halaman `welcome_screen.dart` — halaman landing pilihan Login/Register
- Widget `animated_fade_in.dart` — animasi masuk reusable
- Widget `avatar_widget.dart` — render avatar (DiceBear / foto custom)
- Widget `app_text_field.dart` — komponen input form terpusat
- Widget `app_utils.dart` — helper utilities umum
- Widget `payment_method_sheet.dart` — bottom sheet pilihan pembayaran
- `notification_service.dart` di `shared/services/` — manajemen push notifikasi lokal
- `greeting_card.dart` di `customer/widgets/` — kartu sapaan di beranda
- `app_theme.dart` — ThemeData lengkap (Light & Dark) berbasis Material Design 3

### 🔄 Changed
- Mode koneksi API diubah dari lokal ke **produksi (cloud)** — konfigurasi di `konfigurasi_api.dart`
- Nama folder `booking/` diubah menjadi `layanan/` agar lebih representatif (mencakup Grooming & Penitipan)
- `driver_tracking_screen.dart` dipindah ke dalam `customer/layanan/`
- Font aplikasi distandarisasi ke **Lexend Deca** via `google_fonts`
- Sistem tema diterapkan global via `app_theme.dart` + `ChangeNotifierProvider`
- `riwayat_screen.dart` dipindahkan ke dalam `customer/profil/` (dari root customer)

### 🐛 Fixed
- Perbaikan alur navigasi setelah logout — redirect ke `WelcomeScreen` bukan `LoginScreen` langsung
- Perbaikan koneksi emulator Android yang tidak konsisten akibat perubahan IP lokal

---

## [0.5.0] — 2026-06-20

> Sprint 5 — Finalisasi Modul Konsultasi & Monitoring

### ✅ Added
- `chat_screen.dart` — ruang chat tele-triage antara customer dan dokter
- `konsultasi_online_screen.dart` — daftar sesi konsultasi & inisiasi booking konsultasi
- `monitoring_page.dart` — tampilan live CCTV kandang + sensor suhu & kelembaban

### 🔄 Changed
- Endpoint monitoring diubah dari `/api/monitoring` menjadi `/api/monitoring/active`
- Status monitoring aktif kini disimpan per-user di `shared_preferences`

---

## [0.4.0] — 2026-06-10

> Sprint 4 — Modul Booking & Simulasi Driver

### ✅ Added
- `form_booking.dart` — wizard booking multi-step (Pilih Layanan → Pilih Hewan & Pengantaran → Konfirmasi)
- `driver_tracking_screen.dart` — animasi simulasi pelacakan driver antar-jemput
- Integrasi `table_calendar: ^3.1.1` untuk pemilihan tanggal booking

### 🔄 Changed
- Kalkulasi harga otomatis: `harga × durasi_hari + biaya_gojek (Rp20.000)` jika memilih antar-jemput
- Label step 2 di booking wizard menjadi dinamis: `"Pilih Hewan & Pengantaran"` (penitipan) vs `"Pilih Hewan"` (layanan lain)

---

## [0.3.0] — 2026-05-28

> Sprint 3 — Modul Profil & Manajemen Hewan

### ✅ Added
- `profil_screen.dart` — halaman profil lengkap pengguna
- `edit_profile_screen.dart` — edit nama, email, avatar (DiceBear / upload galeri)
- `manage_pets_screen.dart` — CRUD hewan peliharaan
- `riwayat_screen.dart` — riwayat seluruh booking customer
- Integrasi `image_picker: ^1.2.2` — upload foto profil dari galeri
- Avatar default DiceBear (`adventurer/png?seed=<name>`)

### 🐛 Fixed
- Bug provider `ProviderHewan` yang tidak refresh setelah hapus hewan

---

## [0.2.0] — 2026-05-20

> Sprint 2 — Beranda & State Management

### ✅ Added
- `customer_home.dart` — halaman beranda dengan kartu hewan, menu layanan, life update
- `detail_klinik.dart` — halaman informasi klinik
- `main_navigation.dart` — bottom navigation bar 5 tab
- `provider_autentikasi.dart` — state management profil & riwayat kunjungan
- `provider_hewan.dart` — state management CRUD hewan
- Dark Mode (light/dark toggle awal)

### 🔄 Changed
- Warna brand diubah dari skema ungu ke **hijau zamrud `#0A714E`** (PetCare Green)

---

## [0.1.0] — 2026-05-15

> Sprint 1 — Fondasi Proyek & Autentikasi

### ✅ Added
- Setup awal proyek Flutter (`petcare_mobile_app`)
- `splash_screen.dart` — cek token & redirect otomatis
- `login_screen.dart` — form login dengan validasi
- `register_screen.dart` — form registrasi akun baru
- `konfigurasi_api.dart` — konfigurasi base URL & HTTP helpers
- `app_colors.dart` — konstanta warna global
- `custom_button.dart` — komponen tombol reusable
- Integrasi `http: ^1.2.1`, `provider: ^6.1.2`, `shared_preferences: ^2.3.2`
- Setup autentikasi Bearer Token via Laravel Sanctum
