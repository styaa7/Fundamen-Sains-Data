"""
SkripsiFlow Gemini AI Advisor — Integrasi LLM Terpusat.

Menyediakan helper bersama `_call_gemini_json` (dengan auto-discovery model aktif
saat model default mengalami 404 / deprecation) untuk:
  1. Pra-review & alternatif judul topik skripsi
  2. AI Action Plan Coach (rencana kerja mingguan sesuai tahap & risiko ML)
  3. AI Agenda Konsultasi Mahasiswa & Ringkasan Bimbingan Dosen
  4. Smart Tips Kontekstual harian di Dashboard Mahasiswa
"""

import json
import os
from typing import Any, Dict, List, Optional, Tuple

import httpx

_DEFAULT_MODEL_CANDIDATES: List[str] = [
    "gemini-3.6-flash",
    "gemini-3.5-flash",
    "gemini-3.5-flash-lite",
    "gemini-3.7-flash",
    "gemini-3.8-flash",
    "gemini-flash-latest",
]

_cached_active_model: Optional[str] = None


class AiAdvisorError(Exception):
    """Error terstruktur saat memanggil Gemini AI API."""

    def __init__(self, message: str, status_code: int = 502):
        super().__init__(message)
        self.message = message
        self.status_code = status_code


def _extract_json_payload(raw_text: str) -> Dict[str, Any]:
    cleaned = raw_text.strip()
    if cleaned.startswith("```"):
        lines = cleaned.splitlines()
        if len(lines) >= 3:
            cleaned = "\n".join(lines[1:-1]).strip()
            if cleaned.lower().startswith("json"):
                cleaned = cleaned[4:].strip()
    return json.loads(cleaned)


def _str_list(data: Dict[str, Any], key: str) -> List[str]:
    val = data.get(key)
    if not isinstance(val, list):
        return []
    return [str(item).strip() for item in val if str(item).strip()]


def _extract_google_error(response: httpx.Response) -> str:
    try:
        data = response.json()
        err = data.get("error")
        if isinstance(err, dict) and err.get("message"):
            return str(err["message"]).strip()
    except Exception:
        pass
    return f"HTTP {response.status_code}"


def _is_usable_text_model(name: str, methods: List[str]) -> bool:
    if "generateContent" not in methods:
        return False
    lower = name.lower()
    blocked_tokens = ("image", "tts", "audio", "live", "embedding", "veo", "robotics", "computer-use")
    return not any(tok in lower for tok in blocked_tokens)


async def _discover_active_flash_model(
    client: httpx.AsyncClient,
    api_key: str,
) -> Optional[str]:
    try:
        resp = await client.get(
            "https://generativelanguage.googleapis.com/v1beta/models",
            params={"key": api_key},
        )
        if resp.status_code >= 400:
            return None
        models = resp.json().get("models", [])
    except Exception:
        return None

    flash_candidates: List[str] = []
    other_candidates: List[str] = []
    for entry in models:
        raw_name = str(entry.get("name") or "")
        short_name = raw_name.removeprefix("models/").strip()
        methods = entry.get("supportedGenerationMethods") or []
        if not short_name or not _is_usable_text_model(short_name, methods):
            continue
        lower = short_name.lower()
        if "flash" in lower:
            # Utamakan flash stabil di atas lite / preview
            if "lite" not in lower and "preview" not in lower and "exp" not in lower:
                flash_candidates.insert(0, short_name)
            else:
                flash_candidates.append(short_name)
        elif "gemini" in lower:
            other_candidates.append(short_name)

    if flash_candidates:
        return flash_candidates[0]
    if other_candidates:
        return other_candidates[0]
    return None


