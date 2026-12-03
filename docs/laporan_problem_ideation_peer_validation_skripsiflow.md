# PENUGASAN FUNDAMEN SAINS DATA
## Problem Ideation & Peer Validation — SkripsiFlow

**Mata Kuliah:** Fundamen Sains Data  
**Tanggal Penugasan:** Rabu, 2 Desember 2026  
**Tahap:** Proyek Besar Pengembangan Ekosistem Digital Berbasis AI (Tahap 1 — *Problem Ideation & Peer Validation*)

---

## A. Identitas dan Ide Produk

### 1. Identitas Pengusul
- **Nama Lengkap:** Arvianta Satya Pramadani
- **NIM:** 25523027
- **Nama Sementara Produk:** **SkripsiFlow** *(Platform SaaS Bimbingan Skripsi Terstruktur Berbasis Machine Learning)*

### 2. Deskripsi Singkat Ide Produk
**SkripsiFlow** adalah platform perangkat lunak layanan (*Software as a Service / SaaS*) berbasis aplikasi *mobile/web* (**Flutter**), *backend cloud* (**Supabase: PostgreSQL, Auth, & Edge Functions**), dan layanan analitik prediktif (**FastAPI Machine Learning API**). Platform ini mendigitalkan seluruh siklus bimbingan tugas akhir/skripsi—mulai dari pengajuan topik dan pra-evaluasi proposal, penjadwalan konsultasi anti-bentrok, pencatatan *digital logbook*, hingga pemantauan 8 tahapan progres dan deteksi dini risiko keterlambatan kelulusan bagi mahasiswa, dosen pembimbing, dan pengelola Program Studi.

---

### 3. Jawaban Pertanyaan Identifikasi Masalah dan Keunggulan Produk

#### 1) Problem (Permasalahan yang Ingin Diselesaikan & Urgensinya)
Proses bimbingan tugas akhir atau skripsi di mayoritas perguruan tinggi masih dijalankan secara manual dan terfragmentasi di berbagai kanal komunikasi informal, yang menimbulkan tiga akar permasalahan utama:
- **Siklus pengajuan topik yang lambat dan rawan *mismatch* kepakaran:** Mahasiswa kerap mengajukan judul atau proposal yang masih terlalu dangkal, kurang data pendukung, atau tidak sesuai format melalui formulir cetak maupun pesan singkat. Dosen harus menyaring proposal tersebut secara manual di tengah kesibukan Tri Dharma sehingga umpan balik sering baru diterima setelah 1–2 minggu hanya untuk status ditolak/revisi. Selain itu, pembagian dosen pembimbing yang hanya berbasis pemerataan kuota berisiko memicu ketidaksesuaian topik dengan bidang kepakaran dosen.
- **Friksi penjadwalan dan risiko bentrok (*double-booking*):** Karena mahasiswa tidak mengetahui ketersediaan slot waktu dosen, penentuan jadwal konsultasi dilakukan lewat tawar-menawar berkepanjangan di WhatsApp. Kondisi ini memicu bentrok jadwal antar-mahasiswa, antrean menumpuk di ruang dosen, pembatalan sepihak, serta terganggunya privasi dosen di luar jam kerja.
- **Hilangnya jejak revisi dan fenomena *"black box"* bagi Program Studi:** Bukti bimbingan masih bergantung pada buku kendali kertas yang mudah hilang atau rusak, dengan catatan tulisan tangan yang ringkas dan sulit ditelusuri kembali. Di sisi lain, Ketua Program Studi (Kaprodi) umumnya hanya memiliki data di awal (pengajuan judul) dan akhir (pendaftaran sidang), tanpa visibilitas *real-time* atas kemacetan progres mahasiswa maupun sistem peringatan dini (*early warning*) untuk mencegah keterlambatan kelulusan.

