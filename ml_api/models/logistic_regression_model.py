"""
Logistic Regression Model — Prediksi Kelulusan Tepat Waktu

Mengklasifikasikan apakah mahasiswa akan menyelesaikan skripsi
tepat waktu (on_time=1) atau terlambat (on_time=0).
"""

import os
import joblib
import pandas as pd
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import train_test_split
from sklearn.metrics import (
    accuracy_score,
    precision_score,
    recall_score,
    f1_score,
    confusion_matrix,
)
from sklearn.preprocessing import StandardScaler

MODEL_DIR = os.path.join(os.path.dirname(__file__), "..", "saved_models")
MODEL_PATH = os.path.join(MODEL_DIR, "logistic_regression.joblib")
SCALER_PATH = os.path.join(MODEL_DIR, "logr_scaler.joblib")

FEATURE_COLUMNS = [
    "current_stage_order",
    "overall_progress_percentage",
    "days_since_start",
    "consultation_frequency",
    "revision_count",
    "stage_completion_rate",
    "avg_lecturer_turnaround_days",
]
TARGET_COLUMN = "on_time"


def train(data_path: str) -> dict:
    """Train Logistic Regression with balanced class weights and late-risk recall metrics."""
    os.makedirs(MODEL_DIR, exist_ok=True)

    df = pd.read_csv(data_path)
    if "avg_lecturer_turnaround_days" not in df.columns:
        df["avg_lecturer_turnaround_days"] = 5.0

    X = df[FEATURE_COLUMNS]
    y = df[TARGET_COLUMN]

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )

    scaler = StandardScaler()
    X_train_scaled = scaler.fit_transform(X_train)
    X_test_scaled = scaler.transform(X_test)

    # class_weight="balanced" mencegah bias terhadap kelas mayoritas (Low Risk / On-Time)
    model = LogisticRegression(
        random_state=42,
        max_iter=1000,
        class_weight="balanced",
    )
    model.fit(X_train_scaled, y_train)

    y_pred = model.predict(X_test_scaled)

    cm = confusion_matrix(y_test, y_pred, labels=[0, 1])
    metrics = {
        "accuracy": round(float(accuracy_score(y_test, y_pred)), 4),
        "precision": round(float(precision_score(y_test, y_pred, zero_division=0)), 4),
        "recall": round(float(recall_score(y_test, y_pred, zero_division=0)), 4),
        "f1_score": round(float(f1_score(y_test, y_pred, zero_division=0)), 4),
        "late_recall": round(
            float(recall_score(y_test, y_pred, pos_label=0, zero_division=0)), 4
        ),
        "late_precision": round(
            float(precision_score(y_test, y_pred, pos_label=0, zero_division=0)), 4
        ),
        "late_f1_score": round(
            float(f1_score(y_test, y_pred, pos_label=0, zero_division=0)), 4
        ),
        "class_weight": "balanced",
        "class_distribution": {
            "on_time": int((y == 1).sum()),
            "late": int((y == 0).sum()),
        },
        "confusion_matrix": cm.tolist(),
        "confusion_matrix_detail": {
            "true_late": int(cm[0][0]),
            "missed_late": int(cm[0][1]),
            "false_alarm_late": int(cm[1][0]),
            "true_on_time": int(cm[1][1]),
        },
        "coefficients": {
            col: round(float(coef), 4)
            for col, coef in zip(FEATURE_COLUMNS, model.coef_[0])
        },
    }

    joblib.dump(model, MODEL_PATH)
    joblib.dump(scaler, SCALER_PATH)

    print(f"🎯 Logistic Regression trained → Accuracy = {metrics['accuracy']}")
    print(
        f"   On-Time Recall = {metrics['recall']}, Late-Risk Recall = {metrics['late_recall']}, F1 = {metrics['f1_score']}"
    )
    return metrics


def predict(features: dict) -> dict:
    """
    Predict if student will complete thesis on time.
    
    Args:
        features: dict with keys matching FEATURE_COLUMNS
    Returns:
        dict with prediction, probability, and risk level
    """
    model = joblib.load(MODEL_PATH)
    scaler = joblib.load(SCALER_PATH)

    normalized = dict(features)
    normalized.setdefault("avg_lecturer_turnaround_days", 5.0)

    X = pd.DataFrame(
        [[normalized[col] for col in FEATURE_COLUMNS]],
        columns=pd.Index(FEATURE_COLUMNS),
    )
    X_scaled = scaler.transform(X)
    prediction = model.predict(X_scaled)[0]
    probabilities = model.predict_proba(X_scaled)[0]

    prob_on_time = round(float(probabilities[1]), 4)
    prob_late = round(float(probabilities[0]), 4)

    # Risk level classification
    if prob_late >= 0.7:
        risk_level = "HIGH"
        risk_label = "Risiko Tinggi Terlambat"
    elif prob_late >= 0.4:
        risk_level = "MEDIUM"
        risk_label = "Risiko Sedang"
    else:
        risk_level = "LOW"
        risk_label = "Risiko Rendah"

    return {
        "prediction": "TEPAT_WAKTU" if prediction == 1 else "TERLAMBAT",
        "probability_on_time": prob_on_time,
        "probability_late": prob_late,
        "risk_level": risk_level,
        "risk_label": risk_label,
        "model": "Logistic Regression",
        "features_used": FEATURE_COLUMNS,
        "input_values": features,
    }
