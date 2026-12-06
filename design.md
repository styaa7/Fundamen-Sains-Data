# SkripsiFlow — Design System & UI Specification (`design.md`)

> **Target Platform:** Mobile-first Flutter (iOS / Android) & Constrained Responsive Web (`max-width: 420px–480px` for auth/mobile flows, fluid cards for dashboard)  
> **Primary Language:** Bahasa Indonesia (UI Copy)  
> **Design Philosophy:** *Calm Academic Precision* — Clean, structured, high-trust academic SaaS interface combining soft Slate-50 surfaces, crisp white bordered cards, Indigo-Violet brand gradients, clear semantic status pills, and a high-contrast Dark Slate-900 mode dedicated to Machine Learning Analytics.

---

## 1. Visual Identity & Aesthetic Direction

- **Product Name:** SkripsiFlow — *SaaS Bimbingan Skripsi Terstruktur*
- **Target Personas:**
  1. **Mahasiswa** (Students proposing topics, booking conflict-free consultations, tracking an 8-stage thesis roadmap, and viewing ML completion predictions).
  2. **Dosen Pembimbing** (Lecturers reviewing topic submissions, approving/rejecting topic change requests, managing consultation bookings, and mentoring students).
  3. **Admin** (Academic staff managing user accounts, monitoring campus-wide topic submissions, and tracking thesis completion rates).
- **Visual Character:**
  - Light-mode primary workspace with **1px hairline borders (`#E2E8F0`)** and ultra-soft ambient elevation rather than heavy drop shadows.
  - One high-impact **Gradient Hero Card** (`#4338CA → #6366F1 → #7C3AED`) on the Student Dashboard to anchor progress at a glance.
  - Pill-shaped **Status Badges** with tinted backgrounds (`*Light` tokens) and crisp semantic foregrounds for instant state scanning (`APPROVED`, `REVISION`, `REJECTED`, `SUBMITTED`, `UNDER_REVIEW`, `CONFIRMED`, `DRAFT`).
  - Dedicated **Dark Analytics Surface (`#0F172A` / `#1E293B`)** for the 4-tab ML Analytics experience (`Prediksi Waktu`, `Risiko`, `Evaluasi Topik`, `Kategori Topik`).

---

## 2. Color Palette & Design Tokens

### 2.1 Brand & Accent Colors
| Token | Hex | Usage |
| :--- | :--- | :--- |
| `primary` | `#4F46E5` | Indigo 600 — Primary buttons, active icons, links, progress accents |
| `primaryDark` | `#4338CA` | Indigo 700 — Gradient start on Hero Card, pressed/hover states |
| `primaryLight` | `#EEF2FF` | Indigo 50 — Icon badge backgrounds, secondary button fills, unread highlight |
| `accent` | `#7C3AED` | Violet 600 — Gradient end on Hero Card, secondary highlights, AI/ML accents |
| `accentLight` | `#F5F3FF` | Violet 50 — Quick action tile tint, subtle AI card surfaces |

### 2.2 Neutral Scale (Slate)
| Token | Hex | Usage |
| :--- | :--- | :--- |
| `slate900` | `#0F172A` | Primary headings, body emphasis, dark analytics scaffold background |
| `slate800` | `#1E293B` | Secondary headings, card titles, dark analytics app bar/surface |
| `slate700` | `#334155` | Primary body copy, outlined button text, app bar icons |
| `slate600` | `#475569` | Secondary body copy, descriptions, draft badge text |
| `slate500` | `#64748B` | Captions, metadata labels, subtitles, hint text |
| `slate400` | `#94A3B8` | Input placeholders, unselected nav icons, chevrons, empty icons |
| `slate300` | `#CBD5E1` | Bottom sheet drag handles, subtle dividers |
| `slate200` | `#E2E8F0` | Card borders, input borders, pill counter chips (`border`) |
| `slate100` | `#F1F5F9` | Surface dividers, inactive icon containers, demo role box (`divider`) |
| `slate50` | `#F8FAFC` | Main light-mode scaffold background, nested info containers |
| `white` | `#FFFFFF` | Card surfaces, AppBar background, Auth screen background, text on primary |

