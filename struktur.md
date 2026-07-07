# PetCare Flutter — Dokumentasi Arsitektur & Struktur Proyek

## 1. Standar Penulisan Folder (`lib/`)

Kita menggunakan pendekatan **Feature-Based Module** agar kode tidak menumpuk di satu tempat.

```text
lib/
├── main.dart                         # Inisialisasi awal, MultiProvider, & Route Config
├── main_navigation.dart              # Bottom Nav Bar (Beranda, Riwayat, Monitoring, Konsultasi, Profil)
│
├── auth/                             # Modul Autentikasi
│   ├── splash_screen.dart            # Splash screen (cek token → redirect otomatis)
│   ├── welcome_screen.dart           # Halaman landing awal (Login / Register)
│   ├── login_screen.dart             # Form Login
│   ├── register_screen.dart          # Form Registrasi akun baru
│   └── forgot_password_screen.dart   # Form Lupa Password
│
├── shared/                           # Komponen & Utilitas Global Bersama
│   ├── app_colors.dart               # Konstanta warna seluruh aplikasi (AppColors)
│   ├── app_theme.dart                # ThemeData Light & Dark (Material Design 3)
│   ├── app_text_field.dart           # Widget input field reusable (AppTextField)
│   ├── app_utils.dart                # Helper functions / utilitas umum
│   ├── animated_fade_in.dart         # Widget animasi fade-in reusable
│   ├── avatar_widget.dart            # Widget avatar pengguna (DiceBear / custom photo)
│   ├── custom_button.dart            # Komponen tombol reusable (Primary & Outlined)
│   ├── konfigurasi_api.dart          # Konfigurasi Base URL & HTTP helpers
│   ├── payment_method_sheet.dart     # Bottom sheet pilihan metode pembayaran
│   ├── providers/                    # State Management (Provider)
│   │   ├── provider_autentikasi.dart # State profil pengguna & riwayat kunjungan
│   │   └── provider_hewan.dart       # State CRUD hewan peliharaan
│   └── services/                     # Layer Service (business logic / API call)
│       └── notification_service.dart # Manajemen push notifikasi lokal
│
└── customer/                         # Modul Utama Role Customer
    ├── customer_home.dart            # Halaman Beranda (kartu hewan, layanan, life update)
    ├── detail_klinik.dart            # Halaman detail informasi klinik
    ├── widgets/                      # Widget reusable khusus Customer
    │   └── greeting_card.dart        # Kartu sapaan pengguna di Beranda
    ├── layanan/                      # Modul Booking Layanan (Grooming & Penitipan)
    │   ├── form_booking.dart         # Wizard form booking multi-step
    │   └── driver_tracking_screen.dart # Simulasi pelacakan driver antar-jemput
    ├── monitoring/                   # Modul Monitoring IoT Kandang
    │   └── monitoring_page.dart      # Live CCTV & sensor suhu kandang
    ├── konsultasi/                   # Modul Konsultasi Dokter Hewan
    │   ├── konsultasi_online_screen.dart # Halaman daftar & janji konsultasi
    │   └── chat_screen.dart          # Ruang chat tele-triage dengan dokter
    └── profil/                       # Modul Manajemen Profil & Akun
        ├── profil_screen.dart        # Halaman utama profil pengguna
        ├── edit_profile_screen.dart  # Form edit nama, avatar, & info akun
        ├── manage_pets_screen.dart   # CRUD hewan peliharaan (tambah/edit/hapus)
        ├── riwayat_screen.dart       # Riwayat seluruh kunjungan/booking
        ├── notifikasi_screen.dart    # Pusat notifikasi in-app
        ├── pengaturan_screen.dart    # Pengaturan tema (Dark/Light) & preferensi
        └── bantuan_screen.dart       # Halaman bantuan & FAQ
```

---

## 2. Assets (`assets/`)

```text
assets/
├── icons/
│   └── icon.png              # Ikon launcher aplikasi
└── images/
    ├── funny_cat.jpg          # Foto kucing dekoratif (hero/banner)
    ├── persian_cat.png        # Foto kucing Persia (ilustrasi)
    └── calico_cat.jpg         # Foto kucing Calico (ilustrasi)
```

> **Catatan:** Diagram UML (Use Case, Class Diagram, Activity) tersimpan di `assets/uml/` dan gambar referensi di `assets/ref/`. Keduanya tidak di-bundle ke aplikasi (tidak terdaftar di `pubspec.yaml`).

---

## 3. Konvensi Penamaan File

| Konteks | Konvensi | Contoh |
|---|---|---|
| Screen / Page | `snake_case_screen.dart` | `login_screen.dart` |
| Provider | `provider_nama.dart` | `provider_hewan.dart` |
| Service | `nama_service.dart` | `notification_service.dart` |
| Widget Reusable | `nama_widget.dart` | `custom_button.dart` |
| Konfigurasi | `konfigurasi_nama.dart` | `konfigurasi_api.dart` |

---

## 4. Alur Navigasi

```
SplashScreen
    ├── (ada token)  → MainNavigation
    │                   ├── [0] CustomerHome
    │                   ├── [1] RiwayatScreen
    │                   ├── [2] MonitoringPage
    │                   ├── [3] KonsultasiOnlineScreen
    │                   └── [4] ProfilScreen
    └── (tidak ada)  → WelcomeScreen
                        ├── LoginScreen
                        └── RegisterScreen
```