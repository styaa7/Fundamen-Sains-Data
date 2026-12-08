# SkripsiFlow — SaaS Bimbingan Skripsi Terstruktur

**SkripsiFlow** (`skripsiflow`, versi `1.0.0+2`) adalah aplikasi manajemen dan bimbingan skripsi multi-peran (**Mahasiswa**, **Dosen Pembimbing**, dan **Admin Akademik**) dengan antarmuka **Light Modern Editorial Bento**, analitik *Machine Learning* (`scikit-learn`), serta asisten **AI Advisor** berbasis LLM.

---

## 1. Petunjuk Konfigurasi

### Konfigurasi Aplikasi Flutter (`lib/app/config/env.dart`)
Secara bawaan aplikasi menggunakan nilai default pada [env.dart](lib/app/config/env.dart):
- `SUPABASE_URL` — URL proyek Supabase
- `SUPABASE_ANON_KEY` — Public *anon key* Supabase
- `ML_API_URL` — Endpoint server FastAPI (default: `https://skripsiflow-ml-api.onrender.com`)

Anda dapat menimpa nilai di atas saat `flutter run` atau `flutter build` menggunakan `--dart-define`:
```bash
flutter run --dart-define=ML_API_URL=http://127.0.0.1:8000
```

### Konfigurasi Layanan ML & AI (`ml_api/.env`)
Buat file `ml_api/.env` (sudah di-ignore oleh Git) dan isi minimal satu API key LLM untuk fitur **AI Advisor** (`ml_api/models/ai_advisor.py`):
```env
# Disarankan untuk server Render (cepat & bebas pemblokiran wilayah)
GROQ_API_KEY=gsk_...

# Opsional / fallback multi-provider:
OPENROUTER_API_KEY=sk-or-...
OPENAI_API_KEY=sk-...
GEMINI_API_KEY=AIza...
```

### Konfigurasi Deployment (Vercel & Supabase)
- **Vercel (GitHub Auto-Deploy):** Atur **Root Directory** ke `./`, **Application Preset** ke `Other`, dan biarkan membaca [vercel.json](vercel.json) (`buildCommand: bash scripts/vercel_build.sh`, `outputDirectory: build/web`, `installCommand: true`). Anda bisa mengisi `SUPABASE_URL`, `SUPABASE_ANON_KEY`, dan `ML_API_URL` di **Environment Variables** Vercel jika ingin override nilai bawaan.
- **Supabase Auth:** Tambahkan `https://<domain-vercel-anda>/**` ke **Supabase Dashboard → Authentication → URL Configuration → Redirect URLs** agar **Google Sign-In** berjalan di produksi.
- **Render (`ml_api`):** Isi environment variables key AI (`GROQ_API_KEY` dll.) pada dashboard service **Render**.

---

## 2. Petunjuk Instalasi

### Prasyarat
- **Flutter SDK** `3.47.5` (Dart `>=3.0.0 <4.0.0`)
- **Python** `3.10+` & `pip` (untuk menjalankan `ml_api` secara lokal)

### Langkah Instalasi Frontend Flutter
```bash
git clone https://github.com/styaa7/SkripsiFlow.git
cd SkripsiFlow
flutter pub get
```

### Langkah Instalasi Backend ML & AI (`ml_api`)
```bash
cd ml_api
pip install -r requirements.txt
```

---

## 3. Petunjuk Pengoperasian

### Menjalankan Backend ML & AI Lokal
```bash
cd ml_api
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```
Endpoint utama FastAPI (`ml_api/main.py`):
- **Health & Metrics:** `GET /`, `GET /models/metrics`
- **Prediksi ML (`scikit-learn`):** `POST /predict/completion-time` (Linear Regression), `POST /predict/ontime-risk` (Logistic Regression), `POST /predict/topic-quality` (Naive Bayes), `POST /predict/topic-category` (SVM)
- **AI Advisor (LLM):** `POST /ai/review-topic`, `POST /ai/study-plan`, `POST /ai/consultation-helper`, `POST /ai/smart-tip`

### Menjalankan Aplikasi Flutter
```bash
flutter run
```
Pada halaman login tersedia tombol **1-Tap Demo Account** untuk mencoba peran **Mahasiswa**, **Dosen**, dan **Admin**, selain login email/kata sandi dan **Google Sign-In**.

### Menjalankan Pengujian & Analisis Statis
```bash
flutter analyze
flutter test
```

---

## 4. Manifes Berkas

Daftar berkas dan direktori utama dalam repositori:

