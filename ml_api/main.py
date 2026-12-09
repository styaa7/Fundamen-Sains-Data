"""
SkripsiFlow ML API — FastAPI Server

Provides REST API endpoints for all 4 ML models:
  1. POST /predict/completion-time   — Linear Regression
  2. POST /predict/ontime-risk       — Logistic Regression
  3. POST /predict/topic-quality     — Naive Bayes
  4. POST /predict/topic-category    — SVM
  5. GET  /models/metrics            — Training metrics

Usage:
    uvicorn main:app --host 0.0.0.0 --port 8000 --reload
"""

import os
import json
from datetime import datetime, timezone
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from typing import List, Optional

load_dotenv(dotenv_path=os.path.join(os.path.dirname(__file__), ".env"))

# Import ML models
from models.linear_regression_model import predict as predict_lr
from models.logistic_regression_model import predict as predict_logr
from models.naive_bayes_model import predict as predict_nb
from models.svm_model import predict as predict_svm
from models.ai_advisor import (
    AiAdvisorError,
    generate_consultation_helper_with_gemini,
    generate_smart_tip_with_gemini,
    generate_study_plan_with_gemini,
    get_ai_provider_status,
    review_topic_with_gemini,
)

# =============================================================================
# FastAPI App Setup
# =============================================================================
app = FastAPI(
    title="SkripsiFlow ML API",
    description="API Machine Learning untuk SkripsiFlow — SaaS Bimbingan Skripsi",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
)

# CORS — allow Flutter app to connect
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, restrict this
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# =============================================================================
# Request/Response Models (Pydantic)
# =============================================================================

# --- Linear Regression ---
class CompletionTimeRequest(BaseModel):
    current_stage_order: int = Field(..., ge=1, le=8, description="Tahapan saat ini (1-8)")
    overall_progress_percentage: float = Field(..., ge=0, le=100, description="Persentase progress keseluruhan")
    days_since_start: int = Field(..., ge=1, description="Jumlah hari sejak mulai skripsi")
    total_consultations: int = Field(..., ge=0, description="Total jumlah konsultasi")
    total_revisions: int = Field(..., ge=0, description="Total jumlah revisi topik")
    avg_days_per_stage: float = Field(..., ge=0, description="Rata-rata hari per tahapan")

    model_config = {
        "json_schema_extra": {
            "examples": [
                {
                    "current_stage_order": 3,
                    "overall_progress_percentage": 37.5,
                    "days_since_start": 90,
                    "total_consultations": 5,
                    "total_revisions": 1,
                    "avg_days_per_stage": 30.0,
                }
            ]
        }
    }


# --- Logistic Regression ---
class OntimeRiskRequest(BaseModel):
    current_stage_order: int = Field(..., ge=1, le=8, description="Tahapan saat ini (1-8)")
    overall_progress_percentage: float = Field(..., ge=0, le=100, description="Persentase progress")
    days_since_start: int = Field(..., ge=1, description="Jumlah hari sejak mulai")
    consultation_frequency: float = Field(..., ge=0, description="Frekuensi konsultasi per bulan")
    revision_count: int = Field(..., ge=0, description="Jumlah revisi topik")
    stage_completion_rate: float = Field(..., ge=0, description="Rasio stage selesai vs expected")
    avg_lecturer_turnaround_days: float = Field(
        5.0,
        ge=0,
        le=60,
        description="Rata-rata waktu tunggu umpan balik dosen (hari)",
    )

    model_config = {
        "json_schema_extra": {
            "examples": [
                {
                    "current_stage_order": 4,
                    "overall_progress_percentage": 50.0,
                    "days_since_start": 120,
                    "consultation_frequency": 1.5,
                    "revision_count": 2,
                    "stage_completion_rate": 0.8,
                    "avg_lecturer_turnaround_days": 5.0,
                }
            ]
        }
    }


# --- Naive Bayes ---
class TopicQualityRequest(BaseModel):
    title: str = Field(..., min_length=5, description="Judul topik skripsi")
    background: str = Field(..., min_length=10, description="Latar belakang penelitian")
    problem_formulation: str = Field(..., min_length=10, description="Rumusan masalah")
    methodology: str = Field(..., min_length=10, description="Metodologi penelitian")

    model_config = {
        "json_schema_extra": {
            "examples": [
                {
                    "title": "Implementasi Algoritma Machine Learning untuk Prediksi Kelulusan Mahasiswa",
                    "background": "Perkembangan teknologi AI memberikan dampak signifikan pada sektor pendidikan tinggi.",
                    "problem_formulation": "Bagaimana merancang model prediksi yang akurat untuk memprediksi kelulusan mahasiswa?",
                    "methodology": "Penelitian ini menggunakan metode CRISP-DM dengan algoritma Random Forest dan SVM.",
                }
            ]
        }
    }


