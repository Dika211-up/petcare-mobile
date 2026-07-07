# Dokumentasi & Panduan API — PetCare Mobile

Dokumen ini menjelaskan konfigurasi dan arsitektur komunikasi API antara aplikasi **Flutter** dan backend **Laravel** untuk kebutuhan pengujian (*testing*) maupun demo presentasi Tugas Akhir.

---

## 🔌 1. Arsitektur & Mekanisme Koneksi

Aplikasi **PetCare Mobile (Flutter)** berkomunikasi dengan **PetCare Backend (Laravel)** melalui konsep **Client-Server** berbasis REST API.

### Mode Deployment

| Mode | Base URL | Kapan Digunakan |
|---|---|---|
| **Produksi** | *(URL backend produksi — lihat `konfigurasi_api.dart`)* | Default — server live di cloud |
| **Lokal (Emulator Android)** | `http://10.0.2.2:8000/api` | Testing via emulator Android |
| **Lokal (HP Fisik)** | `http://192.168.x.x:8000/api` | Testing via perangkat fisik di jaringan yang sama |
| **Lokal (iOS / Web)** | `http://localhost:8000/api` | Testing via simulator iOS atau Flutter Web |

> Konfigurasi URL dikelola di satu tempat: [`konfigurasi_api.dart`](file:///c:/Users/dhika/.gemini/antigravity-ide/scratch/petcare-mobile/lib/shared/konfigurasi_api.dart)

---

## ⚙️ 2. Konfigurasi `konfigurasi_api.dart`

### Status Sekarang — Mode Produksi (Aktif)

```dart
// MODE PRODUKSI (AKTIF)
static const String baseUrl = 'https://<url-backend-produksi>/api'; // lihat konfigurasi_api.dart
```

### Beralih ke Mode Lokal

Uncomment blok berikut dan comment baris produksi:

```dart
// MODE LOKAL
static const String _ipLokal = '10.0.2.2';    // Emulator Android
// static const String _ipLokal = '192.168.0.9'; // HP Fisik (ganti dengan IP laptop Anda)
static const String _port = '8000';

static String get baseUrl {
  if (kIsWeb) return 'http://localhost:$_port/api';
  if (Platform.isAndroid) return 'http://$_ipLokal:$_port/api';
  return 'http://localhost:$_port/api'; // iOS simulator / desktop
}
```

---

## 🛠️ 3. Cara Menjalankan Aplikasi (Lokal)

Aplikasi Flutter **tidak dapat berdiri sendiri** dan membutuhkan server Laravel agar fitur login, data hewan, dan riwayat kunjungan dapat bekerja.

### Langkah-langkah:

1. **Jalankan Backend Laravel:**
   ```bash
   php artisan serve
   ```
   Server akan berjalan di `http://127.0.0.1:8000`.

2. **Jalankan Flutter:**
   ```bash
   flutter run
   ```

---

## 🖥️ 4. Panduan Khusus Presentasi / Demo (HP Fisik)

Saat presentasi di kelas atau demo menggunakan HP fisik, laptop dan HP harus terhubung ke **jaringan Wi-Fi yang sama** (atau gunakan hotspot HP ke laptop).

### Masalah Umum:
IP laptop berubah otomatis saat terhubung ke Wi-Fi baru. HP fisik tidak bisa konek ke Laravel jika IP-nya salah.

### Solusi (4 Langkah):

1. Cari IP lokal laptop via CMD:
   ```bash
   ipconfig
   # Lihat bagian: IPv4 Address → misal 192.168.1.15
   ```

2. Buka [`konfigurasi_api.dart`](file:///c:/Users/dhika/.gemini/antigravity-ide/scratch/petcare-mobile/lib/shared/konfigurasi_api.dart), ubah `_ipLokal`:
   ```diff
   - static const String _ipLokal = '10.0.2.2';
   + static const String _ipLokal = '192.168.1.15'; // IP laptop Anda di Wi-Fi kelas
   ```

3. Jalankan Laravel dengan host terbuka:
   ```bash
   php artisan serve --host=0.0.0.0
   ```

4. Restart Flutter. Aplikasi langsung terhubung! ✅

---

## 📂 5. Daftar Endpoint API yang Digunakan

### Autentikasi

| Method | Endpoint | Kegunaan | Dipanggil dari |
|:---|:---|:---|:---|
| `POST` | `/api/login` | Login akun pengguna | `login_screen.dart` |
| `POST` | `/api/register` | Registrasi akun baru | `register_screen.dart` |
| `POST` | `/api/logout` | Logout & invalidasi token | `profil_screen.dart` |

### Profil & Akun

| Method | Endpoint | Kegunaan | Dipanggil dari |
|:---|:---|:---|:---|
| `GET` | `/api/profile` | Ambil data profil pengguna | `ProviderAutentikasi` |
| `POST` | `/api/profile/update` | Update nama / avatar | `edit_profile_screen.dart` |

### Hewan Peliharaan

| Method | Endpoint | Kegunaan | Dipanggil dari |
|:---|:---|:---|:---|
| `GET` | `/api/pets` | Ambil daftar hewan | `ProviderHewan` |
| `POST` | `/api/pets` | Tambah hewan peliharaan | `manage_pets_screen.dart` |
| `PUT` | `/api/pets/{id}` | Update data hewan | `manage_pets_screen.dart` |
| `DELETE` | `/api/pets/{id}` | Hapus data hewan | `manage_pets_screen.dart` |

### Booking & Riwayat

| Method | Endpoint | Kegunaan | Dipanggil dari |
|:---|:---|:---|:---|
| `GET` | `/api/bookings/my` | Ambil riwayat kunjungan | `riwayat_screen.dart` |
| `POST` | `/api/bookings` | Buat booking baru | `form_booking.dart` |

### Monitoring

| Method | Endpoint | Kegunaan | Dipanggil dari |
|:---|:---|:---|:---|
| `GET` | `/api/monitoring/active` | Status IoT & CCTV kandang | `monitoring_page.dart` |

### Konsultasi

| Method | Endpoint | Kegunaan | Dipanggil dari |
|:---|:---|:---|:---|
| `GET` | `/api/konsultasi` | Daftar sesi konsultasi | `konsultasi_online_screen.dart` |
| `GET` | `/api/konsultasi/{id}/messages` | Ambil pesan chat | `chat_screen.dart` |
| `POST` | `/api/konsultasi/{id}/messages` | Kirim pesan chat | `chat_screen.dart` |

---

## 🔐 6. HTTP Headers Standar

Setiap request yang memerlukan autentikasi harus menyertakan header berikut (sudah di-handle oleh `KonfigurasiApi.authHeaders(token)`):

```json
{
  "Content-Type": "application/json",
  "Accept": "application/json",
  "Authorization": "Bearer <token>"
}
```

Token diperoleh dari `SharedPreferences` dengan key `auth_token` yang disimpan saat login berhasil.