**Mengapa masalah ini penting diselesaikan?**  
Skripsi adalah fase penentu kelulusan jenjang sarjana (S1). Keterlambatan penyelesaian skripsi berdampak langsung pada psikologis dan beban biaya studi mahasiswa, menurunkan angka kelulusan tepat waktu (*on-time graduation rate*) sebagai Indikator Kinerja Utama (IKU) perguruan tinggi, serta menyulitkan penyediaan bukti rekam jejak bimbingan yang rapi saat proses akreditasi Program Studi (BAN-PT / LAM-INFOKOM).

#### 2) Target Users (Pengguna Sasaran dan Kebutuhan Mereka)
1. **Mahasiswa Tingkat Akhir (S1):**
   - *Kebutuhan:* Peta jalan (*roadmap*) tahapan skripsi yang terstruktur dari awal hingga yudisium, umpan balik cepat atas kelayakan topik sebelum menunggu antrean dosen, kepastian jadwal bimbingan tanpa harus menebak waktu luang dosen, serta catatan revisi digital yang tersimpan permanen agar tidak terjadi salah paham pada pertemuan berikutnya.
2. **Dosen Pembimbing:**
   - *Kebutuhan:* Kendali penuh atas jadwal slot konsultasi yang bebas bentrok, penyaringan awal agar proposal yang masuk ke antrean sudah memenuhi standar kelayakan minimum dan sesuai bidang keahliannya, serta akses cepat ke riwayat *logbook* bimbingan mahasiswa sebelum sesi konsultasi dimulai.
3. **Pimpinan Program Studi / Koordinator Tugas Akhir (Kaprodi & Admin Prodi):**
   - *Kebutuhan:* *Dashboard* pemantauan progres seluruh mahasiswa bimbingan secara *real-time*, pemetaan distribusi topik terhadap kepakaran dosen, sistem deteksi dini mahasiswa berisiko terlambat lulus (*High Risk*) untuk intervensi akademik tepat waktu, serta arsip data bimbingan yang siap audit untuk keperluan akreditasi.

#### 3) Existing Solutions (Cara Penyelesaian Masalah Saat Ini)
Saat ini, sebagian besar institusi dan mahasiswa menyelesaikan proses tersebut secara tambal sulam (*workarounds*):
- **Pengajuan topik:** Menggunakan formulir kertas, Google Forms, atau dokumen Word yang dikirim melalui email/WhatsApp ke koordinator tugas akhir atau calon dosen pembimbing.
- **Koordinasi jadwal bimbingan:** Mengandalkan pesan pribadi atau grup WhatsApp/Telegram untuk menanyakan kesediaan waktu dosen secara manual.
- **Pencatatan progres dan revisi:** Menggunakan kartu kendali / *logbook* bimbingan fisik berbasis kertas dengan tanda tangan basah dosen setiap selesai pertemuan.
- **Pemantauan oleh Prodi:** Koordinator atau admin prodi merekap data mahasiswa secara berkala menggunakan *spreadsheet* (Microsoft Excel / Google Sheets) hanya menjelang batas pendaftaran seminar proposal atau sidang akhir.

#### 4) Competitor Analysis (Analisis Kompetitor / Solusi Alternatif)
Terdapat beberapa solusi yang sudah tersedia di ekosistem akademik maupun komersial:
- **Sistem Informasi Tugas Akhir Internal Kampus** (contoh: **SIBISON UNJ** — Sistem Informasi Bimbingan Skripsi Online FIP UNJ; **SITASI UPN "Veteran" Jawa Timur** — Sistem Informasi Tugas Akhir Prodi Sistem Informasi):
  - *Kelebihan:* Terintegrasi dengan prosedur administratif internal masing-masing kampus dan menyediakan pencatatan *logbook* secara digital (*paperless*).
  - *Kekurangan:* Umumnya dibangun terbatas untuk kebutuhan administrasi dasar kampus tertentu (tidak bersifat SaaS lintas institusi), antarmuka cenderung kaku dan kurang optimal di perangkat *mobile*, belum memiliki penyaringan kualitas topik otomatis berbasis NLP, serta tidak memiliki modul analitik prediktif risiko keterlambatan kelulusan.
