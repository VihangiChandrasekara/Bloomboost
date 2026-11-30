"""
==============================================================================
ENVIRONMENTAL-BASED PLANT HEALTH PREDICTION (MULTI-CLASS)
==============================================================================
Models: Tuned Random Forest Classifier (GridSearchCV / RandomizedSearchCV)
Classes: 0: Poor | 1: At Risk / Moderate | 2: Healthy
Features:
  - Plant Species ID (encoded)
  - Temperature (°C)
  - Humidity (%)
  - Soil Moisture (%)
  - Soil pH (based on selected Sri Lanka district)
  - Solar Radiation / Light (W/m²)
Train/Test Split: 80% Training / 20% Testing (Stratified)
Hyperparameter Tuning: RandomizedSearchCV over RF parameter grid with 5-fold CV
Evaluation: Accuracy, Precision, Recall, F1-score, Multi-Class Confusion Matrix, ROC-AUC
==============================================================================
"""

import sys
import os
import json
import warnings
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import seaborn as sns
import joblib

from sklearn.model_selection import train_test_split, StratifiedKFold, RandomizedSearchCV
from sklearn.preprocessing import StandardScaler
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import (
    accuracy_score, precision_score, recall_score, f1_score,
    classification_report, confusion_matrix, roc_auc_score
)

sys.stdout.reconfigure(encoding="utf-8")
warnings.filterwarnings("ignore")

os.makedirs("models", exist_ok=True)
os.makedirs("outputs", exist_ok=True)

# ─────────────────────────────────────────────────────────────────────────────
# 1. PLANT PROFILES & IDEAL PARAMETERS
# ─────────────────────────────────────────────────────────────────────────────
PLANT_PROFILES = {
    "Tomato": {
        "id": 0, "temp": (20.0, 28.0), "humidity": (60.0, 80.0), "moisture": (60.0, 75.0),
        "ph": (6.0, 6.8), "solar_wm2": (400.0, 800.0)
    },
    "Gotukola": {
        "id": 1, "temp": (22.0, 28.0), "humidity": (70.0, 90.0), "moisture": (65.0, 85.0),
        "ph": (5.5, 6.5), "solar_wm2": (250.0, 500.0)
    },
    "Chilli": {
        "id": 2, "temp": (22.0, 32.0), "humidity": (50.0, 75.0), "moisture": (50.0, 70.0),
        "ph": (6.0, 7.0), "solar_wm2": (500.0, 900.0)
    },
    "Bell Pepper": {
        "id": 3, "temp": (20.0, 28.0), "humidity": (60.0, 75.0), "moisture": (60.0, 75.0),
        "ph": (6.0, 6.8), "solar_wm2": (450.0, 800.0)
    },
    "Banana": {
        "id": 4, "temp": (24.0, 30.0), "humidity": (65.0, 85.0), "moisture": (65.0, 80.0),
        "ph": (5.5, 6.5), "solar_wm2": (500.0, 900.0)
    },
    "Jak Fruit": {
        "id": 5, "temp": (22.0, 30.0), "humidity": (70.0, 85.0), "moisture": (55.0, 75.0),
        "ph": (6.0, 7.0), "solar_wm2": (450.0, 850.0)
    },
    "Rose": {
        "id": 6, "temp": (18.0, 28.0), "humidity": (50.0, 70.0), "moisture": (50.0, 70.0),
        "ph": (6.0, 6.5), "solar_wm2": (400.0, 750.0)
    },
    "Jasmine": {
        "id": 7, "temp": (22.0, 32.0), "humidity": (60.0, 80.0), "moisture": (55.0, 75.0),
        "ph": (6.0, 7.0), "solar_wm2": (450.0, 800.0)
    },
    "Papaya": {
        "id": 8, "temp": (24.0, 33.0), "humidity": (60.0, 80.0), "moisture": (60.0, 75.0),
        "ph": (6.0, 6.8), "solar_wm2": (550.0, 950.0)
    },
    "Mango": {
        "id": 9, "temp": (24.0, 35.0), "humidity": (50.0, 75.0), "moisture": (50.0, 70.0),
        "ph": (5.5, 7.5), "solar_wm2": (600.0, 1000.0)
    },
}

with open("models/plant_profiles.json", "w") as f:
    json.dump(PLANT_PROFILES, f, indent=2)

print("=" * 68)
print("  ENVIRONMENTAL-BASED PLANT HEALTH PREDICTION (MULTI-CLASS)")
print("  Classes: 0: Poor | 1: At Risk / Moderate | 2: Healthy")
print("=" * 68)

