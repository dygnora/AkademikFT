# AkademikFT

**AkademikFT** (*Sistem Pendukung Keputusan Penentuan Prioritas Pendampingan Akademik Mahasiswa Menggunakan Metode Fuzzy Tsukamoto*) adalah aplikasi mobile Android berbasis **Flutter**, **Riverpod**, dan **Supabase (PostgreSQL)** yang memproses data akademik mahasiswa untuk menghasilkan skor prioritas pendampingan (`0–100`) secara transparan dan dapat diaudit.

> [!NOTE]
> **AkademikFT** membaca data secara *read-only* dari proyek **Supabase** yang sama dengan aplikasi pengumpulan data **AkademikQ**, tanpa mengubah aplikasi atau skema tabel inti AkademikQ dan tanpa bergantung pada aplikasi analitik lain.

---

## Fitur Utama

1. **Dua Jalur Akses (Privasi Mahasiswa & Kontrol Dosen PA/Admin)**
   - **Cek Prioritas Mahasiswa via NIM (Default, Tanpa Login)**:
     - Halaman awal aplikasi langsung menampilkan pencarian **NIM** untuk mahasiswa tanpa perlu membuat akun.
     - Mahasiswa hanya dapat melihat status kelayakan data dan hasil perhitungan milik **NIM-nya sendiri** (daftar seluruh mahasiswa tidak pernah diekspos ke pengguna anonim).
     - Didukung fungsi PostgreSQL `SECURITY DEFINER` (`public.lookup_student_tsukamoto_by_nim`) agar aman melewati Row Level Security (RLS) tanpa membuka akses `SELECT` publik ke tabel `respondents`.
   - **Masuk Dosen PA / Admin (Opsional via Supabase Auth)**:
     - Halaman login beranimasi bertema **Sapphire-Cobalt Blue & Warm Amber** dengan judul **Masuk Dosen PA / Admin** (tanpa registrasi publik).
     - Membuka **Dashboard** penuh untuk meninjau seluruh responden, statistik, filter, riwayat lokal, serta halaman audit parameter dan 27 aturan.

2. **Dashboard Dosen PA / Admin**
   - Header **AkademikFT** dengan toggle **Mode Terang (Day) & Mode Gelap (Night)** yang tersimpan di `shared_preferences`.
   - Ringkasan statistik real-time: **Total**, **Siap Hitung**, **Belum Lengkap**, **Riwayat**, serta sebaran kategori (**Prioritas Tinggi / Sedang / Rendah**).
   - Pencarian berdasarkan **Nama**, **NIM**, atau **Kode Responden**, dilengkapi filter **Program Studi** dan chip filter status/prioritas.

3. **Validasi Ketat Kelengkapan Data**
   - Sebelum menjalankan perhitungan Fuzzy Tsukamoto, sistem memvalidasi 3 variabel input:
     1. **IPK (`0.00–4.00`)**: dari `assessment_submissions.gpa` dengan status asesmen `SUBMITTED` atau `LOCKED`.
     2. **Kehadiran (`0–100%`)**: dari `v_respondent_research_data.attendance_average` dengan syarat seluruh **4/4 semester** berstatus `COMPLETE` (record kosong tidak pernah dianggap `0`).
     3. **Academic Self-Efficacy (`1.00–4.00`)**: dihitung dari `assessment_answers`, `questions` aktif, dan `answer_options.score_value` (menghormati `is_reverse_scored`), dengan seluruh butir aktif wajib terjawab. Skor per **4 dimensi TIASS** juga dihitung untuk inspeksi.
   - Responden dengan data belum lengkap tetap tampil dengan status **Belum Dapat Dihitung** beserta daftar kekurangannya, dan perhitungan fuzzy tidak dijalankan sampai seluruh syarat terpenuhi.