- **Alat Manajemen Proyek & Kolaborasi Umum** (contoh: **Trello**, **Notion**, dikombinasikan dengan **WhatsApp**):
  - *Kelebihan:* Sangat fleksibel, gratis untuk penggunaan dasar, mudah digunakan untuk membuat daftar tugas (*checklist*/Kanban) dan berbagi catatan.
  - *Kekurangan:* Tidak memodelkan aturan bisnis akademik perguruan tinggi (seperti alur transisi status pengajuan topik dan 8 tahapan skripsi terbobot), tidak memiliki mekanisme reservasi jadwal dosen anti-bentrok, tidak terhubung dengan kontrol akses berbasis peran institusi (Mahasiswa–Dosen–Kaprodi), dan tidak memiliki kecerdasan buatan untuk pemetaan kepakaran maupun prediksi kelulusan.
- **Platform Asisten Penulisan Skripsi Berbasis AI** (contoh: **Dospem.id**, **Dosbing.ai**, **SOM AI**):
  - *Kelebihan:* Responsif 24/7 membantu mahasiswa secara mandiri (B2C) dalam mencari ide judul, menyusun kerangka penulisan, merangkum jurnal, hingga parafrase.
  - *Kekurangan:* Hanya berfokus pada sisi penulisan individu mahasiswa dan tidak menghubungkan mahasiswa dengan dosen pembimbing maupun Prodi dalam satu alur kerja resmi (tidak ada manajemen jadwal, *approval* topik resmi, *logbook* terverifikasi dosen, ataupun *dashboard* monitoring Prodi).
- **Platform Manajemen Supervisi Riset Pascasarjana** (contoh: **Lectimax**):
  - *Kelebihan:* Menyediakan ruang kerja terintegrasi bagi dosen/peneliti untuk memantau progres draf mahasiswa, memberi catatan revisi, serta evaluasi berbasis rubrik.
  - *Kekurangan:* Berfokus pada konteks riset pascasarjana dan beban kerja dosen/peneliti global berbahasa Inggris, belum disesuaikan dengan alur tahapan skripsi S1 di Indonesia (Pengajuan Topik, Sempro, Pengumpulan Data, Semhas, Sidang Akhir) maupun model prediksi kelulusan berbasis parameter bimbingan lokal.

*(Perbandingan terstruktur lengkap disajikan pada Tabel Bagian B.)*

#### 5) Proposed Solution (Solusi yang Ditawarkan)
**SkripsiFlow** menggabungkan tata kelola bimbingan akademik dan analitik sains data dalam satu ekosistem terpadu yang terdiri atas **3 pilar fungsional**:
1. **Pilar 1 — Pengajuan Topik Terstruktur & Pra-Evaluasi Cerdas:**  
   Mahasiswa mengisi formulir pengajuan baku yang mencakup 4 komponen: *Judul*, *Latar Belakang*, *Rumusan Masalah*, dan *Metodologi*. Sebelum masuk ke antrean dosen, sistem melakukan pra-evaluasi kualitas dan kategorisasi bidang riset secara otomatis agar pengajuan yang diterima dosen sudah terstruktur, relevan, dan tepat sasaran.
2. **Pilar 2 — Penjadwalan Konsultasi Anti-Bentrok & *Digital Logbook*:**  
   Dosen menetapkan ketersediaan waktu bimbingan. Mahasiswa mengajukan reservasi slot waktu melalui *Supabase Edge Function* (`book-consultation`) yang memvalidasi durasi sesi (15–120 menit) serta memeriksa irisan jadwal (`scheduled_start < end` dan `scheduled_end > start`) secara langsung di server database untuk mencegah *double-booking*. Setelah pertemuan berlangsung (`COMPLETED`), dosen wajib mengisi catatan revisi yang tersimpan permanen sebagai *digital logbook* berstempel waktu.