# ─────────────────────────────────────────────────────────────────────────────
# 2. BALANCED DATASET GENERATION
# ─────────────────────────────────────────────────────────────────────────────
print("\n[1/7] Generating balanced dataset across Sri Lankan agricultural conditions...")
np.random.seed(42)
rows = []

for plant_name, prof in PLANT_PROFILES.items():
    plant_id = prof["id"]
    t_min, t_max = prof["temp"]
    h_min, h_max = prof["humidity"]
    m_min, m_max = prof["moisture"]
    ph_min, ph_max = prof["ph"]
    sol_min, sol_max = prof["solar_wm2"]

    # 1. Generate 100 HEALTHY samples (all parameters inside or very close to ideal)
    for _ in range(100):
        temp = np.random.uniform(t_min + 0.5, t_max - 0.5)
        hum  = np.random.uniform(h_min + 2.0, h_max - 2.0)
        moist= np.random.uniform(m_min + 2.0, m_max - 2.0)
        ph   = np.random.uniform(ph_min + 0.1, ph_max - 0.1)
        solar= np.random.uniform(sol_min + 30.0, sol_max - 30.0)
        score = np.random.uniform(85.0, 98.0)
        rows.append({
            "Plant_Species": plant_name, "Plant_ID": plant_id,
            "Temperature_C": round(temp, 2), "Humidity_%": round(hum, 2),
            "Soil_Moisture_%": round(moist, 2), "Soil_pH": round(ph, 2),
            "Solar_Radiation_Wm2": round(solar, 2), "Health_Score": round(score, 1),
            "Health_Status": 2
        })

    # 2. Generate 100 AT RISK / MODERATE samples (1 to 2 parameters moderately out of range)
    for _ in range(100):
        temp = np.random.uniform(t_min, t_max)
        hum  = np.random.uniform(h_min, h_max)
        moist= np.random.uniform(m_min, m_max)
        ph   = np.random.uniform(ph_min, ph_max)
        solar= np.random.uniform(sol_min, sol_max)

        # Perturb 1-2 random parameters
        perturbed = np.random.choice(["temp", "hum", "moist", "ph", "solar"], size=np.random.randint(1, 3), replace=False)
        if "temp" in perturbed:
            temp = t_max + np.random.uniform(2.0, 5.0) if np.random.rand() > 0.5 else t_min - np.random.uniform(2.0, 4.0)
        if "hum" in perturbed:
            hum = h_max + np.random.uniform(6.0, 14.0) if np.random.rand() > 0.5 else h_min - np.random.uniform(6.0, 14.0)
        if "moist" in perturbed:
            moist = m_min - np.random.uniform(10.0, 18.0) if np.random.rand() > 0.5 else m_max + np.random.uniform(6.0, 14.0)
        if "ph" in perturbed:
            ph = ph_max + np.random.uniform(0.4, 0.9) if np.random.rand() > 0.5 else ph_min - np.random.uniform(0.4, 0.9)
        if "solar" in perturbed:
            solar = sol_max + np.random.uniform(100.0, 250.0) if np.random.rand() > 0.5 else sol_min - np.random.uniform(80.0, 180.0)

        score = np.random.uniform(55.0, 78.0)
        rows.append({
            "Plant_Species": plant_name, "Plant_ID": plant_id,
            "Temperature_C": round(temp, 2), "Humidity_%": round(hum, 2),
            "Soil_Moisture_%": round(moist, 2), "Soil_pH": round(ph, 2),
            "Solar_Radiation_Wm2": round(solar, 2), "Health_Score": round(score, 1),
            "Health_Status": 1
        })

    # 3. Generate 100 POOR samples (multiple severe deviations)
    for _ in range(100):
        temp = np.random.choice([t_max + np.random.uniform(6.0, 12.0), t_min - np.random.uniform(5.0, 9.0)])
        hum  = np.random.choice([h_max + np.random.uniform(15.0, 25.0), h_min - np.random.uniform(18.0, 30.0)])
        moist= np.random.choice([m_min - np.random.uniform(22.0, 38.0), m_max + np.random.uniform(16.0, 25.0)])
        ph   = np.random.choice([ph_max + np.random.uniform(1.2, 2.0), ph_min - np.random.uniform(1.2, 1.8)])
        solar= np.random.choice([sol_max + np.random.uniform(300.0, 500.0), sol_min - np.random.uniform(200.0, 300.0)])

        temp = float(np.clip(temp, 12.0, 42.0))
        hum = float(np.clip(hum, 20.0, 99.0))
        moist = float(np.clip(moist, 5.0, 98.0))
        ph = float(np.clip(ph, 4.0, 8.8))
        solar = float(np.clip(solar, 50.0, 1200.0))

        score = np.random.uniform(15.0, 45.0)
        rows.append({
            "Plant_Species": plant_name, "Plant_ID": plant_id,
            "Temperature_C": round(temp, 2), "Humidity_%": round(hum, 2),
            "Soil_Moisture_%": round(moist, 2), "Soil_pH": round(ph, 2),
            "Solar_Radiation_Wm2": round(solar, 2), "Health_Score": round(score, 1),
            "Health_Status": 0
        })