4. **Mesin Perhitungan Fuzzy Tsukamoto (Transparan & Modular)**
   - Terpisah di layer pure Dart (`lib/domain/fuzzy/`) tanpa ketergantungan pada widget Flutter maupun query Supabase:
     - **Tahap 1 — Fuzzifikasi**: menghitung derajat keanggotaan $\mu(x) \in [0, 1]$ untuk himpunan **Rendah**, **Sedang**, dan **Tinggi** pada tiap variabel input (`LeftShoulderMF`, `RightShoulderMF`, `TriangularMF`, `TrapezoidalMF`) dengan **overlap konsisten 10%** dari rentang skala masing-masing variabel.
     - **Tahap 2 — Inferensi (27 Aturan IF–THEN)**: mengevaluasi seluruh kombinasi $3 \times 3 \times 3 = 27$ aturan menggunakan operator `AND` ($\min$), lalu menghitung nilai crisp $z_i$ dari **2 himpunan konsekuen monoton** yang dipartisi pada domain `0–100`:
       - **Prioritas Rendah** (`MonotonicDecreasingMF`, domain `0–50`): $z_i = 50 - \alpha_i \cdot 50$
       - **Prioritas Tinggi** (`MonotonicIncreasingMF`, domain `50–100`): $z_i = 50 + \alpha_i \cdot 50$
     - **Tahap 3 — Defuzzifikasi**: menghitung skor akhir prioritas menggunakan rata-rata terbobot:
       $$Z^* = \frac{\sum_{i=1}^{27} \alpha_i \cdot z_i}{\sum_{i=1}^{27} \alpha_i}$$
       dilengkapi penjagaan eksplisit bila $\sum \alpha_i = 0$ (`TsukamotoStatus.noActiveRules`, mengembalikan `finalScore = null` tanpa menghasilkan `NaN`, `Infinity`, atau angka `0` diam-diam).
     - **Klasifikasi Output**: memetakan $Z^*$ (`0–100`) ke kategori **Rendah**, **Sedang**, atau **Tinggi** berdasarkan ambang di `TsukamotoConfig`.

5. **Tampilan Ramah Dosen PA, Audit Konfigurasi, & Riwayat Lokal**
   - **Ringkasan Pendampingan (`TsukamotoDetailScreen`)**:
     - Menampilkan kartu kesimpulan utama (*Prioritas Tinggi / Sedang / Rendah*), *progress bar* skor, saran tindakan, dan ringkasan faktor penyebab dalam bahasa sehari-hari.
     - Menampilkan 3 kartu indikator (**IPK**, **Kehadiran**, **Keyakinan Diri Akademik**) dengan *progress bar* dan badge status, sementara rincian 4 dimensi TIASS dan audit matematis Fuzzy Tsukamoto (*Fuzzifikasi* `%` + $\mu$, *Inferensi* $\alpha_i$ & $z_i$, serta *Defuzzifikasi* **Langkah A–C**) ditempatkan dalam panel lipat (*collapsible*).
   - **Dashboard Responsif**: mengurutkan responden berdasarkan skor prioritas tertinggi di atas, menggunakan `SliverList.builder` dengan tata letak **2 kolom** di layar lebar dan `AppBar` ringkas di ponsel.
   - **Parameter & Aturan Tsukamoto**: tampilan audit baca-saja untuk memeriksa batas fungsi keanggotaan, kurva konsekuen monoton, ambang kategori, dan 27 aturan IF–THEN.
   - **Riwayat Analisis Lokal**: menyimpan snapshot hasil analisis (`respondent_id`, timestamp, nilai input, skor dimensi, $Z^*$, versi konfigurasi) secara lokal via `SharedPreferences` selama fase pengembangan awal.

---

## Tech Stack

- **Framework**: Flutter (Dart SDK `^3.13.4`)
- **State Management**: `flutter_riverpod` (`^3.5.0`)
- **Backend & Database**: `supabase_flutter` (`^2.18.4`) — Supabase Auth + PostgreSQL + RLS + RPC
- **Local Storage & Formatting**: `shared_preferences` (`^2.5.6`), `intl` (`^0.20.3`)
- **Launcher Icon**: `flutter_launcher_icons` (`^0.14.4`, `assets/icon/app_icon.png`)

---

## Struktur Proyek