### 2.3 Semantic & Feedback Colors
| Token | Hex | Light Tint (`*Light`) | Usage |
| :--- | :--- | :--- | :--- |
| `success` | `#10B981` | `#ECFDF5` | `APPROVED`, `COMPLETED`, `CONFIRMED`, online dot, positive ML scores |
| `warning` | `#F59E0B` | `#FFFBEB` | `REVISION`, pending review cautions, medium risk |
| `danger` | `#EF4444` | `#FEF2F2` | `REJECTED`, `CANCELLED`, notification badge dot, conflict errors, logout |
| `info` | `#3B82F6` | `#EFF6FF` | `SUBMITTED`, `REQUESTED`, advisor verification notice banner |

### 2.4 Special Surface & Gradient Tokens
- **Hero Progress Gradient:** `linear-gradient(135deg, #4338CA 0%, #6366F1 50%, #7C3AED 100%)`
- **Hero Progress Bar Fill:** `linear-gradient(90deg, #38BDF8 0%, #FACC15 100%)`
- **Dark ML Analytics Accents:**
  - Active Tab / Indicator: `#818CF8` (Indigo 400)
  - Prediction / Linear Regression Accent: `#3B82F6` (Blue 500)
  - Quick Action Pink (ML Analytics tile): Icon `#EC4899` on `#FDF2F8`
  - Quick Action Sky (Jadwal Bimbingan tile): Icon `#0284C7` on `#F0F9FF`
  - Quick Action Amber (Roadmap Progres tile): Icon `#D97706` on `#FFFBEB`

---

## 3. Typography

- **Primary Font Family:** `Inter` (used across all standard Light Mode screens, forms, dashboards, cards, and navigation).
- **Analytics Display Font:** `Outfit` (used in `AnalyticsDashboardScreen` headers and tab labels for data-centric contrast).

| Style Role | Font | Size | Weight | Color | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `displayLarge` | Inter | `28px` | `700` (Bold) | `#0F172A` | Splash title (`26px`), large hero metrics |
| `pageTitle` | Inter | `22px` | `700` (Bold) | `#0F172A` | Auth welcome title (`letter-spacing: -0.5px`) |
| `titleLarge` | Inter | `20px` | `600` (SemiBold) | `#0F172A` | Screen section headers |
| `appBarTitle` | Inter | `16px–18px` | `600–700` | `#0F172A` | Left-aligned AppBar header |
| `titleMedium` | Inter | `15px–16px` | `600–700` | `#1E293B` | Section titles (`letter-spacing: -0.2px`) & card titles |
| `bodyLarge` | Inter | `14px` | `400–600` | `#334155` | Card primary copy, button labels (`600`), list tiles |
| `bodyMedium` | Inter | `13px` | `400–500` | `#475569` | Form inputs, feedback text, notification summaries |
| `caption` | Inter | `11px–12px` | `500–600` | `#64748B` | Subtitles, timestamps, badge labels, helper text |
| `micro` | Inter | `10px` | `600–800` | `#64748B` | Metric tile sub-labels, stage dot numbers |

---

## 4. Spacing, Radius & Elevation System

- **Page Padding:** `16px` horizontal (`24px` on Login screen).
- **Section Gap:** `20px–24px` vertical between major dashboard sections; `10px–12px` between section header and its card; `10px–12px` between stacked list cards.
- **Card Internal Padding:** `16px` default (`20px` on Hero & Progress Gauge cards; `12px` on compact metric tiles & inner info boxes).
- **Border Radius Scale:**
  - `24px` (top corners): Modal Bottom Sheets (`CalendarSyncSheet`, stage detail modal)
  - `20px`: Hero Gradient Card, Pill Status Badges
  - `16px`: Standard `AppCard`, AlertDialogs
  - `14px`: Quick Action squircle icon tiles (`48×48`), Login brand icon box
  - `12px`: Text inputs (`AppTextField`), `AppButton`, nested `slate50` info containers
  - `10px`: Compact action buttons, small icon containers (`36–42px`), SnackBars
