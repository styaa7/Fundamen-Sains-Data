# SkripsiFlow — SaaS Bimbingan Skripsi Terstruktur

**SkripsiFlow** adalah aplikasi bimbingan skripsi multi-peran (**Mahasiswa**, **Dosen Pembimbing**, dan **Admin Akademik**) dengan antarmuka **Light Modern Editorial Bento**, analitik *Machine Learning*, dan asisten **AI Advisor**.

---

## ✨ Fitur Utama

- **Pengajuan & Review Topik Skripsi:** Pengajuan judul/topik baru, revisi, permintaan ganti topik, serta tinjauan pra-evaluasi oleh **Naive Bayes**, **SVM**, dan **AI Topic Review**.
- **Jadwal Bimbingan Anti-Bentrok & Sinkron Kalender:** Pengaturan jadwal konsultasi tervalidasi, penyusunan agenda konsultasi dengan **AI Consultation Helper**, serta sinkronisasi ke kalender perangkat.
- **Roadmap Skripsi 8 Tahap & Target Mandiri:** Pemantauan progres 8 tahap secara *real-time*, catatan target mandiri mahasiswa, serta **AI Study Plan** dan **Contextual Smart Tip**.
- **AI Progress Analytics (`ml_api`):**
  - **Linear Regression** — estimasi durasi penyelesaian skripsi
  - **Logistic Regression** — prediksi peluang tepat waktu & tingkat risiko keterlambatan
  - **Naive Bayes** — klasifikasi kelayakan topik
  - **SVM** — klasifikasi kategori bidang topik
- **Autentikasi & Verifikasi Multi-Role:** Login Email/Password, **1-Tap Demo Account**, dan **Google Sign-In** dengan alur registrasi serta verifikasi oleh Admin Akademik.

---

## 🛠️ Tech Stack

- **Frontend:** Flutter (`3.47.5` / Dart `^3.0.0`), `flutter_riverpod`, `go_router`, `supabase_flutter`, `google_fonts`, `flutter_animate`, `flutter_svg`, `add_2_calendar`, `url_launcher`
- **Database, Auth & Serverless Functions:** Supabase (PostgreSQL, Auth, Row Level Security, Edge Functions)
- **ML & AI Service:** Python FastAPI (`ml_api/`), `scikit-learn`, `pandas`, `numpy`, `joblib`, `httpx`
  - Mendukung multi-provider LLM di `ml_api/models/ai_advisor.py`: **Groq** (`GROQ_API_KEY`), **OpenRouter / OpenAI-compatible** (`OPENROUTER_API_KEY` / `OPENAI_API_KEY`), dan **Google Gemini** (`GEMINI_API_KEY`)

---

## 📁 Struktur Direktori

```text
├── assets/
│   ├── icons/                # Aset ikon SVG Solar Bold / Bold-Duotone
│   └── images/               # Aset gambar & logo (Google Sign-In, dll.)
├── docs/                     # Dokumentasi arsitektur, ERD, RLS & laporan ML
├── lib/
│   ├── app/                  # Konfigurasi Env, GoRouter, & Tema Bento
│   ├── core/                 # Model data, Supabase & ML service, widget reusable
│   └── features/             # Auth, Dashboard (Mhs/Dosen/Admin), Topic, Consultation, Progress, Analytics, Profile, Notifications
├── ml_api/                   # FastAPI server, model scikit-learn (.joblib), & AI Advisor
├── scripts/
│   └── vercel_build.sh       # Skrip build otomatis Flutter Web untuk Vercel
├── supabase/
│   ├── functions/            # Edge Functions (book-consultation, process-topic-review, send-notification)
│   └── migrations/           # Skema SQL & kebijakan RLS
├── test/
│   └── widget_test.dart      # Pengujian widget Flutter
├── vercel.json               # Konfigurasi routing SPA & build Vercel
└── pubspec.yaml
```

---

## 🚀 Menjalankan Secara Lokal

### 1. Menjalankan Backend ML & AI (`ml_api`)
```bash
cd ml_api
pip install -r requirements.txt
```

Buat file `ml_api/.env` dan isi minimal satu API key LLM (disarankan `GROQ_API_KEY`):
```env
GROQ_API_KEY=gsk_...
# Opsional / fallback:
# OPENROUTER_API_KEY=sk-or-...
# OPENAI_API_KEY=sk-...
# GEMINI_API_KEY=AIza...
```

Jalankan server FastAPI:
```bash
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Endpoint utama yang tersedia:
- `GET /` dan `GET /models/metrics`
- `POST /predict/completion-time`, `POST /predict/ontime-risk`, `POST /predict/topic-quality`, `POST /predict/topic-category`
- `POST /ai/review-topic`, `POST /ai/study-plan`, `POST /ai/consultation-helper`, `POST /ai/smart-tip`

### 2. Menjalankan Aplikasi Flutter
```bash
flutter pub get
flutter run
```

Secara default konfigurasi di `lib/app/config/env.dart` mengarah ke instance Supabase dan API Render (`https://skripsiflow-ml-api.onrender.com`). Untuk mengarahkan ke API lokal atau environment lain, gunakan `--dart-define`:
```bash
flutter run --dart-define=ML_API_URL=http://127.0.0.1:8000
```

---

## 🧪 Pengujian & Analisis Kode

```bash
flutter analyze
flutter test
```

---

## ☁️ Panduan Deployment

### Frontend Web → Vercel (via GitHub)
Repositori sudah dilengkapi [vercel.json](vercel.json) dan [scripts/vercel_build.sh](scripts/vercel_build.sh):
1. Import repository GitHub ke **Vercel**.
2. Pastikan pengaturan project menggunakan:
   - **Root Directory:** `./`
   - **Application Preset:** `Other`
   - **Build Command:** `bash scripts/vercel_build.sh` *(otomatis terbaca dari `vercel.json`)*
   - **Output Directory:** `build/web`
   - **Install Command:** `true`
3. *(Opsional)* Tambahkan Environment Variables `SUPABASE_URL`, `SUPABASE_ANON_KEY`, atau `ML_API_URL` di Vercel jika ingin meng-override default `lib/app/config/env.dart`.
4. Setelah domain aktif, daftarkan `https://<domain-vercel-anda>/**` pada **Supabase Dashboard → Authentication → URL Configuration → Redirect URLs** agar **Google Sign-In** berjalan di produksi.

### Backend ML & AI (`ml_api`) → Render
1. Deploy direktori `ml_api` ke **Render** sebagai Web Service Python (`uvicorn main:app --host 0.0.0.0 --port $PORT`).
2. Tambahkan minimal satu key AI (`GROQ_API_KEY` direkomendasikan agar bebas pembatasan wilayah) pada **Environment Variables** Render.

---

## 📚 Dokumentasi Arsitektur & Spesifikasi Lengkap

Seluruh dokumen perencanaan dan spesifikasi teknis (14 modul) tersimpan di direktori [`docs/`](docs/README.md):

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
