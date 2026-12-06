"""
Naive Bayes Model — Klasifikasi Kualitas Topik Skripsi

Mengklasifikasikan apakah topik skripsi yang diajukan kemungkinan
akan APPROVED, REVISION, atau REJECTED berdasarkan teks pengajuan.
"""

import os
from typing import Any, cast
import joblib
import pandas as pd
from sklearn.naive_bayes import MultinomialNB
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.model_selection import train_test_split
from sklearn.metrics import (
    accuracy_score,
    classification_report,
    confusion_matrix,
)
from sklearn.pipeline import Pipeline

MODEL_DIR = os.path.join(os.path.dirname(__file__), "..", "saved_models")
MODEL_PATH = os.path.join(MODEL_DIR, "naive_bayes_pipeline.joblib")

LABELS = ["APPROVED", "REVISION", "REJECTED"]
LABEL_DESCRIPTIONS = {
    "APPROVED": "Topik layak diajukan",
    "REVISION": "Saran perbaikan proposal (Advisory)",
    "NEEDS_LECTURER_REVIEW": "Perlu tinjauan dosen (Borderline)",
    "REJECTED": "Input tidak valid / terlalu singkat",
}


def train(data_path: str) -> dict:
    """Train the Naive Bayes text classification model and save it."""
    os.makedirs(MODEL_DIR, exist_ok=True)

    df = pd.read_csv(data_path)
    X = df["combined_text"]
    y = df["status"]

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )

    # Pipeline: TF-IDF Vectorizer → Multinomial Naive Bayes
    pipeline = Pipeline([
        ("tfidf", TfidfVectorizer(
            max_features=5000,
            ngram_range=(1, 2),
            stop_words=None,  # Keep Indonesian stop words as features
            min_df=2,
        )),
        ("classifier", MultinomialNB(alpha=0.1)),
    ])

    pipeline.fit(X_train, y_train)

    y_pred = pipeline.predict(X_test)
    cm = confusion_matrix(y_test, y_pred, labels=LABELS)
    report = cast(
        dict[str, Any],
        classification_report(y_test, y_pred, output_dict=True),
    )

    metrics = {
        "accuracy": round(float(accuracy_score(y_test, y_pred)), 4),
        "confusion_matrix": cm.tolist(),
        "per_class": {
            label: {
                "precision": round(float(report[label]["precision"]), 4),
                "recall": round(float(report[label]["recall"]), 4),
                "f1_score": round(float(report[label]["f1-score"]), 4),
            }
            for label in LABELS
            if label in report
        },
        "vocabulary_size": len(pipeline.named_steps["tfidf"].vocabulary_),
    }

    joblib.dump(pipeline, MODEL_PATH)

    print(f"📝 Naive Bayes trained → Accuracy = {metrics['accuracy']}")
    print(f"   Vocabulary size: {metrics['vocabulary_size']} terms")
    return metrics


def _is_gibberish(text: str) -> bool:
    """Deteksi teks tidak bermakna (acak/keyboard smashing)."""
    words = text.strip().split()
    if len(words) < 3:
        return True
    avg_len = sum(len(w) for w in words) / len(words)
    # Kata normal bahasa Indonesia rata-rata 4-12 karakter
    if avg_len > 15:
        return True
    # Setidaknya 2 kata dengan 3+ karakter unik (bukan "aaa", "fsfs")
    real_words = [w for w in words if len(set(w.lower())) >= 3]
    if len(real_words) < 2:
        return True
    return False


def _check_minimum_quality(text_fields: dict):
    """Validasi kualitas minimum sebelum masuk model ML."""
    title = text_fields.get('title', '').strip()
    background = text_fields.get('background', '').strip()
    problem = text_fields.get('problem_formulation', '').strip()
    methodology = text_fields.get('methodology', '').strip()

    if len(title.split()) < 3:
        return False, "Judul terlalu singkat. Minimal 3 kata."
    if len(background.split()) < 10:
        return False, "Latar belakang terlalu singkat. Jelaskan konteks dan urgensi penelitian."
    if len(problem.split()) < 5:
        return False, "Rumusan masalah terlalu singkat. Tulis minimal 1 pertanyaan penelitian yang jelas."
    if len(methodology.split()) < 5:
        return False, "Metodologi terlalu singkat. Jelaskan metode/pendekatan penelitian."

    # Cek gibberish pada judul dan gabungan teks
    if _is_gibberish(title):
        return False, "Judul tidak dapat dikenali. Gunakan kalimat yang bermakna."
    combined_check = f"{title} {background} {problem} {methodology}"
    if _is_gibberish(combined_check):
        return False, "Teks tidak dapat dikenali. Pastikan menggunakan kalimat yang bermakna."

    return True, ""