df = pd.DataFrame(rows)
df.to_csv("plant_moniter_health_data.csv", index=False)
print(f"      Generated {len(df)} samples across {len(PLANT_PROFILES)} plant species.")
vc = df["Health_Status"].value_counts().to_dict()
print(f"      Balanced Distribution: Poor (0): {vc.get(0, 0)}, At Risk (1): {vc.get(1, 0)}, Healthy (2): {vc.get(2, 0)}")

# ─────────────────────────────────────────────────────────────────────────────
# 3. FEATURE PREPARATION & 80/20 SPLIT
# ─────────────────────────────────────────────────────────────────────────────
print("\n[2/7] Splitting 80% train / 20% test (Stratified) and scaling features...")
FEATURES = [
    "Plant_ID",
    "Temperature_C",
    "Humidity_%",
    "Soil_Moisture_%",
    "Soil_pH",
    "Solar_Radiation_Wm2"
]
X = df[FEATURES].values
y = df["Health_Status"].values

X_train, X_test, y_train, y_test = train_test_split(
    X, y, test_size=0.20, random_state=42, stratify=y
)
print(f"      Train samples: {len(X_train)} (80%) | Test samples: {len(X_test)} (20%)")

scaler = StandardScaler()
X_train_sc = scaler.fit_transform(X_train)
X_test_sc  = scaler.transform(X_test)
joblib.dump(scaler, "models/environmental_health_scaler.pkl")
joblib.dump(scaler, "models/m1_scaler.pkl")
print("      Saved Scaler -> models/environmental_health_scaler.pkl")

# ─────────────────────────────────────────────────────────────────────────────
# 4. HYPERPARAMETER TUNING (RandomizedSearchCV with Cross-Validation)
# ─────────────────────────────────────────────────────────────────────────────
print("\n[3/7] Hyperparameter Tuning with 5-Fold Stratified Cross-Validation...")
print("      Searching over n_estimators, max_depth, min_samples_split, min_samples_leaf, max_features...")

param_dist = {
    "n_estimators": [100, 150, 200, 250, 300],
    "max_depth": [None, 12, 18, 25],
    "min_samples_split": [2, 4, 8],
    "min_samples_leaf": [1, 2, 4],
    "max_features": ["sqrt", "log2", None]
}

cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
rf_base = RandomForestClassifier(random_state=42, n_jobs=-1)

search = RandomizedSearchCV(
    estimator=rf_base,
    param_distributions=param_dist,
    n_iter=25,
    cv=cv,
    scoring="f1_macro",
    random_state=42,
    n_jobs=-1,
    verbose=1
)
search.fit(X_train_sc, y_train)

print(f"\n      Best Hyperparameters found:")
for k, v in search.best_params_.items():
    print(f"        • {k}: {v}")
print(f"      Best 5-Fold CV F1-Score (Macro): {search.best_score_:.4f}")

best_rf = search.best_estimator_

# ─────────────────────────────────────────────────────────────────────────────
# 5. MODEL EVALUATION ON 20% TEST SET
# ─────────────────────────────────────────────────────────────────────────────
print("\n[4/7] Evaluating tuned Random Forest on hold-out 20% test set...")
y_pred = best_rf.predict(X_test_sc)
y_prob = best_rf.predict_proba(X_test_sc)

acc = accuracy_score(y_test, y_pred)
prec_macro = precision_score(y_test, y_pred, average="macro")
rec_macro = recall_score(y_test, y_pred, average="macro")
f1_macro = f1_score(y_test, y_pred, average="macro")

try:
    auc_ovr = roc_auc_score(y_test, y_prob, multi_class="ovr", average="macro")
except Exception:
    auc_ovr = 0.0