# --- SVM ---
class TopicCategoryRequest(BaseModel):
    title: str = Field(..., min_length=5, description="Judul topik skripsi")
    description: str = Field(..., min_length=10, description="Deskripsi topik")
    methodology: Optional[str] = Field("", description="Metodologi (opsional)")

    model_config = {
        "json_schema_extra": {
            "examples": [
                {
                    "title": "Sistem Smart Home Otomatis Berbasis Arduino dan MQTT",
                    "description": "Penelitian ini merancang sistem IoT yang menghubungkan perangkat rumah melalui jaringan internet.",
                    "methodology": "Menggunakan mikrokontroler Arduino Mega dengan sensor DHT22 dan modul WiFi ESP8266.",
                }
            ]
        }
    }


# --- AI Topic Advisor (Gemini) ---
class AiTopicReviewRequest(BaseModel):
    title: str = Field(..., min_length=5, description="Judul topik skripsi")
    background: Optional[str] = Field("", description="Latar belakang penelitian")
    problem_formulation: Optional[str] = Field("", description="Rumusan masalah")
    methodology: Optional[str] = Field("", description="Metodologi penelitian")
    description: Optional[str] = Field("", description="Deskripsi tambahan topik")


class AiStudyPlanRequest(BaseModel):
    thesis_title: str = Field(..., min_length=3, description="Judul skripsi aktif")
    current_stage_order: int = Field(..., ge=1, le=8)
    current_stage_name: str = Field(..., min_length=2)
    overall_progress_percentage: float = Field(0.0, ge=0, le=100)
    estimated_days_remaining: int = Field(60, ge=0)
    risk_level: str = Field("LOW")
    ontime_probability: float = Field(0.8, ge=0, le=1)
    total_consultations: int = Field(0, ge=0)


class AiConsultationHelperRequest(BaseModel):
    mode: str = Field("student_agenda", pattern="^(student_agenda|lecturer_summary)$")
    thesis_title: str = Field(..., min_length=3)
    current_stage_order: int = Field(1, ge=1, le=8)
    current_stage_name: str = Field("Pengajuan Topik")
    progress_percentage: float = Field(0.0, ge=0, le=100)
    recent_notes: List[str] = Field(default_factory=list)


class AiSmartTipRequest(BaseModel):
    thesis_title: str = Field("")
    stage_order: int = Field(1, ge=1, le=8)
    stage_name: str = Field("Pengajuan Topik")
    progress_percentage: float = Field(0.0, ge=0, le=100)
    total_consultations: int = Field(0, ge=0)


# =============================================================================
# API Endpoints
# =============================================================================

@app.get("/", tags=["Root"])
def root():
    return {
        "service": "SkripsiFlow ML API",
        "version": "1.0.0",
        "endpoints": {
            "prediction": [
                "POST /predict/completion-time",
                "POST /predict/ontime-risk",
                "POST /predict/topic-quality",
                "POST /predict/topic-category",
            ],
            "ai_assistant": [
                "POST /ai/review-topic",
                "POST /ai/study-plan",
                "POST /ai/consultation-helper",
                "POST /ai/smart-tip",
            ],
            "info": [
                "GET /health",
                "GET /models/metrics",
                "GET /docs",
            ],
        },
    }