3. **Pilar 3 — Monitoring 8 Tahapan Terbobot & *Early Warning Dashboard*:**  
   Progres skripsi distandarisasi ke dalam **8 tahapan berurutan** dengan bobot progres masing-masing **12.5%** hingga **100%**: (1) Pengajuan Topik, (2) Proposal Skripsi, (3) Seminar Proposal, (4) Pengumpulan Data, (5) Analisis Data, (6) Penyusunan Naskah Skripsi, (7) Seminar Hasil, dan (8) Sidang Akhir Skripsi. Setiap tahapan yang disetujui dosen otomatis membuka tahapan berikutnya dan memperbarui metrik prediksi penyelesaian secara *real-time* di *dashboard* mahasiswa, dosen, dan Prodi.

#### 6) Competitive Advantage (Keunggulan Kompetitif yang Spesifik)
Keunggulan **SkripsiFlow** tidak sekadar mengklaim penggunaan AI, melainkan terletak pada keterpaduan aturan bisnis akademik, keandalan transaksi sistem, dan analitik prediktif berbasis alur kerja nyata:
- **Validasi Konflik Jadwal Atomik di Level Server & Database:** Berbeda dari koordinasi manual lewat WhatsApp atau kalender terpisah, pengajuan konsultasi pada SkripsiFlow divalidasi oleh *Edge Function* dengan pemeriksaan irisan waktu terhadap status `REQUESTED` dan `CONFIRMED` serta penguncian baris data di PostgreSQL, sehingga menjamin *zero double-booking* tanpa tawar-menawar chat.
- **Alur Kerja Terikat (*State Machine* & *Audit-Ready Logbook*):** Sistem mewajibkan aturan bisnis akademik secara ketat (misalnya: sesi `CONFIRMED` hanya dapat berubah menjadi `COMPLETED` apabila dosen telah mengisi catatan perbaikan, dan 8 tahapan progres baru terbuka otomatis setelah topik berstatus `APPROVED`). Hal ini menghasilkan jejak audit digital yang siap dipakai langsung untuk kebutuhan akreditasi Prodi.
- ***Workflow-Embedded Machine Learning* (Hulu ke Hilir):** Berbeda dengan platform AI penulisan B2C (yang terputus dari alur dosen/kampus) maupun sistem informasi kampus konvensional (yang pasif hanya mencatat administrasi), AI pada SkripsiFlow tertanam langsung pada titik kritis keputusan: menyaring kualitas pengajuan awal sebelum membebani dosen, memetakan bidang topik ke kepakaran dosen, dan memberi peringatan dini keterlambatan kelulusan kepada Prodi.
- **Keamanan Akses Berbasis Peran (*Row Level Security*):** Seluruh data mahasiswa, catatan revisi dosen, dan metrik risiko Prodi diamankan menggunakan kebijakan *Row Level Security (RLS)* di Supabase PostgreSQL sehingga setiap peran hanya dapat mengakses data sesuai otoritas akademiknya.

#### 7) AI & Machine Learning (Nilai Tambah Spesifik pada Solusi)
Layanan Machine Learning pada SkripsiFlow berjalan pada *backend* **FastAPI** (`ml_api`) yang terhubung dengan aplikasi utama melalui 4 endpoint prediksi terdedikasi:
1. **Multinomial Naive Bayes + TF-IDF & Filter Heuristik (`POST /predict/topic-quality`):**
   - *Fungsi:* Mengevaluasi teks gabungan (*judul, latar belakang, rumusan masalah, metodologi*) untuk memprediksi kelayakan awal topik (`APPROVED`, `REVISION`, `REJECTED`) beserta saran perbaikan spesifik dan deteksi teks tidak bermakna (*gibberish/spam*).
   - *Nilai Tambah:* Mahasiswa langsung mendapatkan umpan balik dalam hitungan detik untuk memperbaiki proposal yang terlalu dangkal sebelum dikirim, sehingga memangkas siklus penolakan berulang dan menghemat waktu review dosen. (Pada pengujian internal dengan data latih sintetis terstruktur, model mencapai akurasi `96.67%`).