print("\n" + "=" * 60)
print("  MODEL EVALUATION RESULTS (20% Holdout Test Set)")
print("=" * 60)
print(f"  Accuracy        : {acc * 100:.2f}%")
print(f"  Precision (Macro): {prec_macro * 100:.2f}%")
print(f"  Recall (Macro)   : {rec_macro * 100:.2f}%")
print(f"  F1-Score (Macro) : {f1_macro * 100:.2f}%")
if auc_ovr > 0:
    print(f"  ROC-AUC (OVR)    : {auc_ovr:.4f}")
print("=" * 60)

class_names = ["Poor (0)", "At Risk (1)", "Healthy (2)"]
print("\nClassification Report:")
print(classification_report(y_test, y_pred, target_names=class_names, digits=4))

# ─────────────────────────────────────────────────────────────────────────────
# 6. VISUALISATION CHARTS
# ─────────────────────────────────────────────────────────────────────────────
print("[5/7] Generating evaluation charts...")

# Confusion Matrix
cm = confusion_matrix(y_test, y_pred)
fig, ax = plt.subplots(figsize=(7, 6))
sns.heatmap(cm, annot=True, fmt="d", cmap="Greens", ax=ax,
            xticklabels=["Poor", "At Risk", "Healthy"],
            yticklabels=["Poor", "At Risk", "Healthy"],
            linewidths=1.2, linecolor="white")
ax.set_title(f"Environmental Health - Confusion Matrix\nAccuracy: {acc*100:.2f}% | F1: {f1_macro*100:.2f}%",
             fontsize=12, fontweight="bold", pad=12)
ax.set_xlabel("Predicted Label", fontweight="bold")
ax.set_ylabel("Actual Ground Truth", fontweight="bold")
plt.tight_layout()
plt.savefig("outputs/env_confusion_matrix.png", dpi=150)
print("      Saved -> outputs/env_confusion_matrix.png")
plt.close()

# Feature Importance
fig, ax = plt.subplots(figsize=(8, 5))
importances = best_rf.feature_importances_
sorted_idx = np.argsort(importances)[::-1]
labels = [FEATURES[i].replace("_", " ") for i in sorted_idx]

bars = ax.bar(range(len(FEATURES)), importances[sorted_idx],
              color="#2d6a4f", edgecolor="white", alpha=0.88)
ax.set_xticks(range(len(FEATURES)))
ax.set_xticklabels(labels, rotation=25, ha="right", fontsize=10)
ax.set_title("Environmental Health - Feature Importance (Tuned Random Forest)", fontweight="bold")
ax.set_ylabel("Importance Score")
for bar, imp in zip(bars, importances[sorted_idx]):
    ax.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 0.005,
            f"{imp:.3f}", ha="center", fontsize=9, fontweight="bold")
plt.tight_layout()
plt.savefig("outputs/env_feature_importance.png", dpi=150)
print("      Saved -> outputs/env_feature_importance.png")
plt.close()

# ─────────────────────────────────────────────────────────────────────────────
# 7. SAVE MODEL FILES
# ─────────────────────────────────────────────────────────────────────────────
print("\n[6/7] Saving tuned model files...")
joblib.dump(best_rf, "models/environmental_health_rf.pkl")
joblib.dump(best_rf, "models/m1_best_model.pkl")  # Backward compatibility
print("      Saved -> models/environmental_health_rf.pkl")
print("      Saved -> models/m1_best_model.pkl")

# ─────────────────────────────────────────────────────────────────────────────
# 8. PREDICTION & REASONING PIPELINE DEMO
# ─────────────────────────────────────────────────────────────────────────────
print("\n[7/7] Demonstrating Prediction with Reasoning & Actionable Advice...")