@app.get("/health", tags=["Model Info"])
async def health_check(probe_ai: bool = False):
    """
    🩺 Health Check Server ML API, Model .joblib, & Kesiapan AI Advisor.
    """
    saved_dir = os.path.join(os.path.dirname(__file__), "saved_models")
    required_artifacts = {
        "linear_regression": [
            "linear_regression.joblib",
            "lr_scaler.joblib",
        ],
        "logistic_regression": [
            "logistic_regression.joblib",
            "logr_scaler.joblib",
        ],
        "naive_bayes": [
            "naive_bayes_pipeline.joblib",
        ],
        "svm": [
            "svm_pipeline.joblib",
        ],
    }

    models_status = {}
    for model_key, files in required_artifacts.items():
        ready = all(os.path.exists(os.path.join(saved_dir, fname)) for fname in files)
        models_status[model_key] = {
            "ready": ready,
            "files": files,
        }

    all_models_ready = all(item["ready"] for item in models_status.values())
    ai_status = await get_ai_provider_status(probe_live=probe_ai)

    overall_status = "healthy" if (all_models_ready and ai_status["active"]) else "degraded"

    return {
        "success": True,
        "status": overall_status,
        "service": "SkripsiFlow ML API",
        "version": "1.0.0",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "ml_models": {
            "all_ready": all_models_ready,
            "ready_count": sum(1 for item in models_status.values() if item["ready"]),
            "total_count": len(models_status),
            "details": models_status,
        },
        "ai_advisor": ai_status,
    }


@app.post("/predict/completion-time", tags=["Predictions"])
def predict_completion_time(request: CompletionTimeRequest):
    """
    📈 Linear Regression — Prediksi Waktu Penyelesaian Skripsi
    
    Memprediksi estimasi jumlah hari yang dibutuhkan mahasiswa
    untuk menyelesaikan skripsi berdasarkan progress saat ini.
    """
    try:
        result = predict_lr(request.model_dump())
        return {"success": True, "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Prediction error: {str(e)}")


@app.post("/ai/review-topic", tags=["AI Assistant"])
async def ai_review_topic(request: AiTopicReviewRequest):
    """
    ✨ Gemini AI Advisor — Evaluasi & Pertajam Topik Skripsi

    Menggabungkan hasil Naive Bayes & SVM dengan Gemini API untuk
    memberikan ringkasan evaluasi, kelebihan, saran perbaikan, dan alternatif judul.
    """
    title = request.title.strip()
    background = (request.background or "").strip() or title
    problem = (request.problem_formulation or "").strip() or title
    methodology = (request.methodology or "").strip() or title
    description = (request.description or "").strip() or background

    try:
        ml_quality = predict_nb(
            {
                "title": title,
                "background": background,
                "problem_formulation": problem,
                "methodology": methodology,
            }
        )
        ml_category = predict_svm(
            {
                "title": title,
                "description": description,
                "methodology": request.methodology or "",
            }
        )
        ai_result = await review_topic_with_gemini(
            title=title,
            background=request.background or "",
            problem_formulation=request.problem_formulation or "",
            methodology=request.methodology or "",
            description=request.description or "",
            ml_quality=ml_quality,
            ml_category=ml_category,
        )
        return {
            "success": True,
            "data": {
                **ai_result,
                "ml_quality": ml_quality,
                "ml_category": ml_category,
            },
        }
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI review error: {str(exc)}")


@app.post("/ai/study-plan", tags=["AI Assistant"])
async def ai_study_plan(request: AiStudyPlanRequest):
    """✨ Gemini AI Coach — Rencana Aksi Mingguan Skripsi."""
    try:
        data = await generate_study_plan_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI study plan error: {str(exc)}")


@app.post("/ai/consultation-helper", tags=["AI Assistant"])
async def ai_consultation_helper(request: AiConsultationHelperRequest):
    """✨ Gemini AI — Susun Agenda Konsultasi Mahasiswa & Ringkasan Dosen."""
    try:
        data = await generate_consultation_helper_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI consultation helper error: {str(exc)}")


@app.post("/ai/smart-tip", tags=["AI Assistant"])
async def ai_smart_tip(request: AiSmartTipRequest):
    """✨ Gemini AI — Smart Tip Kontekstual Skripsi."""
    try:
        data = await generate_smart_tip_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI smart tip error: {str(exc)}")


@app.post("/predict/ontime-risk", tags=["Predictions"])
def predict_ontime_risk(request: OntimeRiskRequest):
    """
    🎯 Logistic Regression — Prediksi Risiko Keterlambatan
    
    Mengklasifikasikan apakah mahasiswa akan selesai tepat waktu
    atau terlambat, beserta tingkat risiko (LOW/MEDIUM/HIGH).
    """
    try:
        result = predict_logr(request.model_dump())
        return {"success": True, "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Prediction error: {str(e)}")


