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
     - Membuka **MainShellScreen** dengan navigasi **3 Tab (`NavigationBar`)**: **Prioritas** (Dashboard monitoring), **Riwayat** (catatan lokal), dan **Pengaturan** (profil, tema, referensi pertanyaan TIASS, dasar rujukan akademik, serta konfigurasi & 27 aturan).

2. **Dashboard Dosen PA / Admin (`DashboardView`)**
   - Grid ringkasan 2×2 (**Total Dimonitor**, **Prioritas Tinggi**, **Prioritas Sedang**, **Prioritas Rendah**) dilengkapi *segmented bar* proporsi distribusi prioritas (`PriorityDistributionBar`).
   - Urutan otomatis berdasarkan skor prioritas tertinggi di atas, pencarian **Nama / NIM**, filter **Program Studi**, dan chip filter status/kategori.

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

5. **Detail Pendampingan, Audit Terpisah, Pengaturan Lanjutan, & Riwayat Lokal**
   - **Detail Pendampingan (`TsukamotoDetailScreen`)**:
     - Menampilkan identitas mahasiswa, skor & kategori prioritas dengan *progress bar*, 3 indikator akademik (`IndicatorMetricCard`) dengan konteks skala yang jelas, interpretasi faktual berbasis data aktual, serta saran tindak lanjut yang komunikatif.
     - **6 Sub-Rentang Saran Tindakan (`MentoringGuidanceHelper`)**: membedakan intensitas arahan pada tiap rentang skor (`0–15`, `15–35`, `35–50`, `50–65`, `65–82`, `82–100`), disesuaikan untuk sistem kurikulum paket (tanpa pilihan KRS/SKS) dengan sapaan langsung (**"Anda"**) untuk tampilan mahasiswa dan praktis untuk Dosen PA.
     - Pada tampilan pencarian NIM publik (`isPublicStudentView`), rincian 4 dimensi TIASS dan halaman audit riset disembunyikan.
   - **Audit Perhitungan Tsukamoto (`TsukamotoAuditScreen`)**: halaman terpisah khusus PA/Admin berisi 7 bagian terstruktur (*Data Input*, *Fuzzifikasi*, *Nilai Keanggotaan* `%` + $\mu$, *Evaluasi 27 Aturan*, *$\alpha$-Predikat & $z_i$*, *Defuzzifikasi Langkah A–C*, dan *Hasil Akhir $Z^*$*).
   - **Pengaturan & Referensi Lanjutan (`SettingsScreen`)**: memuat profil staf, toggle Day/Night, **Konfigurasi Model & 27 Aturan** (`TsukamotoConfigScreen`), **Referensi Pertanyaan Self-Efficacy** (`InstrumentReferenceScreen` langsung dari Supabase), serta **Dasar Rujukan Akademik**.
   - **Riwayat Analisis Lokal (`HistoryView`)**: menyimpan snapshot hasil analisis (`respondent_id`, timestamp, nilai input, skor dimensi, $Z^*$, versi konfigurasi) secara lokal via `SharedPreferences`.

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
│   ├── fuzzy/                            # PURE DART (bebas Flutter/Supabase)
│   │   ├── fuzzy_models.dart             # FuzzyInput, VariableMembership, Rule, TsukamotoResult
│   │   ├── membership_function.dart      # Kurva input & MonotonicConsequentMF
│   │   ├── tsukamoto_config.dart         # Parameter kurva, ambang kategori, & 27 aturan
│   │   └── tsukamoto_engine.dart         # Mesin evaluasi Fuzzifikasi -> Inferensi -> Defuzzifikasi
│   └── guidance/
│       └── mentoring_guidance_helper.dart# Interpretasi faktual & 6 sub-rentang saran PA/Mahasiswa
├── models/
│   ├── user_profile.dart                 # Profil staf (`public.profiles`)
│   ├── respondent_analysis_candidate.dart# Data gabungan responden + daftar isu kelayakan
│   └── analysis_history_record.dart      # Model snapshot riwayat analisis lokal
├── services/
│   ├── supabase_service.dart             # Inisialisasi & provider SupabaseClient
│   └── auth_service.dart                 # Autentikasi Supabase & lookup profil
├── repositories/
│   ├── academic_data_repository.dart     # Fetch data responden, RPC NIM, skor TIASS, & instrumen
│   └── analysis_history_repository.dart  # Persistensi riwayat analisis lokal (SharedPreferences)
├── shared/
│   └── widgets/
│       ├── empty_state_view.dart         # Kartu tampilan kosong
│       ├── indicator_metric_card.dart    # Kartu indikator akademik dengan skala & status
│       ├── priority_distribution_bar.dart# Segmented bar proporsi Tinggi/Sedang/Rendah
│       └── status_badge.dart             # Badge status semantik
└── features/
    ├── student_lookup/                   # Layar default cek prioritas mahasiswa via NIM
    ├── auth/                             # LoginScreen beranimasi (Dosen PA / Admin) & controller
    ├── shell/                            # MainShellScreen (NavigationBar 3 tab)
    ├── dashboard/                        # DashboardView ringkasan 2x2, bar distribusi, & filter
    ├── tsukamoto_detail/                 # Detail pendampingan & TsukamotoAuditScreen (7 tahap)
    ├── tsukamoto_config/                 # Halaman konfigurasi parameter & 27 aturan Tsukamoto
    ├── settings/                         # SettingsScreen & InstrumentReferenceScreen (TIASS)
    └── history/                          # HistoryView daftar riwayat analisis lokal
test/
├── domain/
│   ├── fuzzy/
│   │   └── tsukamoto_engine_test.dart    # 14 unit test kurva, monoton, 27 aturan, Z*, edge cases
│   └── guidance/
│       └── mentoring_guidance_helper_test.dart # 3 unit test sub-rentang & gaya bahasa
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
Seluruh **20 unit & widget test** mencakup kurva keanggotaan, inversi monoton $z_i$, 27 aturan, defuzzifikasi $Z^*$, kasus tepi ($\sum \alpha_i = 0$ dan batas domain), saran pendampingan 6 sub-rentang, kalkulasi Self-Efficacy (`is_reverse_scored` & skor dimensi), serta smoke test konfigurasi.

### 4. Build APK Release
```bash
flutter clean
flutter pub get
flutter build apk --release --dart-define-from-file=.env
```
Hasil build berada di `build/app/outputs/flutter-apk/app-release.apk`.