- **Elevation & Borders:**
  - Standard Cards: `0` Material elevation, `1px solid #E2E8F0` border, subtle shadow `0 2px 8px rgba(15, 23, 42, 0.03)`.
  - Hero Card: Ambient glow shadow `0 8px 18px rgba(79, 70, 229, 0.28)`.
  - AppBar: Flat white (`#FFFFFF`), `0` elevation, left-aligned title.

---

## 5. Core Reusable Components

### 5.1 `AppBar` (Header)
- White background (`#FFFFFF`), dark slate text (`#0F172A`), `0` elevation.
- **Dashboard Header Variant:**
  - Left: `40×40` circular avatar (`#EEF2FF` fill, `#4F46E5` initial) with a `11px` green (`#10B981`) online status dot on bottom-right (white `2px` border) + 2-line greeting ("Selamat Pagi/Siang/Sore/Malam" in `12px #64748B` + Full Name in `15px Bold #0F172A`).
  - Right: Notification bell icon with red (`#EF4444`) unread counter circle + Profile outline icon.
- **Inner Screen Header Variant:** Back arrow + `16px Bold` screen title + optional text action (e.g., `"Tandai Dibaca"` or logout icon).

### 5.2 `AppCard`
- Surface `#FFFFFF`, `16px` radius, `1px solid #E2E8F0`, `16px` padding, optional tap ripple (`InkWell`).
- Used for metric tiles, consultation cards, topic cards, list items, and grouped settings/menu rows separated by `1px #F1F5F9` dividers.

### 5.3 `AppButton` (4 Variants, `12px` radius, `14px 20px` padding, `14px SemiBold`)
1. **Primary:** `#4F46E5` fill, `#FFFFFF` text/icon.
2. **Secondary:** `#EEF2FF` fill, `#4F46E5` text/icon.
3. **Outline:** `#FFFFFF` fill, `#334155` text/icon, `1px solid #E2E8F0`.
4. **Danger:** `#EF4444` fill, `#FFFFFF` text/icon.

### 5.4 `StatusBadge` (Pill: `20px` radius, `4px 10px` padding, `13px` leading icon + `12px SemiBold` text)
| State | Label (ID) | Background | Foreground | Icon |
| :--- | :--- | :--- | :--- | :--- |
| `APPROVED` / `COMPLETED` | Disetujui / Selesai | `#ECFDF5` | `#10B981` | `check_circle_outline` |
| `CONFIRMED` | Terkonfirmasi | `#ECFDF5` | `#10B981` | `check_circle_outline` |
| `SUBMITTED` | Diajukan | `#EFF6FF` | `#3B82F6` | `access_time` |
| `REQUESTED` | Menunggu Konfirmasi | `#EFF6FF` | `#3B82F6` | `access_time` |
| `UNDER_REVIEW` / `IN_PROGRESS` | Sedang Direview / Sedang Berjalan | `#EEF2FF` | `#4F46E5` | `sync` |
| `REVISION` | Perlu Revisi | `#FFFBEB` | `#F59E0B` | `edit_note` |
| `REJECTED` / `CANCELLED` | Ditolak / Dibatalkan | `#FEF2F2` | `#EF4444` | `cancel_outlined` |
| `DRAFT` / `NOT_STARTED` | Draft / Belum Mulai | `#F1F5F9` | `#475569` | `circle_outlined` |

### 5.5 `AppTextField`
- White fill (`#FFFFFF`), `12px` radius, `16px 14px` padding.
- Default/Enabled border: `1px solid #E2E8F0`.
- Focused border: `1.5px solid #4F46E5`.
- Error border: `1px solid #EF4444`.
- Placeholder: `#94A3B8`, `13px`.