async def _call_gemini_json(
    prompt: str,
    *,
    temperature: float = 0.4,
) -> Tuple[Dict[str, Any], str]:
    global _cached_active_model

    api_key = (os.getenv("GEMINI_API_KEY") or "").strip()
    if not api_key:
        raise AiAdvisorError(
            "GEMINI_API_KEY belum dikonfigurasi di server (.env / Render Environment).",
            status_code=503,
        )

    env_model = (os.getenv("GEMINI_MODEL") or "").strip().removeprefix("models/")
    candidates: List[str] = []
    for m in [env_model, _cached_active_model, *_DEFAULT_MODEL_CANDIDATES]:
        if m and m not in candidates:
            candidates.append(m)

    payload = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {
            "temperature": temperature,
            "responseMimeType": "application/json",
        },
    }

    response: Optional[httpx.Response] = None
    used_model = candidates[0]

    try:
        discovered_tried = False
        async with httpx.AsyncClient(timeout=20.0) as client:
            for model_name in candidates:
                used_model = model_name
                endpoint = (
                    f"https://generativelanguage.googleapis.com/v1beta/models/"
                    f"{model_name}:generateContent"
                )
                response = await client.post(
                    endpoint,
                    params={"key": api_key},
                    json=payload,
                )
                if response.status_code == 200:
                    break

                # Coba model fallback lain jika model tidak tersedia (404) atau sedang penuh (429/503)
                if response.status_code in (404, 429, 503):
                    if response.status_code == 404 and not discovered_tried:
                        discovered_tried = True
                        discovered = await _discover_active_flash_model(client, api_key)
                        if discovered and discovered not in candidates:
                            candidates.append(discovered)
                    continue

                # Error fatal (misal 400/401/403 API key tidak valid) -> hentikan segera
                break
    except httpx.TimeoutException as exc:
        raise AiAdvisorError(
            "Permintaan ke Gemini API timeout (>20 detik).",
            status_code=504,
        ) from exc
    except httpx.HTTPError as exc:
        raise AiAdvisorError(
            f"Koneksi ke Gemini API gagal: {exc}",
            status_code=502,
        ) from exc

    assert response is not None

    if response.status_code == 429:
        raise AiAdvisorError(
            "Kuota Gemini API sedang penuh (rate limit). Coba beberapa saat lagi.",
            status_code=429,
        )
    if response.status_code >= 400:
        detail = _extract_google_error(response)
        raise AiAdvisorError(
            f"Gemini API menolak permintaan (HTTP {response.status_code}): {detail}",
            status_code=502,
        )

    _cached_active_model = used_model

    try:
        body = response.json()
        raw_text = body["candidates"][0]["content"]["parts"][0]["text"]
        parsed = _extract_json_payload(raw_text)
    except (KeyError, IndexError, TypeError, json.JSONDecodeError) as exc:
        raise AiAdvisorError(
            "Respons Gemini API tidak sesuai format JSON yang diharapkan.",
            status_code=502,
        ) from exc

    if not isinstance(parsed, dict):
        raise AiAdvisorError(
            "Respons JSON Gemini harus berbentuk objek.",
            status_code=502,
        )

    return parsed, used_model


async def review_topic_with_gemini(
    *,
    title: str,
    background: str,
    problem_formulation: str,
    methodology: str,
    description: str,
    ml_quality: Dict[str, Any],
    ml_category: Dict[str, Any],
) -> Dict[str, Any]:
    prompt = (
        "Anda adalah dosen pembimbing skripsi di Indonesia yang objektif, konstruktif, dan singkat.\n"
        "Evaluasi usulan topik skripsi mahasiswa berikut berdasarkan konteks akademik serta hasil "
        "model Machine Learning internal (Naive Bayes & SVM).\n\n"
        f"Judul: {title}\n"
        f"Latar Belakang: {background or '-'}\n"
        f"Deskripsi: {description or '-'}\n"
        f"Rumusan Masalah: {problem_formulation or '-'}\n"
        f"Metodologi: {methodology or '-'}\n\n"
        f"Hasil ML Kelayakan (Naive Bayes): status={ml_quality.get('predicted_status')}, "
        f"confidence={ml_quality.get('confidence')}\n"
        f"Hasil ML Kategori (SVM): kategori={ml_category.get('predicted_category')}, "
        f"confidence={ml_category.get('confidence')}\n\n"
        "Balas HANYA JSON valid dengan struktur persis seperti berikut (Bahasa Indonesia):\n"
        "{\n"
        '  "ringkasan": "2-3 kalimat evaluasi keseluruhan kelayakan & ketajaman topik",\n'
        '  "kelebihan": ["poin kelebihan 1", "poin kelebihan 2"],\n'
        '  "saran_perbaikan": ["langkah perbaikan konkret 1", "langkah perbaikan konkret 2", "langkah perbaikan konkret 3"],\n'
        '  "alternatif_judul": ["Alternatif Judul Akademik 1", "Alternatif Judul Akademik 2"]\n'
        "}"
    )

    parsed, model_name = await _call_gemini_json(prompt, temperature=0.4)
    return {
        "ringkasan": str(parsed.get("ringkasan") or "").strip(),
        "kelebihan": _str_list(parsed, "kelebihan"),
        "saran_perbaikan": _str_list(parsed, "saran_perbaikan"),
        "alternatif_judul": _str_list(parsed, "alternatif_judul"),
        "model": model_name,
    }


async def generate_study_plan_with_gemini(
    *,
    thesis_title: str,
    current_stage_order: int,
    current_stage_name: str,
    overall_progress_percentage: float,
    estimated_days_remaining: int,
    risk_level: str,
    ontime_probability: float,
    total_consultations: int,
) -> Dict[str, Any]:
    prompt = (
        "Anda adalah AI Academic Coach untuk mahasiswa skripsi di Indonesia.\n"
        "Susun rencana aksi mingguan yang praktis, realistis, dan memotivasi berdasarkan metrik progres ML.\n\n"
        f"Judul Skripsi: {thesis_title}\n"
        f"Tahap Berjalan: Tahap {current_stage_order} dari 8 ({current_stage_name})\n"
        f"Progres Keseluruhan: {overall_progress_percentage:.1f}%\n"
        f"Estimasi Selesai (Linear Regression): {estimated_days_remaining} hari\n"
        f"Risiko Keterlambatan (Logistic Regression): {risk_level} (peluang tepat waktu {ontime_probability * 100:.0f}%)\n"
        f"Total Konsultasi: {total_consultations} kali\n\n"
        "Balas HANYA JSON valid (Bahasa Indonesia):\n"
        "{\n"
        '  "fokus_utama": "1-2 kalimat strategi utama sesuai tahap dan tingkat risiko saat ini",\n'
        '  "langkah_minggu_ini": ["Target aksi konkret 1", "Target aksi konkret 2", "Target aksi konkret 3"],\n'
        '  "siapkan_untuk_bimbingan": "1 kalimat hal terpenting yang perlu dibawa saat konsultasi berikutnya"\n'
        "}"
    )

    parsed, model_name = await _call_gemini_json(prompt, temperature=0.4)
    return {
        "fokus_utama": str(parsed.get("fokus_utama") or "").strip(),
        "langkah_minggu_ini": _str_list(parsed, "langkah_minggu_ini"),
        "siapkan_untuk_bimbingan": str(parsed.get("siapkan_untuk_bimbingan") or "").strip(),
        "model": model_name,
    }