def predict(text_fields: dict) -> dict:
    """
    Predict topic quality/status.

    Args:
        text_fields: dict with keys: title, background, problem_formulation, methodology
    Returns:
        dict with predicted status, probabilities per class, and feedback
    """
    # === Validasi sebelum masuk model ML (hanya blokir/peringatkan jika spam/gibberish) ===
    is_valid, reason = _check_minimum_quality(text_fields)
    if not is_valid:
        return {
            "predicted_status": "REJECTED",
            "predicted_label": LABEL_DESCRIPTIONS["REJECTED"],
            "probabilities": {"APPROVED": 0.0, "REVISION": 0.05, "REJECTED": 0.95},
            "feedback": f"Input belum memadai / terdeteksi tidak bermakna: {reason}",
            "is_borderline": False,
            "is_spam_or_invalid": True,
            "advisory_only": False,
            "model": "Naive Bayes (Multinomial) — Spam/Quality Filter",
            "input_preview": text_fields.get('title', '')[:200],
        }

    pipeline = joblib.load(MODEL_PATH)

    combined = (
        f"{text_fields.get('title', '')}. "
        f"{text_fields.get('background', '')} "
        f"{text_fields.get('problem_formulation', '')} "
        f"{text_fields.get('methodology', '')}"
    )

    prediction = pipeline.predict([combined])[0]
    probabilities = pipeline.predict_proba([combined])[0]
    classes = pipeline.classes_

    prob_dict = {
        cls: round(float(prob), 4) for cls, prob in zip(classes, probabilities)
    }

    sorted_probs = sorted(prob_dict.items(), key=lambda x: x[1], reverse=True)
    top_prob = sorted_probs[0][1] if sorted_probs else 0.0
    second_prob = sorted_probs[1][1] if len(sorted_probs) > 1 else 0.0
    is_borderline = (top_prob < 0.65) or ((top_prob - second_prob) < 0.20)

    # Posisikan hasil model ML teks valid sebagai advisory (bukan penolakan keras)
    # agar topik inovatif / istilah khusus tetap ditinjau oleh dosen pembimbing.
    if prediction == "APPROVED" and not is_borderline:
        final_status = "APPROVED"
        feedback = (
            "Topik skripsi kamu sudah cukup lengkap dan memenuhi struktur dasar. "
            "Silakan ajukan ke calon dosen pembimbing!"
        )
    elif is_borderline or prediction == "REJECTED":
        final_status = "NEEDS_LECTURER_REVIEW"
        feedback = (
            "Proposal berada pada kategori ambang batas / mengandung istilah khusus "
            "(Perlu Tinjauan Dosen). Kamu tetap dapat mengajukannya langsung ke dosen "
            "pembimbing, atau memperjelas rumusan masalah dan metode evaluasi terlebih dahulu."
        )
    else:
        final_status = "REVISION"
        feedback = (
            "Saran perbaikan (Advisory): pastikan latar belakang memuat urgensi masalah, "
            "rumusan masalah spesifik, serta metode dan teknik evaluasi dijelaskan jelas sebelum diajukan."
        )

    return {
        "predicted_status": final_status,
        "predicted_label": LABEL_DESCRIPTIONS.get(final_status, final_status),
        "probabilities": prob_dict,
        "feedback": feedback,
        "is_borderline": bool(is_borderline or prediction == "REJECTED"),
        "is_spam_or_invalid": False,
        "advisory_only": True,
        "model": "Naive Bayes (Multinomial + Advisory Guard)",
        "input_preview": combined[:200] + "..." if len(combined) > 200 else combined,
    }