2. **Support Vector Machine / SVM Kernel RBF + TF-IDF (`POST /predict/topic-category`):**
   - *Fungsi:* Mengklasifikasikan proposal ke dalam **7 kategori bidang riset** (`AI/ML`, `IoT`, `Mobile Dev`, `Web Dev`, `Data Science`, `Cybersecurity`, `Game Dev`) beserta probabilitas keyakinan dan daftar rekomendasi dosen pembimbing sesuai bidang keahlian.
   - *Nilai Tambah:* Mengurangi risiko *mismatch* antara topik penelitian mahasiswa dan kepakaran dosen pembimbing saat koordinator melakukan penetapan pembimbing.
3. **Linear Regression (`POST /predict/completion-time`):**
   - *Fungsi:* Memprediksi estimasi sisa hari penyelesaian skripsi (`days_to_complete`) berdasarkan 6 fitur aktivitas aktual: `current_stage_order`, `overall_progress_percentage`, `days_since_start`, `total_consultations`, `total_revisions`, dan `avg_days_per_stage`.
   - *Nilai Tambah:* Memberikan gambaran kuantitatif yang realistis kepada mahasiswa dan dosen mengenai proyeksi waktu lulus berdasarkan laju progres nyata mereka (pada evaluasi data sintetis terstruktur: `MAE = 9.05 hari`, `R² = 0.9786`).
4. **Logistic Regression (`POST /predict/ontime-risk`):**
   - *Fungsi:* Memprediksi probabilitas kelulusan tepat waktu (`On-Time` vs `Delayed`) dari fitur `current_stage_order`, `overall_progress_percentage`, `days_since_start`, `consultation_frequency`, `revision_count`, dan `stage_completion_rate`, lalu mengklasifikasikan tingkat risiko mahasiswa (`Low`, `Medium`, `High Risk`).
   - *Nilai Tambah:* Mengubah sistem dari sekadar pencatatan pasif menjadi *Early Warning System* bagi Kaprodi untuk mendeteksi mahasiswa berisiko terlambat lulus sejak dini (pada evaluasi data sintetis terstruktur: `Accuracy = 89.00%`, `Recall = 96.05%`, `F1-Score = 92.99%`).

> *Catatan Metodologis:* Pada tahap rancangan dan prototipe awal saat ini, keempat model dilatih menggunakan data sintetis yang dimodelkan mengikuti skema database SkripsiFlow. Pada implementasi di perguruan tinggi, model akan dikalibrasi ulang menggunakan data historis kelulusan dan arsip topik riil kampus terkait.

---

## B. Analisis Kompetitor