async def generate_consultation_helper_with_gemini(
    *,
    mode: str,
    thesis_title: str,
    current_stage_order: int,
    current_stage_name: str,
    progress_percentage: float,
    recent_notes: List[str],
) -> Dict[str, Any]:
    notes_block = "\n".join(f"- {n}" for n in recent_notes[:6]) if recent_notes else "- Belum ada catatan revisi sebelumnya."

    if mode == "lecturer_summary":
        prompt = (
            "Anda adalah asisten akademik untuk Dosen Pembimbing skripsi di Indonesia.\n"
            "Ringkas kesiapan mahasiswa berdasarkan tahap berjalan dan riwayat catatan revisi agar dosen cepat mengambil keputusan ACC tahap.\n\n"
            f"Judul Skripsi: {thesis_title}\n"
            f"Tahap Berjalan: Tahap {current_stage_order}/8 — {current_stage_name} ({progress_percentage:.0f}%)\n"
            f"Riwayat Catatan & Bimbingan:\n{notes_block}\n\n"
            "Balas HANYA JSON valid (Bahasa Indonesia):\n"
            "{\n"
            '  "ringkasan": "2 kalimat ringkasan posisi progres mahasiswa saat ini",\n'
            '  "poin_utama": ["Poin verifikasi / temuan penting 1", "Poin verifikasi 2", "Poin verifikasi 3"],\n'
            '  "rekomendasi": "1 kalimat rekomendasi hal yang dicek dosen sebelum menyetujui kenaikan tahap"\n'
            "}"
        )
    else:
        prompt = (
            "Anda membantu mahasiswa menyusun draf agenda bimbingan skripsi yang sopan, padat, dan siap dikirim ke dosen pembimbing.\n\n"
            f"Judul Skripsi: {thesis_title}\n"
            f"Tahap Berjalan: Tahap {current_stage_order}/8 — {current_stage_name} ({progress_percentage:.0f}%)\n"
            f"Konteks/Catatan Terakhir:\n{notes_block}\n\n"
            "Balas HANYA JSON valid (Bahasa Indonesia):\n"
            "{\n"
            '  "ringkasan": "2-3 kalimat draf agenda siap pakai di kolom Pengajuan Konsultasi",\n'
            '  "poin_utama": ["Pertanyaan/topik diskusi 1", "Pertanyaan/topik diskusi 2", "Pertanyaan/topik diskusi 3"],\n'
            '  "rekomendasi": "Lampiran atau draf yang sebaiknya disiapkan sebelum bertemu dosen"\n'
            "}"
        )

    parsed, model_name = await _call_gemini_json(prompt, temperature=0.45)
    return {
        "mode": mode,
        "ringkasan": str(parsed.get("ringkasan") or "").strip(),
        "poin_utama": _str_list(parsed, "poin_utama"),
        "rekomendasi": str(parsed.get("rekomendasi") or "").strip(),
        "model": model_name,
    }


async def generate_smart_tip_with_gemini(
    *,
    thesis_title: str,
    stage_order: int,
    stage_name: str,
    progress_percentage: float,
    total_consultations: int,
) -> Dict[str, Any]:
    prompt = (
        "Berikan 1 tip harian skripsi yang sangat spesifik, praktis, dan singkat (maksimal 25 kata) "
        "dalam Bahasa Indonesia tanpa emoji sesuai konteks mahasiswa:\n"
        f"Judul: {thesis_title or 'Belum ada judul tetap'}\n"
        f"Tahap: {stage_order}/8 ({stage_name}), Progres {progress_percentage:.0f}%, Konsultasi {total_consultations}x\n\n"
        "Balas HANYA JSON valid:\n"
        '{"tip": "...", "kategori": "Metodologi / Penulisan / Bimbingan / Riset"}'
    )

    parsed, model_name = await _call_gemini_json(prompt, temperature=0.6)
    return {
        "tip": str(parsed.get("tip") or "").strip(),
        "kategori": str(parsed.get("kategori") or "Bimbingan").strip(),
        "model": model_name,
    }
