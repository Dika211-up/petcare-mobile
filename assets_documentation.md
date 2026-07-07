# Dokumentasi Aset & Desain — PetCare Mobile

Dokumen ini merinci asal-usul seluruh aset visual, pustaka desain, tipografi, ikon, dan dependensi media yang digunakan dalam pengembangan aplikasi **PetCare Mobile** (Flutter).

---

## 🎨 1. Desain & Styling Antarmuka (UI)

Aplikasi menggunakan standar **Flutter Material Design 3** dengan sistem pewarnaan kustom yang didefinisikan di [`lib/shared/app_colors.dart`](file:///c:/Users/dhika/.gemini/antigravity-ide/scratch/petcare-mobile/lib/shared/app_colors.dart) dan tema lengkap di [`lib/shared/app_theme.dart`](file:///c:/Users/dhika/.gemini/antigravity-ide/scratch/petcare-mobile/lib/shared/app_theme.dart).

### Skema Warna Utama (`AppColors`)

| Peran | Konstanta | Hex | Penggunaan |
|---|---|---|---|
| Primary (Brand) | `AppColors.primaryGreen` | `#0A714E` | Tombol utama, nav aktif, fokus input |
| Accent Yellow | `AppColors.accentYellow` | `#FFF3C2` | Tombol sekunder, highlight lembut |
| Orange Accent | `AppColors.orangeAccent` | `#FF9F43` | Timeline monitoring, badge tertiary |
| Background | `AppColors.background` | `#F4F1FA` | Latar belakang halaman (Light) |
| Card | `AppColors.cardBg` | `#FFFFFF` | Surface kartu & input |
| Dark BG | `Color(0xFF1A1A2E)` | `#1A1A2E` | Latar belakang utama (Dark Mode) |
| Dark Surface | `Color(0xFF24243C)` | `#24243C` | Surface kartu (Dark Mode) |

> **Catatan Penting:** Meskipun ada konstanta bernama `AppColors.primaryPurple` di codebase lama, konstanta tersebut **sebenarnya menyimpan warna hijau `#0A714E`** (bukan ungu). Ini adalah warisan penamaan yang tidak konsisten — gunakan referensi warna di atas sebagai acuan yang benar.

### Sistem Tema (`app_theme.dart`)
- **Light Mode**: Background putih bersih, surface card putih, teks gelap `#121318`.
- **Dark Mode**: Background premium indigo gelap `#1A1A2E`, surface card `#24243C`.
- Toggle tema disimpan secara persisten di `SharedPreferences` dan dikelola oleh `ProviderAutentikasi`.

---

## ✍️ 2. Tipografi (Typography)

| Atribut | Detail |
|---|---|
| **Package** | `google_fonts: ^6.2.1` |
| **Font Family** | **Lexend Deca** (sans-serif geometris premium, sangat terbaca) |
| **Pemuatan** | Dinamis dari Google Fonts API saat runtime (tidak di-bundle offline) |

Hierarki tipografi dibangun dari token di [`color.md`](color.md) dan diimplementasikan via `app_theme.dart`. Berat font menggunakan transisi `700 → 600 → 500 → 400` untuk membedakan level heading, label, dan body text.

---

## 📐 3. Ikon (Icons)

Aplikasi **tidak menggunakan file ikon bitmap eksternal** agar ukuran APK tetap kecil.

| Sumber | Detail |
|---|---|
| **Material Icons** | Ikon bawaan Flutter — `Icons.pets_rounded`, `Icons.videocam_rounded`, dll. |
| **Cupertino Icons** | `cupertino_icons: ^1.0.8` — Ikon gaya iOS untuk komponen dialog alert native |

---

## 👤 4. Avatar & Foto Profil

### Avatar Default (DiceBear)
- **Sumber**: [DiceBear Avatar API](https://api.dicebear.com/) v7.x
- **Format URL**: `https://api.dicebear.com/7.x/adventurer/png?seed=<nama_pengguna>`
- **Alasan PNG**: Digunakan format `.png` (bukan `.svg` default DiceBear) karena Flutter SDK standar tidak bisa decode SVG tanpa library tambahan.

### Foto Profil Custom
- Pengguna dapat mengunggah foto dari galeri via package **`image_picker: ^1.2.2`**.
- Gambar dikonversi ke **Base64** sebelum dikirim ke backend Laravel.
- Dikelola di [`edit_profile_screen.dart`](file:///c:/Users/dhika/.gemini/antigravity-ide/scratch/petcare-mobile/lib/customer/profil/edit_profile_screen.dart) dan dirender oleh [`avatar_widget.dart`](file:///c:/Users/dhika/.gemini/antigravity-ide/scratch/petcare-mobile/lib/shared/avatar_widget.dart).

---

## 🖼️ 5. Asset Lokal (`assets/`)

Asset lokal yang ter-bundle dalam aplikasi (terdaftar di `pubspec.yaml`):

| File | Path | Fungsi |
|---|---|---|
| `icon.png` | `assets/icons/icon.png` | Ikon launcher aplikasi |
| `funny_cat.jpg` | `assets/images/funny_cat.jpg` | Foto kucing dekoratif (hero/banner) |
| `persian_cat.png` | `assets/images/persian_cat.png` | Ilustrasi kucing Persia |
| `calico_cat.jpg` | `assets/images/calico_cat.jpg` | Ilustrasi kucing Calico |

Asset UML dan referensi desain disimpan di `assets/uml/` dan `assets/ref/` — **tidak di-bundle** ke aplikasi, hanya untuk dokumentasi.

---

## 📦 6. Seluruh Dependensi (`pubspec.yaml`)

### Dependencies Utama

| Package | Versi | Fungsi |
|---|---|---|
| `http` | `^1.2.1` | REST client untuk komunikasi JSON dengan backend Laravel |
| `provider` | `^6.1.2` | State management: tema global, profil user, CRUD hewan |
| `shared_preferences` | `^2.3.2` | Penyimpanan lokal: auth token, preferensi tema, status monitoring per-user |
| `table_calendar` | `^3.1.1` | Widget kalender interaktif pada form booking reservasi |
| `google_fonts` | `^6.2.1` | Font Lexend Deca |
| `image_picker` | `^1.2.2` | Akses galeri/kamera perangkat untuk upload foto profil |
| `flutter_local_notifications` | `^22.0.1` | Push notifikasi lokal in-app |
| `cupertino_icons` | `^1.0.8` | Ikon gaya iOS untuk dialog alert native |

### Dev Dependencies

| Package | Versi | Fungsi |
|---|---|---|
| `flutter_lints` | `^6.0.0` | Lint rules untuk menjaga kualitas kode |
| `flutter_test` | (SDK) | Framework testing bawaan Flutter |