### 5.6 Notice & Error Banners
- **Advisor Verification Notice:** Soft blue box (`#EFF6FF`, border `#BFDBFE`, radius `10px–12px`) with `verified_user` icon (`#4F46E5`) and `#1E40AF` `11px` text.
- **Schedule Conflict / Form Error Banner:** `#FEF2F2` fill, `#EF4444` border (`0.3` opacity) & icon, `#EF4444` `12px` text.

### 5.7 Empty States & Shimmers
- Centered icon container (`64×64` circle in `#F1F5F9` or `#EEF2FF`) + concise headline + supportive explanation (`#64748B`) + full/centered Primary CTA button (`Ajukan Topik Sekarang`, `Jadwalkan Konsultasi`, `Coba Lagi`).
- Loading state uses soft Slate shimmer skeleton cards matching the card radius (`16px`).

---

## 6. Navigation & Information Architecture

- **Auth Flow:** `/` (Splash) → `/login` (Role auto-redirect on sign-in).
- **Student Shell (`/student/*`):**
  - Core sections accessible from Dashboard Quick Actions & Navigation:
    1. **Dashboard** (`/student/dashboard`)
    2. **Topik** (`/student/topic`, `/student/topic/new`, `/student/topic/edit/:id`, `/student/topic/detail/:id`)
    3. **Konsultasi** (`/student/consultation`, `/student/consultation/book`)
    4. **Progress** (`/student/progress`)
  - Utility & Overlay routes: `/student/notifications`, `/student/profile`, `/analytics`.
- **Lecturer Shell (`/lecturer/*`):**
  1. **Dashboard** (`/lecturer/dashboard`)
  2. **Pengajuan Topik** (`/lecturer/submissions`)
  3. **Konsultasi** (`/lecturer/consultations`)
  4. **Mahasiswa** (`/lecturer/students`, `/lecturer/students/detail`)
  - Utility routes: `/lecturer/notifications`, `/lecturer/profile`, `/analytics`.
- **Admin Shell (`/admin/*`):**
  1. **Dashboard** (`/admin/dashboard`)
  2. **Pengguna** (`/admin/users`)
  3. **Topik** (`/admin/topics`)
  4. **Monitoring Skripsi** (`/admin/theses`)

---

## 7. Screen-by-Screen UI Blueprints

### A. Authentication & Shared Screens

#### 1. Splash Screen (`/`)
- Centered vertical layout on pure `#FFFFFF` background.
- Circular `#EEF2FF` badge (`padding: 20px`) containing `school_rounded` icon (`56px`, `#4F46E5`).
- App title `"SkripsiFlow"` (`26px Bold #0F172A`), subtitle `"SaaS Bimbingan Skripsi Terstruktur"` (`13px #64748B`).
- Compact `#4F46E5` circular loading spinner (`24×24`).

#### 2. Login Screen (`/login`)
- Centered single-column form (`max-width: 420px`, `padding: 24px 32px`) on `#FFFFFF`.
- Top-left brand icon square (`14px` radius, `#EEF2FF` fill, `#4F46E5` graduation icon).
- Headline: `"Selamat Datang di SkripsiFlow"` (`22px Bold`) + subcopy (`13px #64748B`).
- **Quick Demo Role Selector Box** (`#F1F5F9` fill, `1px solid #E2E8F0`, `12px` radius):
  - Label `"Pilih Akun Demo (1-Tap):"` + 3 horizontal `ActionChip` pills (`👤 Mahasiswa`, `👨‍🏫 Dosen`, `⚙️ Admin`).
- Form fields: `Email Kampus` (`nama@universitas.ac.id`) + `Kata Sandi` (with visibility toggle) + Full-width Primary CTA `"Masuk"`.

