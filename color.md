---
name: PetCare Green — Design Token System
version: 1.0
updated: 2026-07-04
---

# Design Token System — PetCare Mobile

Dokumen ini adalah **sumber kebenaran tunggal (single source of truth)** untuk seluruh token desain visual aplikasi PetCare Mobile. Semua warna, tipografi, dan spacing di bawah ini diimplementasikan di [`lib/shared/app_colors.dart`](file:///c:/Users/dhika/.gemini/antigravity-ide/scratch/petcare-mobile/lib/shared/app_colors.dart) dan [`lib/shared/app_theme.dart`](file:///c:/Users/dhika/.gemini/antigravity-ide/scratch/petcare-mobile/lib/shared/app_theme.dart).

---

## 🎨 Color Tokens

### Surface & Background

| Token | Hex | Dart | Keterangan |
|---|---|---|---|
| `surface` | `#FDFDFD` | `Colors.white` | Surface netral bersih |
| `surface-container` | `#F4F1FA` | `AppColors.background` | Container light |
| `surface-container-high` | `#EDE7F6` | — | Container elevated |
| `surface-container-highest` | `#E5E7EB` | `AppColors.divider` | Border / divider |
| `background` | `#F4F1FA` | `AppColors.background` | Background halaman |
| `on-surface` | `#121318` | `AppColors.textPrimary` | Teks utama di atas surface |
| `on-surface-variant` | `#555555` | `AppColors.textSecondary` | Teks sekunder / hint |

### Dark Mode Surface

| Token | Hex | Keterangan |
|---|---|---|
| `inverse-surface` | `#1A1A2E` | Background utama Dark Mode |
| `dark-card-surface` | `#24243C` | Surface kartu Dark Mode |
| `inverse-on-surface` | `#FDFDFD` | Teks di atas surface gelap |

### Primary (Brand Green)

| Token | Hex | Dart | Keterangan |
|---|---|---|---|
| `primary` | `#0A714E` | `AppColors.primaryGreen` | Warna brand utama |
| `on-primary` | `#FFFFFF` | `Colors.white` | Teks di atas primary |
| `primary-container` | `#07543A` | — | Varian primary lebih gelap |
| `on-primary-container` | `#E6FFF2` | — | Teks di atas primary-container |
| `primary-fixed` | `#E6FFF2` | `AppColors.primaryLight` | Latar aksen hijau lembut |
| `surface-tint` | `#0A714E` | — | Tint overlay Material3 |

### Secondary (Accent Yellow)

| Token | Hex | Dart | Keterangan |
|---|---|---|---|
| `secondary` | `#FFF3C2` | `AppColors.accentYellow` | Warna aksen kuning lembut |
| `on-secondary` | `#121318` | `Colors.black` | Teks di atas secondary |
| `secondary-container` | `#FFFAEC` | — | Container secondary lembut |
| `on-secondary-container` | `#0A714E` | — | Teks di atas secondary-container |

### Tertiary (Orange)

| Token | Hex | Dart | Keterangan |
|---|---|---|---|
| `tertiary` | `#FF9F43` | `AppColors.orangeAccent` | Aksen oranye (monitoring, badge) |
| `on-tertiary` | `#FFFFFF` | `Colors.white` | Teks di atas tertiary |
| `tertiary-container` | `#FFD8A8` | — | Container tertiary lembut |

### Error

| Token | Hex | Dart | Keterangan |
|---|---|---|---|
| `error` | `#EF4444` | `AppColors.error` | Warna error / destruktif |
| `on-error` | `#FFFFFF` | `Colors.white` | Teks di atas error |
| `error-container` | `#FFD6E4` | — | Container error lembut |
| `on-error-container` | `#FF6B6B` | — | Teks di atas error-container |

### Outline / Border

| Token | Hex | Dart | Keterangan |
|---|---|---|---|
| `outline` | `#888888` | — | Border medium |
| `outline-variant` | `#E5E7EB` | `AppColors.divider` | Border halus / divider |

---

## ✍️ Typography Tokens

Font family: **Lexend Deca** (diimplementasikan via `google_fonts: ^6.2.1`)

| Token | Size | Weight | Line Height | Letter Spacing | Penggunaan |
|---|---|---|---|---|---|
| `headline-xl` | 40px | 700 | 48px | -1px | Judul besar (halaman kosong) |
| `headline-lg` | 32px | 700 | 40px | -0.5px | Heading utama halaman |
| `headline-lg-mobile` | 24px | 700 | 32px | — | Heading mobile |
| `headline-md` | 24px | 600 | 32px | — | Nama hewan / kartu utama |
| `body-lg` | 18px | 400 | 28px | — | Teks konten penting |
| `body-md` | 16px | 400 | 24px | — | Teks body standar |
| `label-md` | 14px | 600 | 20px | — | Label, chip, badge |
| `label-sm` | 12px | 500 | 16px | — | Caption, metadata kecil |

---

## 📐 Spacing & Layout Tokens

### Spacing Scale (Base-8)

| Token | Value | Keterangan |
|---|---|---|
| `stack-sm` | 0.5rem (8px) | Jarak antar elemen dalam satu komponen |
| `stack-md` | 1rem (16px) | Jarak antar komponen |
| `stack-lg` | 1.5rem (24px) | Jarak antar grup komponen |
| `section-gap` | 2.5rem (40px) | Jarak antar section halaman |
| `margin-mobile` | 1.25rem (20px) | Margin horizontal halaman mobile |
| `gutter-mobile` | 1rem (16px) | Gutter grid mobile |

### Border Radius

| Token | Value | Keterangan |
|---|---|---|
| `rounded-sm` | 4px | Input kecil, checkbox |
| `rounded` | 8px | Input field, tombol standar |
| `rounded-md` | 12px | Badge, chip, tag |
| `rounded-lg` | 16px | Kartu (Pet Card, Booking Card) |
| `rounded-xl` | 24px | Bottom sheet, modal besar |
| `rounded-full` | 9999px | Avatar, pill button |

---

## 🧱 Brand & Style Rationale

### Filosofi Desain
Desain berpusat pada **kepercayaan, kehangatan, dan efisiensi modern**. Target pengguna adalah pemilik hewan yang menganggap hewan mereka sebagai anggota keluarga — antarmuka harus terasa **profesional (klinis/aman)** sekaligus **ramah (caring/warm)**.

Pendekatan visual: **Corporate Modern + Minimalist** dengan white space luas untuk mengurangi cognitive load, terutama saat alur tele-triage dan monitoring kandang yang penuh informasi.

### Keputusan Warna
- **Hijau (#0A714E)**: Dipilih karena konotasi alam, menenangkan, dan klinis — identik dengan dunia medis/veteriner yang dipercaya.
- **Kuning Pastel (#FFF3C2)**: Aksen hangat yang mengundang — melunakkan kesan klinis tanpa kehilangan profesionalisme.
- **Oranye (#FF9F43)**: Digunakan secara terbatas untuk elemen aksi yang membutuhkan perhatian (status monitoring, badge peringatan).

### Aksesibilitas
- Semua teks di atas tombol hijau menggunakan putih (`Colors.white`) — kontras tinggi.
- Semua teks di atas latar kuning/krem wajib menggunakan hitam (`Colors.black` / `AppColors.textPrimary`).
- Minimum tap target: **44px** tinggi untuk semua elemen interaktif.

---

## 🧩 Component Guidelines

### Buttons
| Varian | Background | Teks | Border Radius |
|---|---|---|---|
| Primary | `#0A714E` | `#FFFFFF` bold | 12px |
| Secondary | `#FFF3C2` atau `#E6FFF2` | `#121318` | 12px |
| Outlined | Transparan | `#0A714E` | 12px |
| Destruktif | `#EF4444` | `#FFFFFF` | 12px |

### Cards (Pet & Booking)
- Background: `#FFFFFF`, border radius `16px`, shadow lembut (`alpha: 0.04`).
- Pet card: avatar circular di kiri, nama dalam `headline-md`, status dalam chip kecil.

### Chips & Badges
- Pill-shaped (`border-radius: 9999px`), background semi-transparan sesuai warna status.
- Status booking: Pending (kuning), Confirmed (hijau), Completed (abu-abu), Cancelled (merah).

### Input Fields
- Border `1px #E5E7EB`, border radius `8px`.
- Focus state: border berubah menjadi `#0A714E`.
- Placeholder: warna abu-abu netral `#888888`.

### Bottom Navigation Bar (Mobile Customer)
- 5 tab: **Beranda, Riwayat, Monitoring, Konsultasi, Profil**.
- Ikon `24px`. Active state: background `rgba(#0A714E, 10%)` + ikon & label `#0A714E`.

### Elevation & Depth
| Level | Elemen | Deskripsi |
|---|---|---|
| Level 0 | Background | `#F4F1FA` — halaman utama |
| Level 1 | Cards / Inputs | White + shadow lembut `alpha: 0.04` |
| Level 2 | Modals / Bottom Sheets | Shadow lebih kuat |
| Interactive | Buttons on-press | Inner shadow ringan untuk efek taktil |