```text
.vscode/
└── launch.json                           # Konfigurasi Run/Debug Chrome dengan .env
assets/
└── icon/
    └── app_icon.png                      # Ikon aplikasi Android
supabase/
└── rpc_student_nim_lookup.sql            # RPC SECURITY DEFINER pencarian 1 NIM (tanpa login)
lib/
├── main.dart                             # Inisialisasi Supabase, ProviderScope, & _AuthGate
├── core/
│   ├── config/
│   │   └── supabase_config.dart          # SUPABASE_URL & SUPABASE_ANON_KEY (--dart-define)
│   ├── constants/
│   │   └── app_constants.dart            # Konstanta domain & enum status AkademikQ/FT
│   ├── theme/
│   │   ├── app_theme.dart                # Tema Sapphire-Cobalt Blue + Warm Amber (Day/Night)
│   │   └── theme_provider.dart           # NotifierProvider mode tema + SharedPreferences
│   ├── utils/
│   │   └── formatters.dart               # Format presisi IPK, %, Self-Efficacy, μ, Z*, tanggal
│   └── validators/
│       └── app_validators.dart           # Validator email & kata sandi
├── domain/
│   └── fuzzy/                            # PURE DART (bebas Flutter/Supabase)
│       ├── fuzzy_models.dart             # FuzzyInput, VariableMembership, Rule, TsukamotoResult
│       ├── membership_function.dart      # Kurva input & MonotonicConsequentMF
│       ├── tsukamoto_config.dart         # Parameter kurva, ambang kategori, & 27 aturan
│       └── tsukamoto_engine.dart         # Mesin evaluasi Fuzzifikasi -> Inferensi -> Defuzzifikasi
├── models/
│   ├── user_profile.dart                 # Profil staf (`public.profiles`)
│   ├── respondent_analysis_candidate.dart# Data gabungan responden + daftar isu kelayakan
│   └── analysis_history_record.dart      # Model snapshot riwayat analisis lokal
├── services/
│   ├── supabase_service.dart             # Inisialisasi & provider SupabaseClient
│   └── auth_service.dart                 # Autentikasi Supabase & lookup profil
├── repositories/
│   ├── academic_data_repository.dart     # Fetch v_respondent_research_data, RPC NIM, & skor TIASS
│   └── analysis_history_repository.dart  # Persistensi riwayat analisis lokal (SharedPreferences)
├── shared/
│   └── widgets/
│       ├── empty_state_view.dart         # Kartu tampilan kosong
│       └── status_badge.dart             # Badge status semantik
└── features/
    ├── student_lookup/                   # Layar default cek prioritas mahasiswa via NIM
    ├── auth/                             # LoginScreen beranimasi (Dosen PA / Admin) & controller
    ├── dashboard/                        # Dashboard daftar responden, statistik, & filter
    ├── tsukamoto_detail/                 # Rincian transparan μ, aturan aktif, z_i, & Z*
    ├── tsukamoto_config/                 # Halaman audit parameter & 27 aturan Tsukamoto
    └── history/                          # Daftar riwayat analisis lokal
test/
├── domain/fuzzy/
│   └── tsukamoto_engine_test.dart        # 14 unit test kurva, monoton, 27 aturan, Z*, edge cases
├── repositories/
│   └── self_efficacy_test.dart           # 2 unit test skor TIASS, reverse scoring, & dimensi
└── widget_test.dart                      # 1 widget smoke test konfigurasi Supabase
```

---

## Setup Database Supabase

AkademikFT menggunakan database Supabase yang sama dengan AkademikQ (`respondents`, `study_programs`, `concentrations`, `instruments`, `questions`, `answer_options`, `assessment_submissions`, `assessment_answers`, `attendance_records`, `attendance_semester_status`, `profiles`, dan view `v_respondent_research_data`).

Agar layar default **Cek Prioritas Mahasiswa via NIM** dapat bekerja tanpa login melewati RLS dengan aman:
1. Buka **Supabase Dashboard → SQL Editor** pada proyek Supabase Anda.
2. Jalankan isi skrip [supabase/rpc_student_nim_lookup.sql](file:///c:/Users/DD/Documents/Projects/AplikasiMobile/akademikft/supabase/rpc_student_nim_lookup.sql).
3. Skrip ini membuat fungsi `public.lookup_student_tsukamoto_by_nim(p_nim text)` (`SECURITY DEFINER`) dengan hak eksekusi hanya ke `anon` dan `authenticated`, dan hanya mengembalikan maksimal 1 baris untuk NIM yang cocok persis.

---

## Konfigurasi, Menjalankan, & Build

### 1. Setup `.env`
Salin `.env.example` menjadi `.env` di root proyek, lalu isi dengan kredensial proyek Supabase Anda (**jangan** gunakan `service_role` key):
```env
SUPABASE_URL=https://YOUR_PROJECT_ID.supabase.co
SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

### 2. Install Dependensi & Jalankan
```bash
flutter pub get
flutter run --dart-define-from-file=.env
```
Untuk menjalankan di **Chrome** dari terminal gunakan `flutter run -d chrome --dart-define-from-file=.env`, atau langsung pilih konfigurasi **AkademikFT (Chrome)** di IDE ([.vscode/launch.json](file:///c:/Users/DD/Documents/Projects/AplikasiMobile/akademikft/.vscode/launch.json)).

### 3. Analisis Kode & Pengujian
```bash
flutter analyze
flutter test
```
Seluruh **17 unit & widget test** mencakup kurva keanggotaan, inversi monoton $z_i$, 27 aturan, defuzzifikasi $Z^*$, kasus tepi ($\sum \alpha_i = 0$ dan batas domain), kalkulasi Self-Efficacy (`is_reverse_scored` & skor dimensi), serta smoke test konfigurasi.

### 4. Build APK Release
```bash
flutter clean
flutter pub get
flutter build apk --release --dart-define-from-file=.env
```
Hasil build berada di `build/app/outputs/flutter-apk/app-release.apk`.