| Nama Kompetitor | Tautan / Sumber | Kelebihan | Kekurangan | Peluang Keunggulan Produk Anda |
| :--- | :--- | :--- | :--- | :--- |
| **SIBISON UNJ & SITASI UPN "Veteran" Jawa Timur** *(Sistem Informasi TA Internal Kampus)* | https://unj.ac.id (FIP UNJ) / https://upnjatim.ac.id (Fasilkom UPN Jatim) | - Sudah terintegrasi dengan birokrasi internal kampus.<br>- Mendukung pencatatan bimbingan *paperless* dan rekapitulasi nilai/status tahap akhir. | - Terbatas untuk lingkungan kampus masing-masing (tidak *multi-tenant* SaaS).<br>- Tidak ada pra-evaluasi kualitas topik otomatis maupun *matchmaking* bidang keahlian.<br>- Belum menyediakan prediksi sisa hari penyelesaian atau skor risiko keterlambatan. | **SkripsiFlow** menawarkan platform SaaS terstandar berbasis *mobile* & web yang langsung menggabungkan administrasi bimbingan dengan pra-penyaringan topik AI (Naive Bayes & SVM) dan *Early Warning System* berbasis regresi bagi Prodi. |
| **Trello / Notion + WhatsApp** *(Alat Manajemen Proyek Umum & Chat)* | https://trello.com <br> https://www.notion.so | - Gratis untuk penggunaan dasar dan sangat fleksibel.<br>- Familiar bagi mahasiswa dan mudah digunakan untuk mencatat progres bab secara visual. | - Tidak memiliki alur *state machine* persetujuan akademik (Mahasiswa–Dosen–Prodi).<br>- Penjadwalan tetap mengandalkan chat manual sehingga rawan *double-booking* dan mengganggu privasi dosen.<br>- Tidak ada validasi catatan revisi wajib maupun analitik prediktif skripsi. | **SkripsiFlow** mengunci alur bisnis akademik secara ketat, menyediakan reservasi slot konsultasi anti-bentrok di level server/database, serta mewajibkan *digital logbook* berstempel waktu pada setiap sesi selesai. |
| **Dospem.id, Dosbing.ai, & SOM AI** *(Platform Asisten Penulisan Skripsi Berbasis AI)* | https://dospem.id <br> https://dosbing.ai <br> https://somai.id | - Tersedia 24/7 membantu mahasiswa mencari ide judul, kerangka bab, ringkasan literatur, dan parafrase.<br>- Antarmuka modern dan fokus pada konteks penulisan mahasiswa Indonesia. | - Bersifat *single-player* (B2C untuk mahasiswa saja), tidak terhubung ke dosen pembimbing maupun Prodi.<br>- Tidak memiliki fitur penjadwalan konsultasi, *approval* topik resmi, *logbook* audit, atau monitoring progres 8 tahapan. | **SkripsiFlow** tidak bersaing menjadi penulis otomatis, melainkan menjadi ekosistem kolaborasi resmi Mahasiswa–Dosen–Prodi di mana AI digunakan untuk menjaga kualitas pengajuan awal, kecocokan dosen, dan ketepatan waktu lulus. |
| **Lectimax** *(Platform Manajemen Supervisi Riset & Tesis)* | https://www.lectimax.com | - Dirancang khusus untuk supervisi akademik dan menggantikan *spreadsheet* pelacakan mahasiswa.<br>- Mendukung kontrol versi draf, komentar inline, dan kolaborasi pembimbing. | - Berfokus pada ekosistem riset/pascasarjana global berbahasa Inggris.<br>- Tidak dirancang mengikuti alur spesifik tahapan skripsi S1 Indonesia (Sempro, Semhas, Sidang) dan tidak menyediakan prediksi *on-time graduation risk* berbasis frekuensi bimbingan lokal. | **SkripsiFlow** diadaptasi penuh untuk struktur 8 tahapan skripsi perguruan tinggi Indonesia dengan dukungan model klasifikasi teks proposal berbahasa Indonesia serta dashboard risiko kelulusan untuk Kaprodi. |

---

## C. Hasil Peer Validation

> **Petunjuk Pengisian:** Lakukan presentasi ide **SkripsiFlow** kepada **minimal 3 mahasiswa di luar tim proyek** (dan dianjurkan juga ke calon pengguna seperti mahasiswa tingkat akhir/dosen). Minta masing-masing *reviewer* memberikan penilaian independen skala **1–5** (`1 = Sangat Kurang`, `2 = Kurang`, `3 = Cukup`, `4 = Baik`, `5 = Sangat Baik`) beserta **komentar dan saran yang kritis**.