```text
.
├── assets/
│   ├── icons/                   # 8 aset ikon SVG Solar Bold / Bold-Duotone
│   └── images/                  # Aset gambar & ikon (mis. google_logo.png)
├── docs/                        # 14 dokumen spesifikasi sistem (01–14) & laporan ML
├── lib/
│   ├── app/                     # App widget, config Env, GoRouter, & tema Light Bento
│   ├── core/                    # Model domain, service (Supabase, ML API, Calendar), & widget reusable
│   └── features/                # Modul Auth, Dashboard (Student/Lecturer/Admin), Topic, Consultation, Progress, Analytics, Profile, Notifications
├── ml_api/
│   ├── data/                    # Dataset & script generate_training_data.py
│   ├── models/                  # Linear/Logistic Reg., Naive Bayes, SVM, & ai_advisor.py
│   ├── saved_models/            # Model terlatih (.joblib) & training_metrics.json
│   ├── main.py                  # Server FastAPI
│   ├── requirements.txt         # Dependensi Python
│   └── train.py                 # Script pelatihan ulang model ML
├── scripts/
│   └── vercel_build.sh          # Script CI (LF) untuk instalasi Flutter & build web di Vercel
├── supabase/
│   ├── functions/               # Edge Functions (book-consultation, process-topic-review, send-notification)
│   └── migrations/              # Migrasi skema PostgreSQL & kebijakan RLS
├── test/
│   └── widget_test.dart         # Unit & widget tests Flutter
├── .gitattributes               # Menjaga line-ending LF untuk skrip *.sh
├── pubspec.yaml                 # Manifest dependensi & aset Flutter
└── vercel.json                  # Konfigurasi output build/web & rewrite SPA Vercel
```

---

## 5. Informasi Hak Cipta dan Lisensi

- **Hak Cipta:** © 2026 **styaa7** / Pengembang **SkripsiFlow**.
- **Status Lisensi:** Paket aplikasi ditandai `publish_to: 'none'` pada [pubspec.yaml](pubspec.yaml) dan saat ini belum menyertakan berkas `LICENSE` terbuka terpisah. Kode sumber dan dokumentasi ditujukan untuk kebutuhan pengembangan proyek dan akademik (*Fundamen Sains Data*).

---

## 6. Informasi Kontak Penulis / Distributor

- **Pengembang / Maintainer:** `styaa7`
- **Repositori GitHub:**
  - `https://github.com/styaa7/SkripsiFlow`
  - `https://github.com/styaa7/Fundamen-Sains-Data`
- **Pelaporan Masalah & Diskusi:** Melalui tab **Issues** pada repositori GitHub terkait.

---

## 7. Daftar Kutu yang Diketahui (*Known Bugs & Limitations*)

- **Pembatasan Wilayah Gemini API:** Pemanggilan langsung Google Gemini dari region server Render tertentu dapat mengembalikan `HTTP 400: User location is not supported for the API use`. Gunakan `GROQ_API_KEY` atau `OPENROUTER_API_KEY` sebagai provider utama.
- **Cold Start Backend Gratis:** Layanan `ml_api` pada paket gratis Render dapat mengalami jeda awal ±30–60 detik saat pertama kali menerima permintaan setelah *idle*.
- **Konfigurasi Domain OAuth:** Jika domain `.vercel.app` diubah atau memakai *custom domain*, login Google akan gagal hingga **Redirect URLs** di Supabase turut diperbarui.

---

## 8. Petunjuk Pemecahan Masalah (*Troubleshooting*)

| Masalah | Penyebab Umum | Solusi |
| :--- | :--- | :--- |
| Error `HTTP 400` / lokasi tidak didukung saat klik **Tip AI** atau **AI Advisor** | Provider hanya memakai `GEMINI_API_KEY` dari region yang dibatasi | Tambahkan `GROQ_API_KEY` atau `OPENROUTER_API_KEY` di `ml_api/.env` / Render lalu restart/redeploy `ml_api`. |
| Ikon SVG tidak muncul di UI setelah update | Aplikasi hanya di-*Hot Reload* setelah penambahan dependensi/aset baru | Hentikan aplikasi lalu jalankan ulang penuh (`flutter run`). |
| Vercel otomatis memilih **FastAPI** / folder `ml_api` saat import repo | Vercel mendeteksi `ml_api/requirements.txt` lebih dulu | Ubah **Root Directory** ke `./` dan **Application Preset** ke `Other` agar membaca `vercel.json`. |
| Subdomain `*.vercel.app` ditolak (*already assigned to another project*) | Nama domain sudah dipakai project lama Anda atau akun Vercel lain | Hapus/edit domain di project lama jika milik sendiri, atau gunakan nama unik (mis. `skripsiflow-app.vercel.app`). |
| Login Google mengarah kembali ke `localhost` saat akses web produksi | URL produksi belum terdaftar di Supabase | Tambahkan `https://<domain-vercel-anda>/**` pada **Redirect URLs** di Supabase Auth. |

---

## 9. Penghargaan dan Ucapan Terima Kasih