def predict_environmental_health(plant_name, temp, hum, moist, ph, solar):
    if plant_name not in PLANT_PROFILES:
        return {"error": "Unknown plant species"}

    prof = PLANT_PROFILES[plant_name]
    plant_id = prof["id"]

    sample = [[plant_id, temp, hum, moist, ph, solar]]
    scaled = scaler.transform(sample)
    pred_class = int(best_rf.predict(scaled)[0])
    probs = best_rf.predict_proba(scaled)[0]
    conf = float(probs[pred_class] * 100)

    status_map = {0: "POOR", 1: "AT RISK / MODERATE", 2: "HEALTHY"}
    status_label = status_map[pred_class]

    # Diagnose reasons & problem parameters
    checks = []
    issues = []
    actions = []

    # Temp check
    if prof["temp"][0] <= temp <= prof["temp"][1]:
        checks.append(("✓ Temperature is suitable", f"{temp}°C (Ideal: {prof['temp'][0]}–{prof['temp'][1]}°C)"))
    else:
        issue = f"Temperature is {'high' if temp > prof['temp'][1] else 'low'} ({temp}°C vs ideal {prof['temp'][0]}–{prof['temp'][1]}°C)"
        checks.append(("⚠ Temperature out of range", issue))
        issues.append(issue)
        actions.append("Provide shade during peak sun" if temp > prof["temp"][1] else "Move to a warmer or sheltered spot")

    # Humidity check
    if prof["humidity"][0] <= hum <= prof["humidity"][1]:
        checks.append(("✓ Humidity is suitable", f"{hum}% (Ideal: {prof['humidity'][0]}–{prof['humidity'][1]}%)"))
    else:
        issue = f"Humidity is {'high' if hum > prof['humidity'][1] else 'low'} ({hum}% vs ideal {prof['humidity'][0]}–{prof['humidity'][1]}%)"
        checks.append(("⚠ Humidity out of range", issue))
        issues.append(issue)
        actions.append("Improve ventilation to prevent fungal infection" if hum > prof["humidity"][1] else "Mist foliage lightly to increase humidity")

    # Moisture check
    if prof["moisture"][0] <= moist <= prof["moisture"][1]:
        checks.append(("✓ Soil moisture is suitable", f"{moist}% (Ideal: {prof['moisture'][0]}–{prof['moisture'][1]}%)"))
    else:
        issue = f"Soil moisture is {'below preferred range' if moist < prof['moisture'][0] else 'waterlogged'} ({moist}% vs ideal {prof['moisture'][0]}–{prof['moisture'][1]}%)"
        checks.append(("⚠ Soil moisture issue", issue))
        issues.append(issue)
        actions.append("Water the plant and monitor soil moisture again" if moist < prof["moisture"][0] else "Allow soil to drain and withhold watering for 1–2 days")

    # pH check
    if prof["ph"][0] <= ph <= prof["ph"][1]:
        checks.append(("✓ Soil pH is within configured range", f"pH {ph} (Ideal: {prof['ph'][0]}–{prof['ph'][1]})"))
    else:
        issue = f"Soil pH is {'acidic' if ph < prof['ph'][0] else 'alkaline'} (pH {ph} vs ideal {prof['ph'][0]}–{prof['ph'][1]})"
        checks.append(("⚠ Soil pH deviation", issue))
        issues.append(issue)
        actions.append("Apply agricultural lime or dolomite to raise soil pH" if ph < prof["ph"][0] else "Add compost / sulfur to lower soil pH")

    # Light check
    if prof["solar_wm2"][0] <= solar <= prof["solar_wm2"][1]:
        checks.append(("✓ Estimated light is suitable", f"{solar} W/m² (Ideal: {prof['solar_wm2'][0]}–{prof['solar_wm2'][1]} W/m²)"))
    else:
        issue = f"Solar radiation is {'excessive' if solar > prof['solar_wm2'][1] else 'insufficient'} ({solar} W/m² vs ideal {prof['solar_wm2'][0]}–{prof['solar_wm2'][1]} W/m²)"
        checks.append(("⚠ Solar radiation deviation", issue))
        issues.append(issue)
        actions.append("Use 30–50% shade netting" if solar > prof["solar_wm2"][1] else "Relocate to an area receiving direct morning sun")

    return {
        "plant": plant_name,
        "status": status_label,
        "status_code": pred_class,
        "confidence": round(conf, 1),
        "overall_condition": "GOOD" if pred_class == 2 else ("MODERATE" if pred_class == 1 else "POOR"),
        "checks": checks,
        "issues": issues,
        "recommended_actions": actions if actions else ["Maintain current care routine."]
    }

# Run demo
demo_res = predict_environmental_health("Tomato", temp=28.0, hum=72.0, moist=65.0, ph=6.2, solar=650.0)
print(f"\nDemo Test: Tomato in Colombo")
print(f"Status: {demo_res['status']} ({demo_res['confidence']}% confidence)")
print("Why:")
for check, desc in demo_res["checks"]:
    print(f"  {check}: {desc}")
print(f"Overall condition: {demo_res['overall_condition']}")

print("\n" + "=" * 68)
print("  ENVIRONMENTAL HEALTH MODEL TRAINING COMPLETED SUCCESSFULLY!")
print("=" * 68)