| Aspek | Reviewer 1 | Reviewer 2 | Reviewer 3 |
| :--- | :--- | :--- | :--- |
| **Nama dan NIM** | `[Isi Nama & NIM Reviewer 1]` | `[Isi Nama & NIM Reviewer 2]` | `[Isi Nama & NIM Reviewer 3]` |
| **Relevansi masalah** *(1–5)* | `[Skor 1–5]` | `[Skor 1–5]` | `[Skor 1–5]` |
| **Signifikansi masalah** *(1–5)* | `[Skor 1–5]` | `[Skor 1–5]` | `[Skor 1–5]` |
| **Kesesuaian solusi** *(1–5)* | `[Skor 1–5]` | `[Skor 1–5]` | `[Skor 1–5]` |
| **Keunggulan kompetitif** *(1–5)* | `[Skor 1–5]` | `[Skor 1–5]` | `[Skor 1–5]` |
| **Potensi adopsi** *(1–5)* | `[Skor 1–5]` | `[Skor 1–5]` | `[Skor 1–5]` |
| **Komentar dan saran** | `[Catat masukan kritis, kekhawatiran adopsi, atau saran fitur dari Reviewer 1]` | `[Catat masukan kritis, kekhawatiran adopsi, atau saran fitur dari Reviewer 2]` | `[Catat masukan kritis, kekhawatiran adopsi, atau saran fitur dari Reviewer 3]` |
| **Tanggal validasi** | `[DD Desember 2026]` | `[DD Desember 2026]` | `[DD Desember 2026]` |

### Panduan Pertanyaan Kritis untuk Membantu Reviewer Memberi Masukan Nyata
Agar *reviewer* tidak sekadar memberi persetujuan, ajukan pertanyaan pemantik berikut saat presentasi:
1. *Dari sisi mahasiswa, apakah pra-evaluasi topik oleh AI terasa membantu atau justru menyulitkan jika penilaiannya berbeda dengan selera dosen pembimbing?*
2. *Dari sisi dosen, hambatan apa yang paling mungkin membuat dosen enggan memperbarui slot jadwal atau mengisi digital logbook di aplikasi baru?*
3. *Apakah fitur prediksi sisa hari dan risiko keterlambatan membantu motivasi mahasiswa, atau berisiko menimbulkan kecemasan berlebih?*

---

## D. Revisi Ide (Diisi Setelah Peer Validation Selesai)

### 1. Rangkuman Masukan dari Ketiga Reviewer
- **Poin Kesamaan / Masalah Utama yang Disoroti:**  
  `[Rangkum pola kritik atau saran yang muncul dari Reviewer 1, 2, dan 3 setelah sesi validasi selesai]`
- **Masukan Terkait Alur Pengguna & Adopsi:**  
  `[Rangkum masukan mengenai kemudahan penggunaan bagi mahasiswa dan dosen]`
- **Masukan Terkait Peran AI/ML:**  
  `[Rangkum masukan mengenai akurasi, transparansi, atau batasan fitur AI/ML]`

### 2. Tindak Lanjut Masukan (Diterima vs. Tidak Diterima)

| No | Masukan / Saran Reviewer | Sumber | Keputusan | Alasan Keputusan |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `[Contoh: Tambahkan opsi banding/override dosen jika hasil pra-evaluasi AI kurang tepat]` | `[Reviewer ...]` | `[Diterima / Tidak Diterima]` | `[Jelaskan alasan teknis/bisnisnya]` |
| 2 | `[Masukan ke-2 dari reviewer]` | `[Reviewer ...]` | `[Diterima / Tidak Diterima]` | `[Jelaskan alasan teknis/bisnisnya]` |
| 3 | `[Masukan ke-3 dari reviewer]` | `[Reviewer ...]` | `[Diterima / Tidak Diterima]` | `[Jelaskan alasan teknis/bisnisnya]` |

### 3. Rumusan Masalah, Solusi, dan Keunggulan Produk Setelah Validasi
- **Rumusan Masalah Final (Pasca-Validasi):**  
  `[Perbarui rumusan masalah jika ada penajaman dari hasil masukan reviewer, atau jelaskan bagian mana yang diperkuat]`
- **Rumusan Solusi Final (Pasca-Validasi):**  
  `[Perbarui deskripsi solusi dan penyesuaian alur/fitur berdasarkan masukan yang diterima]`
- **Keunggulan Produk Final (Pasca-Validasi):**  
  `[Perbarui keunggulan kompetitif yang paling relevan dan tervalidasi oleh calon pengguna/reviewer]`