#### 3. Notification Center (`/student/notifications`, `/lecturer/notifications`)
- AppBar `"Pusat Notifikasi"` with `"Tandai Dibaca"` text button.
- Vertical list (`10px` gap) of `AppCard`s:
  - Unread cards tinted with `30%` `#EEF2FF` and an `8×8` `#4F46E5` unread dot on the top right.
  - Leading `10px`-radius tinted icon badge (`success` for confirmed schedule, `primary` for approved topic, `slate500` for notes).
  - Bold title (`13px`), message body, and relative timestamp.

#### 4. Profile Screen (`/student/profile`, `/lecturer/profile`)
- Centered Profile Header `AppCard`: Large `#EEF2FF` circular avatar (`48px` icon), user full name (`17px Bold`), email (`13px #64748B`), and role pill badge (`Mahasiswa` / `Dosen Pembimbing`).
- Metadata Details `AppCard`: Stacked key-value rows separated by `1px` dividers (`Nomor Induk (NIM/NIDN)`, `Fakultas`, `Program Studi`, `Nomor WhatsApp`).
- Full-width Danger `AppButton`: `"Keluar dari Akun (Logout)"` triggering a confirmation `AlertDialog`.

---

### B. Student Screens

#### 5. Student Dashboard (`/student/dashboard`)
Vertical scrollable layout (`16px` padding) with 7 stacked sections:
1. **Hero Progress Card** (`20px` radius, Indigo-Violet gradient `#4338CA → #6366F1 → #7C3AED`, ambient translucent circles):
   - Header: Rocket icon badge + `"Roadmap Skripsi Anda"` + pill progress badge (`⚡ 37.5%`).
   - Glowing linear progress bar (`10px` height, `#38BDF8 → #FACC15` gradient on `20%` white track).
   - **Interactive 8-Stage Milestone Dots:** 8 numbered/checked circles (`26–30px`) across a horizontal row (`1..8`). Completed = `#34D399` checkmark; In Progress = `#FBBF24`; Locked = `30%` white. Tapping opens a Stage Detail Bottom Sheet.
   - Dark translucent footer strip (`rgba(0,0,0,0.18)`, `12px` radius): Flag icon + `"Aktif: [Stage Name] (#N)"` + `"Roadmap ›"` link.
2. **Key Stats Pills Row (3-column equal row, `8px` gap):**
   - `Konsultasi` (`N Sesi`, `#4F46E5`), `Revisi Selesai` (`N Catatan`, `#10B981`), `Progres Skripsi` (`Tahap X/8`, `#7C3AED`). Each card has a tinted top-left icon badge, chevron, bold value (`14px`), and micro label (`10px`).
3. **Akses Cepat (Quick Actions Dock):**
   - Single `AppCard` containing a 5-item horizontal icon dock (`48×48` squircle `14px` radius tiles with soft colored shadow):
     - `Topik` (`#4F46E5` / `#EEF2FF`)
     - `Jadwal` (`#0284C7` / `#F0F9FF`)
     - `Booking` (`#7C3AED` / `#F5F3FF`)
     - `Roadmap` (`#D97706` / `#FFFBEB`)
     - `Analytics` (`#EC4899` / `#FDF2F8`)
4. **Bimbingan Terdekat (Upcoming Consultation Card):**
   - Header with `"Lihat Semua"` link.
   - `AppCard` showing lecturer avatar box (`42×42`, `#EEF2FF`), lecturer name & `"Dosen Pembimbing Utama"`, `StatusBadge`, nested `#F8FAFC` schedule details box (Date, Time WIB, Agenda), and 2 side-by-side buttons (`Outline: Detail Jadwal` + `Primary: Sinkron Kalender` / `Ajukan Baru`).
   - Empty state inside card shows `"Belum Ada Jadwal Bimbingan"` + full-width `"Jadwalkan Bimbingan Baru"` button.
5. **Target & Catatan Skripsi (Interactive To-Do List):**
   - Header with pill counter (`"X dari Y selesai"`) and `"+ Tambah"` action link.
   - Checklist `AppCard` with interactive checkboxes for thesis action items.
