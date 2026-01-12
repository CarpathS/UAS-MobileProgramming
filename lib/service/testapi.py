from __future__ import annotations

import os
from typing import List, Dict, Any, Optional, Literal
from dataclasses import dataclass

import numpy as np
import pandas as pd
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
from dateutil import tz
from datetime import datetime

import xgboost as xgb
from sklearn.model_selection import train_test_split
from sklearn.metrics import accuracy_score

MODEL_PATH = "sleep_xgb.json"
LABELS = ["baik", "insomnia", "sleep_apnea"] 

class SleepLog(BaseModel):
    start: str
    end: str
    wakeTime: Optional[str] = None
    durationMinutes: Optional[int] = None


class SleepProfileRequest(BaseModel):
    userId: str
    timezone: str = "Asia/Jakarta"
    logs: List[SleepLog]


class SleepProfileResult(BaseModel):
    label: str
    icon: str
    title: str
    subtitle: str
    description: str
    riskText: Optional[str] = None
    recommendations: List[str]
    confidence: float


class SleepProfileResponse(BaseModel):
    status: Literal["ok"]
    profile: SleepProfileResult



def _parse_dt(dt_str: str, tz_name: str) -> datetime:
    """Parse ISO string and attach tz if missing."""
    local_tz = tz.gettz(tz_name)
    try:
        dt = datetime.fromisoformat(dt_str)
    except ValueError:
    
        dt = datetime.strptime(dt_str, "%Y-%m-%dT%H:%M:%S")

    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=local_tz)
    return dt.astimezone(local_tz)


def _minutes_between(a: datetime, b: datetime) -> int:
    return int((b - a).total_seconds() // 60)


def logs_to_features(logs: List[SleepLog], tz_name: str) -> np.ndarray:
    """
    Convert raw logs -> 1D feature vector.
    Features are intentionally simple so you can extend later.
    """
    if len(logs) < 3:
        raise HTTPException(status_code=400, detail="Butuh minimal 3 log tidur untuk analisis (contoh).")

    starts = []
    ends = []
    durations = []
    bed_minutes = []  
    wake_minutes = [] 

    for lg in logs:
        s = _parse_dt(lg.start, tz_name)
        e = _parse_dt(lg.end, tz_name)

        dur = lg.durationMinutes
        if dur is None:
            dur = _minutes_between(s, e)
        dur = max(0, int(dur))

        starts.append(s)
        ends.append(e)
        durations.append(dur)

        bed_minutes.append(s.hour * 60 + s.minute)
        wake_minutes.append(e.hour * 60 + e.minute)

    durations = np.array(durations, dtype=np.float32)
    bed_minutes = np.array(bed_minutes, dtype=np.float32)
    wake_minutes = np.array(wake_minutes, dtype=np.float32)

    dur_mean = float(np.mean(durations))
    dur_std = float(np.std(durations))
    dur_min = float(np.min(durations))
    dur_max = float(np.max(durations))

    bed_mean = float(np.mean(bed_minutes))
    bed_std = float(np.std(bed_minutes))

    wake_mean = float(np.mean(wake_minutes))
    wake_std = float(np.std(wake_minutes))

    debt_mean = float(np.mean(np.abs(durations - 480.0)))

    wk = np.array([dt.weekday() for dt in starts], dtype=np.int32) 
    is_weekend = (wk >= 5).astype(np.float32)
    if np.any(is_weekend == 1):
        dur_weekend = float(np.mean(durations[is_weekend == 1]))
    else:
        dur_weekend = dur_mean
    if np.any(is_weekend == 0):
        dur_weekday = float(np.mean(durations[is_weekend == 0]))
    else:
        dur_weekday = dur_mean
    weekend_delta = float(abs(dur_weekend - dur_weekday))

    feats = np.array([
        dur_mean,
        dur_std,
        dur_min,
        dur_max,
        debt_mean,
        bed_mean,
        bed_std,
        wake_mean,
        wake_std,
        weekend_delta,
        float(len(logs)),
    ], dtype=np.float32)

    return feats


def _train_dummy_model(save_path: str) -> xgb.XGBClassifier:
    """
    Train a dummy model using synthetic data.
    Replace this later with real labeled dataset.
    """
    rng = np.random.default_rng(42)
    n = 2000

    X = np.zeros((n, 11), dtype=np.float32)

    X[:, 0] = rng.normal(450, 60, n)
    X[:, 1] = rng.normal(40, 20, n).clip(5, 200)
    X[:, 2] = (X[:, 0] - rng.normal(80, 30, n)).clip(60, 800) 
    X[:, 3] = (X[:, 0] + rng.normal(80, 30, n)).clip(60, 900)
    X[:, 4] = np.abs(X[:, 0] - 480) + rng.normal(10, 10, n).clip(0, 200) 

    X[:, 5] = rng.normal(1380, 90, n).clip(0, 1439) 
    X[:, 6] = rng.normal(60, 30, n).clip(5, 300) 

    X[:, 7] = rng.normal(390, 60, n).clip(0, 1439)
    X[:, 8] = rng.normal(50, 25, n).clip(5, 300)

    X[:, 9] = rng.normal(30, 20, n).clip(0, 300)
    X[:, 10] = rng.integers(7, 60, n).astype(np.float32) 

    y = np.zeros(n, dtype=np.int32)

    insomnia_mask = (X[:, 0] < 380) | ((X[:, 4] > 120) & (X[:, 6] > 120))
    apnea_mask = (X[:, 1] > 110) | ((X[:, 2] < 200) & (X[:, 3] > 700))

    y[insomnia_mask] = 1
    y[apnea_mask] = 2

    X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42, stratify=y)

    model = xgb.XGBClassifier(
        n_estimators=250,
        max_depth=4,
        learning_rate=0.08,
        subsample=0.9,
        colsample_bytree=0.9,
        reg_lambda=1.0,
        objective="multi:softprob",
        num_class=len(LABELS),
        eval_metric="mlogloss",
        random_state=42,
    )
    model.fit(X_train, y_train)

    preds = np.argmax(model.predict_proba(X_test), axis=1)
    acc = accuracy_score(y_test, preds)
    print(f"[dummy-train] accuracy={acc:.3f}")

    model.save_model(save_path)
    return model