@app.post("/ai/review-topic", tags=["AI Assistant"])
async def ai_review_topic(request: AiTopicReviewRequest):
    """
    ✨ Gemini AI Advisor — Evaluasi & Pertajam Topik Skripsi

    Menggabungkan hasil Naive Bayes & SVM dengan Gemini API untuk
    memberikan ringkasan evaluasi, kelebihan, saran perbaikan, dan alternatif judul.
    """
    title = request.title.strip()
    background = (request.background or "").strip() or title
    problem = (request.problem_formulation or "").strip() or title
    methodology = (request.methodology or "").strip() or title
    description = (request.description or "").strip() or background

    try:
        ml_quality = predict_nb(
            {
                "title": title,
                "background": background,
                "problem_formulation": problem,
                "methodology": methodology,
            }
        )
        ml_category = predict_svm(
            {
                "title": title,
                "description": description,
                "methodology": request.methodology or "",
            }
        )
        ai_result = await review_topic_with_gemini(
            title=title,
            background=request.background or "",
            problem_formulation=request.problem_formulation or "",
            methodology=request.methodology or "",
            description=request.description or "",
            ml_quality=ml_quality,
            ml_category=ml_category,
        )
        return {
            "success": True,
            "data": {
                **ai_result,
                "ml_quality": ml_quality,
                "ml_category": ml_category,
            },
        }
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI review error: {str(exc)}")


@app.post("/ai/study-plan", tags=["AI Assistant"])
async def ai_study_plan(request: AiStudyPlanRequest):
    """✨ Gemini AI Coach — Rencana Aksi Mingguan Skripsi."""
    try:
        data = await generate_study_plan_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI study plan error: {str(exc)}")


@app.post("/ai/consultation-helper", tags=["AI Assistant"])
async def ai_consultation_helper(request: AiConsultationHelperRequest):
    """✨ Gemini AI — Susun Agenda Konsultasi Mahasiswa & Ringkasan Dosen."""
    try:
        data = await generate_consultation_helper_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI consultation helper error: {str(exc)}")


@app.post("/ai/smart-tip", tags=["AI Assistant"])
async def ai_smart_tip(request: AiSmartTipRequest):
    """✨ Gemini AI — Smart Tip Kontekstual Skripsi."""
    try:
        data = await generate_smart_tip_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI smart tip error: {str(exc)}")


@app.post("/predict/topic-quality", tags=["Predictions"])
def predict_topic_quality(request: TopicQualityRequest):
    """
    📝 Naive Bayes — Pra-Evaluasi Kualitas Topik Skripsi
    
    Mengklasifikasikan topik skripsi apakah kemungkinan APPROVED,
    REVISION, atau REJECTED berdasarkan teks pengajuan.
    """
    try:
        result = predict_nb(request.model_dump())
        return {"success": True, "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Prediction error: {str(e)}")


@app.post("/ai/review-topic", tags=["AI Assistant"])
async def ai_review_topic(request: AiTopicReviewRequest):
    """
    ✨ Gemini AI Advisor — Evaluasi & Pertajam Topik Skripsi

    Menggabungkan hasil Naive Bayes & SVM dengan Gemini API untuk
    memberikan ringkasan evaluasi, kelebihan, saran perbaikan, dan alternatif judul.
    """
    title = request.title.strip()
    background = (request.background or "").strip() or title
    problem = (request.problem_formulation or "").strip() or title
    methodology = (request.methodology or "").strip() or title
    description = (request.description or "").strip() or background

    try:
        ml_quality = predict_nb(
            {
                "title": title,
                "background": background,
                "problem_formulation": problem,
                "methodology": methodology,
            }
        )
        ml_category = predict_svm(
            {
                "title": title,
                "description": description,
                "methodology": request.methodology or "",
            }
        )
        ai_result = await review_topic_with_gemini(
            title=title,
            background=request.background or "",
            problem_formulation=request.problem_formulation or "",
            methodology=request.methodology or "",
            description=request.description or "",
            ml_quality=ml_quality,
            ml_category=ml_category,
        )
        return {
            "success": True,
            "data": {
                **ai_result,
                "ml_quality": ml_quality,
                "ml_category": ml_category,
            },
        }
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI review error: {str(exc)}")


@app.post("/ai/study-plan", tags=["AI Assistant"])
async def ai_study_plan(request: AiStudyPlanRequest):
    """✨ Gemini AI Coach — Rencana Aksi Mingguan Skripsi."""
    try:
        data = await generate_study_plan_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI study plan error: {str(exc)}")