6. **Topik Skripsi Aktif / Pengajuan Topik Card:**
   - Displays current topic title, `StatusBadge`, advisor name, and quick tap to detail or `"Ajukan Topik"` CTA if none.
7. **Smart Tips Card:**
   - Helpful rotating thesis tip banner at bottom of feed.

#### 6. Topic List, Form & Detail (`/student/topic`, `/student/topic/new`, `/student/topic/detail/:id`)
- **Topic Form (`/student/topic/new`):**
  - Sequential fields: `Judul Topik`, `Latar Belakang`, `Deskripsi Singkat`, `Rumusan Masalah`, `Tujuan Penelitian`, `Metodologi`, `Calon Dosen Pembimbing` (dropdown), and optional PDF upload.
  - **AI Assistant Panel (Naive Bayes + SVM):** Button `"Analisis Kualitas & Kategori Topik (AI)"` that runs ML checks inline, displaying predicted quality (`APPROVED`/`REVISION`/`REJECTED` + feedback), predicted research category (`NLP`, `Computer Vision`, `Data Mining`, etc.), and a 1-tap `"Terapkan Rekomendasi Dosen"` chip.
  - Dual action footer: `Outline: Simpan Draf` + `Primary: Submit Pengajuan`.
- **Topic Detail (`/student/topic/detail/:id`):**
  - Large `StatusBadge`, full structured proposal breakdown, lecturer feedback box (highlighted in `#FFFBEB` for `REVISION` or `#FEF2F2` for `REJECTED`), AI Insights trigger card, and `"Ajukan Perubahan Topik"` dialog trigger for approved topics.

#### 7. Consultation Booking & List (`/student/consultation`, `/student/consultation/book`)
- **Consultation List (`/student/consultation`):**
  - 2-tab view: `"Mendatang"` (Upcoming) & `"Riwayat"` (History).
  - Cards include date/time block, agenda, `StatusBadge`, post-session lecturer notes/action items, and `"Sinkron Kalender"` trigger opening **`CalendarSyncSheet`** (a `24px`-top-radius modal bottom sheet with Google Calendar, Apple/Device Calendar, and `.ics` options).
- **Consultation Booking (`/student/consultation/book`):**
  - Lecturer selector dropdown, interactive Date Picker card, Start Time & End Time slot pickers (auto-sets +1 hour), Agenda textarea, inline **409 Conflict Warning Banner** when lecturer schedule overlaps, and Primary `"Kirim Permintaan Konsultasi"` CTA.

#### 8. 8-Stage Progress Timeline (`/student/progress`)
- Top **Advisor Approval Notice Banner** (`#EFF6FF`).
- **Cumulative Progress Gauge Card:** Thesis title (`2 lines max`), overall percentage (`37.5%`), linear progress bar, and `"X dari 8 Tahap Selesai"`.
- **Embedded ML Prediction Cards** (auto-fetched from FastAPI):
  - *Estimasi Selesai (Linear Regression):* Predicted remaining/total days & target completion date.
  - *Analisis Risiko Ketepatan Waktu (Logistic Regression):* On-time probability % & Risk Level badge (`Low` / `Medium` / `High`).
- **Interactive Vertical 8-Stage Timeline:**
  - Stages: `1. Pengajuan Topik`, `2. Proposal Skripsi`, `3. Seminar Proposal`, `4. Pengumpulan Data`, `5. Analisis Data`, `6. Penyusunan Naskah`, `7. Seminar Hasil`, `8. Sidang Akhir`.
  - Connected vertical rail with status nodes (`#10B981` Check for Completed, `#4F46E5` Active pulse for In Progress, `#CBD5E1` Lock icon for Not Started) + expandable notes/upload document modal per active stage.

---

### C. Machine Learning Analytics Suite (Dark Mode)