Terima kasih kepada seluruh ekosistem *open-source* dan layanan yang mendukung pembangunan SkripsiFlow:
- **Flutter & Dart** (`flutter_riverpod`, `go_router`, `flutter_animate`, `flutter_svg`, `google_fonts`, `add_2_calendar`)
- **Supabase** (PostgreSQL, Authentication, Row Level Security, Edge Functions)
- **FastAPI & scikit-learn** (`uvicorn`, `pandas`, `numpy`, `joblib`, `httpx`)
- **Penyedia LLM** (Groq, OpenRouter, Google Gemini)
- **Set Ikon** Solar Icons & Google Fonts
- **Vercel & Render** untuk infrastruktur hosting aplikasi web dan layanan ML API

---

## 10. Catatan Perubahan (*Changelog — untuk Programmer*)

- **Pembaruan Lanjutan (2026-12-08):**
  - Menambahkan `flutter_svg` (`^2.5.1`), widget `AppSvgIcon`, serta 8 aset ikon Solar Bold & Bold-Duotone ternormalisasi (`assets/icons/`), termasuk vektor kustom `route-bold.svg`.
  - Memperbarui desain halaman login (`login_screen.dart`) ke kanvas `#EAEFF0` dengan border `slate300`, watermark geometris editorial, dan menghapus kartu dummy roadmap.
  - Membatasi perilaku tekan kembali 2× (`DoubleBackExitScope`) khusus pada rute dashboard utama (`/student/dashboard`, `/lecturer/dashboard`, `/admin/dashboard`).
  - Menambahkan konfigurasi auto-deploy GitHub → Vercel (`vercel.json`, `scripts/vercel_build.sh` dengan LF, `.gitattributes`).
- **Riwayat Commit Utama:**
  - `af82872` (2026-12-08) — Pembaruan dokumentasi README
  - `4184275` (2026-12-08) — Pembaruan aplikasi & perbaikan fitur
  - `3420f6c` (2026-12-07) — Penambahan & penyesuaian fitur Tip AI
  - `d4c5f95` (2026-12-07) — Integrasi dukungan provider Groq pada `ai_advisor.py`
  - `84d9f3b` (2026-12-07) — Penambahan endpoint AI API di `ml_api`
  - `da7ac3f` (2026-12-07) — Pembaruan dataset pelatihan ML

---

## 11. Bagian Berita (*Berita & Rilis Terbaru — untuk Pengguna Akhir*)

- **Tampilan Baru Lebih Kontras & Konsisten:** Halaman masuk kini tampil dengan latar belakang lembut bernuansa *Sage-Zinc*, kartu lebih tegas, serta ikon modern yang seragam di seluruh menu dashboard, roadmap, konsultasi, dan AI Analytics.
- **Asisten AI Skripsi Lebih Stabil:** Fitur **Tip AI**, **Rencana Aksi Mingguan**, **Ulasan Judul**, dan **Penyusun Agenda Bimbingan** kini lebih andal berkat dukungan multi-provider AI.
- **Navigasi Tombol Kembali Lebih Nyaman:** Konfirmasi tekan kembali 2× kini hanya aktif di halaman utama Dashboard sehingga berpindah antarhalaman lain terasa lebih natural.
- **Akses Web Siap Deploy:** Aplikasi web **SkripsiFlow** kini mendukung pembaruan otomatis melalui integrasi GitHub dan Vercel.

---

## 📚 Dokumentasi Arsitektur & Spesifikasi Lengkap (`docs/`)

Seluruh dokumen perancangan sistem (14 modul) tersedia di [`docs/`](docs/README.md):

- [01. Arsitektur Sistem](docs/01_system_architecture.md)
- [02. User Flows & Sequence Diagrams](docs/02_user_flows.md)
- [03. Database Schema & DDL](docs/03_database_schema.md)
- [04. Entity Relationship Diagram (ERD)](docs/04_erd.md)
- [05. Role & Permission Matrix](docs/05_role_permission_matrix.md)
- [06. Status & State Transitions](docs/06_state_transitions.md)
- [07. Struktur Folder & Arsitektur Flutter](docs/07_flutter_architecture.md)
- [08. Spesifikasi Supabase Edge Functions](docs/08_edge_functions_spec.md)
- [09. Row Level Security (RLS) Policies](docs/09_rls_security_policies.md)
- [10. Screen Inventory & UI Specs](docs/10_screen_inventory.md)
- [11. Navigation & Routing Flow](docs/11_navigation_routing.md)
- [12. API & Data Flow Lifecycle](docs/12_api_data_flow.md)
- [13. Validation Rules Specification](docs/13_validation_rules.md)
- [14. Acceptance Criteria & Definition of Done](docs/14_acceptance_criteria.md)
