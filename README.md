# PetCare Mobile — README & Product Requirement Document (PRD)

## Identitas Proyek

| Atribut | Detail |
|---|---|
| **Nama Proyek** | PetCare Mobile App |
| **Platform** | Flutter (Mobile) + Laravel (Backend) |
| **Versi** | 1.0.0+1 |
| **Metodologi** | Waterfall |
| **Backend Live** | Cloud (Railway hosting) |

---

## Visi & Misi

> **Mendigitalisasi operasional klinik hewan** melalui fitur otomasi booking, IoT Monitoring kandang secara real-time, dan Tele-triage konsultasi medis jarak jauh.

**Masalah yang diselesaikan:**
- ❌ Antrean klinik yang berantakan dan tidak terprediksi
- ❌ Kecemasan pemilik hewan saat menitipkan hewan peliharaannya
- ❌ Sulitnya akses konsultasi darurat dengan dokter hewan

**Solusi:**
- ✅ Smart Booking berbasis slot waktu real-time
- ✅ Live CCTV + sensor IoT kandang
- ✅ Chat Konsultasi Medis (Tele-triage) dengan dokter hewan

---

## Tech Stack

| Layer | Teknologi |
|---|---|
| **Mobile Frontend** | Flutter (Dart) — SDK `^3.11.4` |
| **Backend / API** | Laravel (PHP) |
| **Database** | MySQL |
| **Deployment Backend** | Cloud (Railway) |
| **Version Control** | GitHub |
| **State Management** | Provider `^6.1.2` |
| **Font** | Lexend Deca via Google Fonts `^6.2.1` |

---

## Spesifikasi Fitur (Functional Requirements)

### FR-01: Autentikasi Multi-Step
- Login, Register, dan Lupa Password untuk role **Customer**.
- Session berbasis Bearer Token yang disimpan secara lokal via `shared_preferences`.
- Splash screen cek token otomatis untuk redirect ke halaman yang tepat.

### FR-02: Smart Booking Engine
- Reservasi **Grooming** & **Penitipan** berbasis kalender interaktif (`table_calendar`).
- Alur wizard multi-step: Pilih Layanan → Pilih Hewan & Opsi Pengantaran → Konfirmasi & Pembayaran.
- Opsi layanan **antar-jemput** dengan simulasi driver.

### FR-03: Simulasi Driver (Internal Logic)
- Sistem mengacak data driver dummy (nama & nomor plat) secara otomatis setelah pembayaran valid.
- Ditampilkan di `driver_tracking_screen.dart` dengan UI tracking animasi.

### FR-04: IoT Monitoring Kandang
- Streaming live video CCTV kandang via URL embed.
- Pembacaan data sensor suhu & kondisi kandang.
- Status monitoring aktif disimpan per-user di `shared_preferences`.

### FR-05: Rekam Medis & Tele-Triage
- Daftar sesi konsultasi dengan dokter hewan.
- Ruang chat real-time antara customer dan dokter.

### FR-06: Manajemen Profil & Hewan
- Edit profil: nama, avatar (DiceBear / upload dari galeri).
- CRUD hewan peliharaan (tambah, lihat, edit, hapus).
- Riwayat seluruh kunjungan & booking.

### FR-07: Notifikasi & Pengaturan
- Push notifikasi lokal via `flutter_local_notifications`.
- Toggle Dark Mode / Light Mode.
- Halaman bantuan & FAQ.

---

## Diagram UML

### Use Case Diagram
![Use Case](assets/uml/usecasecustomer.png)

### Class Diagram
![Class Diagram](assets/uml/classdiagram.png)

### Activity Diagram — Grooming
![Activity Grooming](assets/uml/activitygrooming.png)

### Activity Diagram — Penitipan
![Activity Penitipan](assets/uml/activitypenitipan.png)

### Activity Diagram — Konsultasi
![Activity Konsultasi](assets/uml/activitykonsultasi.png)

---

## Cara Menjalankan Proyek

### Prerequisites
- Flutter SDK `^3.11.4`
- Dart SDK (bundled dengan Flutter)
- Android Studio / VS Code dengan Flutter extension
- Emulator Android / iOS Simulator / HP Fisik

### Langkah Instalasi

```bash
# 1. Clone repository
git clone <repository-url>
cd petcare-mobile

# 2. Install dependencies
flutter pub get

# 3. Jalankan aplikasi
flutter run
```

> Untuk konfigurasi koneksi ke backend (lokal vs. produksi), lihat [`dokumentasi_api.md`](dokumentasi_api.md).

---

## Struktur Proyek

Lihat [`struktur.md`](struktur.md) untuk dokumentasi arsitektur folder lengkap.

---

## Dependensi Utama

| Package | Versi | Fungsi |
|---|---|---|
| `http` | `^1.2.1` | REST client untuk komunikasi dengan API Laravel |
| `provider` | `^6.1.2` | State management global |
| `shared_preferences` | `^2.3.2` | Penyimpanan lokal persisten (token, tema, preferensi) |
| `table_calendar` | `^3.1.1` | Widget kalender interaktif untuk form booking |
| `google_fonts` | `^6.2.1` | Font Lexend Deca |
| `image_picker` | `^1.2.2` | Akses galeri/kamera untuk upload foto profil |
| `flutter_local_notifications` | `^22.0.1` | Push notifikasi lokal in-app |
| `cupertino_icons` | `^1.0.8` | Ikon gaya iOS untuk komponen dialog |