#### 9. ML Analytics Dashboard (`/analytics`)
- **Surface Theme:** Deep Dark Slate (`#0F172A` scaffold, `#1E293B` AppBar & elevated cards, `#FFFFFF` primary text, `#94A3B8` secondary text, `#818CF8` active indicator).
- **Typography:** `Outfit` (`22px Bold` title, `13px SemiBold` tabs).
- **4 Scrollable Tabs:**
  1. **Prediksi Waktu** (*Linear Regression*): 6 interactive range sliders (`Tahapan Saat Ini 1–8`, `Progress 0–100%`, `Hari Sejak Mulai`, `Total Konsultasi`, `Total Revisi`, `Rata-rata Hari/Stage`) + `"Prediksi"` button + blue result card (`#3B82F6` accent) showing estimated days.
  2. **Risiko** (*Logistic Regression*): Parameter sliders + risk gauge / probability % card (`Tepat Waktu` vs `Berisiko Terlambat`).
  3. **Evaluasi Topik** (*Naive Bayes*): Text inputs for title, background, problem, methodology + quality verdict card + improvement feedback.
  4. **Kategori Topik** (*SVM*): Text inputs + predicted research cluster pill + recommended lecturer match.

---

### D. Lecturer & Admin Screens

#### 10. Lecturer Dashboard & Supervision (`/lecturer/dashboard`, `/lecturer/students`, `/lecturer/students/detail`)
- **Lecturer Dashboard:**
  - Top summary counters: `Mahasiswa Dibimbing`, `Topik Menunggu Review`, `Konsultasi Hari Ini`.
  - **Permintaan Pergantian Topik** section (cards with `"Setujui"` `#10B981` & `"Tolak"` `#EF4444` action dialogs showing old topic & student reason).
  - **Jadwal Konsultasi Mendatang** cards with quick `"Terima"` / `"Tolak"` / `"Selesaikan & Beri Catatan"` actions.
  - **Daftar Mahasiswa Bimbingan** list with progress percentage bars and current stage badge; tapping opens **Student Detail View** (student profile, approved topic, consultation history, and 8-stage approval controls).

#### 11. Admin Panel (`/admin/dashboard`, `/admin/users`, `/admin/topics`, `/admin/theses`)
- **Admin Dashboard:**
  - AppBar `"Panel Administrator"` with email subtitle & logout icon.
  - `2×2` Stat Grid (`childAspectRatio: 2.0`):
    - `Total Mahasiswa` (`#4F46E5`), `Total Dosen` (`#7C3AED`), `Topik Diajukan` (`#F59E0B`), `Sesi Konsultasi` (`#10B981`).
  - **Manajemen Master Data** grouped `AppCard` with `ListTile` navigation rows:
    1. `Kelola Data Mahasiswa & Dosen` → `/admin/users` (searchable/filterable user list with role filter & CRUD).
    2. `Rekapitulasi Pengajuan Topik` → `/admin/topics` (campus-wide topic status overview).
    3. `Monitoring Laju Kelulusan Skripsi` → `/admin/theses` (faculty/program filter + 8-stage progress breakdown).

---

## 8. Design Guardrails for Stitch Generation (Do's & Don'ts)

- **DO** keep all standard screens on `#F8FAFC` (`slate50`) background with `#FFFFFF` `16px`-radius cards bordered by `1px solid #E2E8F0`.
- **DO** use `#0F172A` (`slate900`) dark theme **exclusively** for the `ML Analytics` (`/analytics`) screen so data visualizations and sliders stand out cleanly.
- **DO** render all status indicators as rounded `20px` pills using the exact `*Light` background + semantic foreground pairs defined in Section 5.4.
- **DO** preserve Bahasa Indonesia academic terminology (`Dosen Pembimbing`, `Pengajuan Topik`, `Seminar Proposal`, `Sidang Akhir`, `WIB`).
- **DON'T** use heavy drop shadows on regular cards — rely on hairline borders (`#E2E8F0`) and whitespace (`16px` page margin, `12px–20px` vertical spacing).
- **DON'T** omit empty states or error states; include clear icon-in-circle illustrations and direct recovery CTAs (`Ajukan Topik Sekarang`, `Coba Lagi`).