@app.post("/ai/consultation-helper", tags=["AI Assistant"])
async def ai_consultation_helper(request: AiConsultationHelperRequest):
    """✨ Gemini AI — Susun Agenda Konsultasi Mahasiswa & Ringkasan Dosen."""
    try:
        data = await generate_consultation_helper_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI consultation helper error: {str(exc)}")


@app.post("/ai/smart-tip", tags=["AI Assistant"])
async def ai_smart_tip(request: AiSmartTipRequest):
    """✨ Gemini AI — Smart Tip Kontekstual Skripsi."""
    try:
        data = await generate_smart_tip_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI smart tip error: {str(exc)}")


@app.post("/predict/topic-category", tags=["Predictions"])
def predict_topic_category(request: TopicCategoryRequest):
    """
    🔬 SVM — Kategorisasi Bidang Topik Skripsi
    
    Mengklasifikasikan topik skripsi ke dalam kategori bidang
    penelitian dan merekomendasikan dosen pembimbing.
    """
    try:
        result = predict_svm(request.model_dump())
        return {"success": True, "data": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Prediction error: {str(e)}")


@app.post("/ai/review-topic", tags=["AI Assistant"])
async def ai_review_topic(request: AiTopicReviewRequest):
    """
    ✨ Gemini AI Advisor — Evaluasi & Pertajam Topik Skripsi

    Menggabungkan hasil Naive Bayes & SVM dengan Gemini API untuk
    memberikan ringkasan evaluasi, kelebihan, saran perbaikan, dan alternatif judul.
    """
    title = request.title.strip()
    background = (request.background or "").strip() or title
    problem = (request.problem_formulation or "").strip() or title
    methodology = (request.methodology or "").strip() or title
    description = (request.description or "").strip() or background

    try:
        ml_quality = predict_nb(
            {
                "title": title,
                "background": background,
                "problem_formulation": problem,
                "methodology": methodology,
            }
        )
        ml_category = predict_svm(
            {
                "title": title,
                "description": description,
                "methodology": request.methodology or "",
            }
        )
        ai_result = await review_topic_with_gemini(
            title=title,
            background=request.background or "",
            problem_formulation=request.problem_formulation or "",
            methodology=request.methodology or "",
            description=request.description or "",
            ml_quality=ml_quality,
            ml_category=ml_category,
        )
        return {
            "success": True,
            "data": {
                **ai_result,
                "ml_quality": ml_quality,
                "ml_category": ml_category,
            },
        }
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI review error: {str(exc)}")


@app.post("/ai/study-plan", tags=["AI Assistant"])
async def ai_study_plan(request: AiStudyPlanRequest):
    """✨ Gemini AI Coach — Rencana Aksi Mingguan Skripsi."""
    try:
        data = await generate_study_plan_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI study plan error: {str(exc)}")


@app.post("/ai/consultation-helper", tags=["AI Assistant"])
async def ai_consultation_helper(request: AiConsultationHelperRequest):
    """✨ Gemini AI — Susun Agenda Konsultasi Mahasiswa & Ringkasan Dosen."""
    try:
        data = await generate_consultation_helper_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI consultation helper error: {str(exc)}")


@app.post("/ai/smart-tip", tags=["AI Assistant"])
async def ai_smart_tip(request: AiSmartTipRequest):
    """✨ Gemini AI — Smart Tip Kontekstual Skripsi."""
    try:
        data = await generate_smart_tip_with_gemini(**request.model_dump())
        return {"success": True, "data": data}
    except AiAdvisorError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    except Exception as exc:
        raise HTTPException(status_code=500, detail=f"AI smart tip error: {str(exc)}")


@app.get("/models/metrics", tags=["Model Info"])
def get_model_metrics():
    """
    📊 Get training metrics for all models.
    """
    metrics_path = os.path.join(
        os.path.dirname(__file__), "saved_models", "training_metrics.json"
    )
    if not os.path.exists(metrics_path):
        raise HTTPException(
            status_code=404,
            detail="Training metrics not found. Run 'python train.py' first.",
        )

    with open(metrics_path, "r") as f:
        metrics = json.load(f)

    return {"success": True, "data": metrics}


# =============================================================================
# Run server
# =============================================================================
if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