def load_or_train_model() -> xgb.XGBClassifier:
    model = xgb.XGBClassifier()
    if os.path.exists(MODEL_PATH):
        model.load_model(MODEL_PATH)
        return model
    return _train_dummy_model(MODEL_PATH)


MODEL = load_or_train_model()


def label_to_profile(label: str, confidence: float) -> SleepProfileResult:
    if label == "baik":
        return SleepProfileResult(
            label="baik",
            icon="good",
            title="Tidur kamu bagus",
            subtitle="Selamat, kamu memiliki profil tidur yang baik!",
            description="Kamu dapat tidur dengan nyenyak dan tanpa atau dengan sedikit gangguan.",
            riskText="""
                        Durasi tidur kamu memadai dan berkualitas. Profil tidur baik mengindikasikan kesehatan fisik dan mental yang stabil. /n
                        Pertahankan kebiasaan tidur yang sehat untuk menjaga kualitas tidur kamu.  
                    """,
            recommendations=[
                "Pertahankan jam tidur dan jam bangun yang konsisten",
                "Batasi kafein 6–8 jam sebelum tidur",
                "Jaga suhu kamar tetap nyaman",
                "Kurangi layar 30 menit sebelum tidur",
            ],
            confidence=confidence,
        )

    if label == "insomnia":
        return SleepProfileResult(
            label="insomnia",
            icon="insomnia",
            title="Ada indikasi pola insomnia",
            subtitle="Durasi/ritme tidur kurang stabil",
            description="Data menunjukkan jadwal tidur kurang konsisten.",
            riskText="Jika berlanjut, pertimbangkan konsultasi tenaga kesehatan.",
            recommendations=[
                "Tidur dan bangun di jam yang sama",
                "Batasi tidur siang",
                "Relaksasi sebelum tidur",
                "Hindari kafein malam hari",
            ],
            confidence=confidence,
        )

    return SleepProfileResult(
        label="sleep_apnea",
        icon="sleep_apnea",
        title="Ada indikasi risiko sleep apnea",
        subtitle="Kamu berpotensi memiliki gangguan: Sleep apnea.",
        description="Sleep apnea merupakan salah satu kondisi serius terhadap masalah tidur.",
        riskText="Segera konsultasikan dengan dokter atau ahli tidur agar kamu mendapatkan bantuan profesional.",
        recommendations=[
            "Coba tidur miring",
            "Hindari alkohol sebelum tidur",
            "Jaga berat badan ideal",
            "Pertimbangkan pemeriksaan tidur",
        ],
        confidence=confidence,
    )


app = FastAPI(title="Sleepy Pandas Backend", version="1.0")


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/sleep/profile", response_model=SleepProfileResponse)
def sleep_profile(req: SleepProfileRequest):
    if not req.logs:
        raise HTTPException(status_code=400, detail="logs kosong")

    feats = logs_to_features(req.logs, req.timezone)
    X = feats.reshape(1, -1)

    proba = MODEL.predict_proba(X)[0]
    cls = int(np.argmax(proba))
    label = LABELS[cls]
    confidence = float(proba[cls])

    profile = label_to_profile(label, confidence=confidence)

    return {"status": "ok", "profile": profile}
