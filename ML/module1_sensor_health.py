"""
========================================================
MODULE 1 - SENSOR-BASED PLANT HEALTH PREDICTION
3 Models: Random Forest | Hist Gradient Boosting | Gradient Boosting
80% Training  |  20% Testing  |  SMOTE Balanced
HYPERPARAMETER TUNING: GridSearchCV on Random Forest (best model)
Dataset: plant_moniter_health_data.csv
Features: Temperature_C, Humidity_%, Soil_Moisture_%, Soil_pH, Solar_Radiation_Wm2
========================================================
WHY THESE CHANGES:
- Removed Nutrient_Level: cannot be measured cheaply by IoT sensors
- Replaced Light_Intensity_lux with Solar_Radiation_Wm2: Open-Meteo API provides
  direct solar radiation (W/m²) — more reliable and accurate than a local lux sensor
- GridSearchCV: systematically searches the hyperparameter space to find the
  configuration that maximises AUC on cross-validated folds
Run: py module1_sensor_health.py
"""

import sys
import os
import warnings

# Reconfigure stdout to UTF-8 to prevent Windows console crashes
sys.stdout.reconfigure(encoding="utf-8")
# Suppress non-critical warnings
warnings.filterwarnings("ignore")

import pandas as pd
import numpy as np
import matplotlib
matplotlib.use("Agg")   # Non-interactive backend — save to disk without GUI popups
import matplotlib.pyplot as plt
import seaborn as sns
import joblib

from sklearn.model_selection import train_test_split, GridSearchCV, StratifiedKFold
from sklearn.preprocessing import StandardScaler
from sklearn.ensemble import (
    RandomForestClassifier,
    GradientBoostingClassifier,
    HistGradientBoostingClassifier,
)
from sklearn.metrics import (
    accuracy_score,
    classification_report,
    confusion_matrix,
    roc_auc_score,
    roc_curve,
)

os.makedirs("models",  exist_ok=True)
os.makedirs("outputs", exist_ok=True)

print("=" * 60)
print("  MODULE 1 - SENSOR-BASED PLANT HEALTH PREDICTION")
print("  NEW FEATURES: Removed Nutrient_Level, Added Solar_Radiation_Wm2")
print("=" * 60)

# ------------------------------------------------------------------------------
# STEP 1: LOAD AND INSPECT DATASET
# WHY: Verify the new 5-feature columns loaded correctly
# ------------------------------------------------------------------------------
print("\n[1/7] Loading dataset...")
df = pd.read_csv("plant_moniter_health_data.csv")
print(f"      Loaded {len(df)} rows x {len(df.columns)} columns")
print(f"      Columns: {list(df.columns)}")

vc = df["Health_Status"].value_counts()
print(f"\n      Class distribution:")
print(f"        Healthy   (1): {vc.get(1, 0)} plants")
print(f"        Unhealthy (0): {vc.get(0, 0)} plants")

# ------------------------------------------------------------------------------
# STEP 2: PREPARE FEATURES & SPLIT DATA 80/20
# WHY: 5 features — Nutrient_Level dropped, Solar_Radiation_Wm2 added.
#      Solar radiation from Open-Meteo API is more reliably measurable than a lux sensor.
# ------------------------------------------------------------------------------
print("\n[2/7] Preparing data and splitting 80/20...")

# New 5-feature set
FEATURES = [
    "Temperature_C",
    "Humidity_%",
    "Soil_Moisture_%",
    "Soil_pH",
    "Solar_Radiation_Wm2"
]

X = df[FEATURES].values
y = df["Health_Status"].values

# Stratified 80/20 split preserves class ratio in both portions
X_train, X_test, y_train, y_test = train_test_split(
    X, y, test_size=0.20, random_state=42, stratify=y
)

print(f"      TRAIN SET : {len(X_train)} samples  ({len(X_train)/len(X)*100:.0f}%)")
print(f"      TEST  SET : {len(X_test)}  samples  ({len(X_test)/len(X)*100:.0f}%)")

# Standard scaling: normalise to zero mean, unit variance
# WHY: Gradient Boosting and ensemble models benefit from normalised inputs
scaler = StandardScaler()
X_train_sc = scaler.fit_transform(X_train)   # Fit ONLY on training data to avoid leakage
X_test_sc  = scaler.transform(X_test)

# Save scaler so it can be loaded at inference time
joblib.dump(scaler, "models/m1_scaler.pkl")
print("      Scaler saved -> models/m1_scaler.pkl")

# SMOTE: Synthetic Minority Over-sampling to balance the 94/6 class split
# WHY: With ~944 healthy and ~57 unhealthy, models would simply predict all healthy.
#      SMOTE generates synthetic unhealthy samples to achieve 50/50 balance on training set.
print("      Applying SMOTE to training set...")
from imblearn.over_sampling import SMOTE
smote = SMOTE(random_state=42)
X_train_res, y_train_res = smote.fit_resample(X_train_sc, y_train)
print(f"      Resampled training set shape: {X_train_res.shape} (originally {X_train_sc.shape})")

# ------------------------------------------------------------------------------
# STEP 3: TRAIN THE 3 CLASSIFIERS
# WHY: Three different algorithms capture different aspects of the data.
# ------------------------------------------------------------------------------
print("\n[3/7] Training 3 models...")
results = {}

# Model 1A: Random Forest
# WHY: Ensemble of independent decision trees — robust to noise, handles nonlinear boundaries
print("      -> Model 1A: Random Forest  (please wait...)")
rf = RandomForestClassifier(
    n_estimators=200,
    max_depth=None,
    class_weight="balanced",
    random_state=42,
    n_jobs=-1
)
rf.fit(X_train_res, y_train_res)
rf_pred = rf.predict(X_test_sc)
rf_prob = rf.predict_proba(X_test_sc)
results["Random Forest"] = {
    "model": rf, "pred": rf_pred, "prob": rf_prob,
    "acc": accuracy_score(y_test, rf_pred),
    "auc": roc_auc_score(y_test, rf_prob, multi_class='ovr')
}
print(f"         Accuracy : {results['Random Forest']['acc']*100:.2f}%")
print(f"         AUC-ROC  : {results['Random Forest']['auc']:.4f}")

# Model 1B: Hist Gradient Boosting
# WHY: Scikit-learn's fast XGBoost alternative — handles large datasets efficiently
print("      -> Model 1B: Hist Gradient Boosting  (please wait...)")
hgb_model = HistGradientBoostingClassifier(
    max_iter=300,
    max_depth=6,
    learning_rate=0.05,
    random_state=42
)
hgb_model.fit(X_train_res, y_train_res)
hgb_pred = hgb_model.predict(X_test_sc)
hgb_prob = hgb_model.predict_proba(X_test_sc)
results["Hist Gradient Boosting"] = {
    "model": hgb_model, "pred": hgb_pred, "prob": hgb_prob,
    "acc": accuracy_score(y_test, hgb_pred),
    "auc": roc_auc_score(y_test, hgb_prob, multi_class='ovr')
}
print(f"         Accuracy : {results['Hist Gradient Boosting']['acc']*100:.2f}%")
print(f"         AUC-ROC  : {results['Hist Gradient Boosting']['auc']:.4f}")

# Model 1C: Gradient Boosting
# WHY: Sequential boosting corrects previous errors iteratively — strong for tabular data
print("      -> Model 1C: Gradient Boosting  (please wait...)")
gb = GradientBoostingClassifier(
    n_estimators=200,
    max_depth=4,
    learning_rate=0.05,
    subsample=0.8,
    random_state=42
)
gb.fit(X_train_res, y_train_res)
gb_pred = gb.predict(X_test_sc)
gb_prob = gb.predict_proba(X_test_sc)
results["Gradient Boosting"] = {
    "model": gb, "pred": gb_pred, "prob": gb_prob,
    "acc": accuracy_score(y_test, gb_pred),
    "auc": roc_auc_score(y_test, gb_prob, multi_class='ovr')
}
print(f"         Accuracy : {results['Gradient Boosting']['acc']*100:.2f}%")
print(f"         AUC-ROC  : {results['Gradient Boosting']['auc']:.4f}")

# ------------------------------------------------------------------------------
# STEP 4: HYPERPARAMETER TUNING — GridSearchCV on Random Forest
# WHY: Hand-picked hyperparameters are rarely optimal. GridSearchCV systematically
#      evaluates every combination in the search grid using 5-fold cross-validation,
#      selecting the configuration that maximises AUC on unseen folds.
#      This prevents overfitting to validation data.
# ------------------------------------------------------------------------------
print("\n[4/7] Hyperparameter tuning (GridSearchCV on Random Forest)...")
print("      This searches over n_estimators, max_depth, and min_samples_split")
print("      using 5-fold stratified cross-validation, optimising AUC-ROC.")

param_grid = {
    "n_estimators": [100, 200, 300],       # More trees = more stable, but slower
    "max_depth":    [None, 10, 20],         # None=full depth, 10/20=regularisation
    "min_samples_split": [2, 5, 10],       # Higher = more pruning = less overfitting
}

cv_strategy = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
grid_search = GridSearchCV(
    RandomForestClassifier(class_weight="balanced", random_state=42, n_jobs=-1),
    param_grid,
    cv=cv_strategy,
    scoring="roc_auc_ovr",      # Optimise for multi-class AUC
    n_jobs=-1,
    verbose=1,
    refit=True                  # Re-train on full training set with best params
)
grid_search.fit(X_train_res, y_train_res)

print(f"\n      Best params found : {grid_search.best_params_}")
print(f"      Best CV AUC-ROC  : {grid_search.best_score_:.4f}")

# Evaluate the tuned model on the hold-out test set
tuned_rf      = grid_search.best_estimator_
tuned_pred    = tuned_rf.predict(X_test_sc)
tuned_prob    = tuned_rf.predict_proba(X_test_sc)
tuned_acc     = accuracy_score(y_test, tuned_pred)
tuned_auc     = roc_auc_score(y_test, tuned_prob, multi_class='ovr')
results["RF (Tuned)"] = {
    "model": tuned_rf, "pred": tuned_pred, "prob": tuned_prob,
    "acc": tuned_acc, "auc": tuned_auc
}
print(f"\n      Tuned RF Test Accuracy : {tuned_acc*100:.2f}%")
print(f"      Tuned RF Test AUC-ROC  : {tuned_auc:.4f}")

# ------------------------------------------------------------------------------
# STEP 5: EVALUATE & SUMMARIZE
# ------------------------------------------------------------------------------
print("\n[5/7] Evaluating on 20% test set...")
print()
print("=" * 60)
print("  ACCURACY SUMMARY")
print("=" * 60)
for name, r in results.items():
    bar = "#" * int(r["acc"] * 30)
    print(f"  {name:<26}  {r['acc']*100:5.2f}%  {bar}")

for name, r in results.items():
    print(f"\n{'-'*60}")
    print(f"  {name.upper()} - Detailed Report")
    print(f"{'-'*60}")
    print(classification_report(y_test, r["pred"],
                                target_names=["Poor (0)", "At Risk (1)", "Healthy (2)"]))

# ------------------------------------------------------------------------------
# STEP 6: SAVE CHARTS
# ------------------------------------------------------------------------------
print("[6/7] Saving evaluation charts...")

# Confusion matrices
fig, axes = plt.subplots(1, len(results), figsize=(6*len(results), 5))
if len(results) == 1: axes = [axes]
for idx, (name, r) in enumerate(results.items()):
    cm = confusion_matrix(y_test, r["pred"])
    sns.heatmap(cm, annot=True, fmt="d", cmap="Greens",
                ax=axes[idx], linewidths=1,
                xticklabels=["Poor", "At Risk", "Healthy"],
                yticklabels=["Poor", "At Risk", "Healthy"])
    axes[idx].set_title(f"{name}\nAcc={r['acc']*100:.1f}%  AUC={r['auc']:.3f}",
                        fontsize=9, fontweight="bold")
    axes[idx].set_xlabel("Predicted")
    axes[idx].set_ylabel("Actual")
plt.suptitle("Module 1 - Confusion Matrices (20% Test Set)", fontsize=13, fontweight="bold")
plt.tight_layout()
plt.savefig("outputs/m1_confusion_matrices.png", dpi=150, bbox_inches="tight")
print("      Saved -> outputs/m1_confusion_matrices.png")
plt.close()

# Feature importance (Tuned RF)
fig, ax = plt.subplots(figsize=(8, 5))
importances = tuned_rf.feature_importances_
sorted_idx  = np.argsort(importances)[::-1]
bars = ax.bar(range(len(FEATURES)), importances[sorted_idx],
              color=["#52b788"]*len(FEATURES), alpha=0.85, edgecolor="white")
ax.set_xticks(range(len(FEATURES)))
ax.set_xticklabels([FEATURES[i] for i in sorted_idx], rotation=30, ha="right")
ax.set_title("Feature Importance - Tuned Random Forest (5 Features)", fontweight="bold")
ax.set_ylabel("Importance Score")
for bar, imp in zip(bars, importances[sorted_idx]):
    ax.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 0.003,
            f"{imp:.3f}", ha="center", fontsize=9)
plt.tight_layout()
plt.savefig("outputs/m1_feature_importance.png", dpi=150)
print("      Saved -> outputs/m1_feature_importance.png")
plt.close()

# ------------------------------------------------------------------------------
# STEP 7: SAVE TRAINED MODELS
# WHY: Persist models so the Flask ML API (api.py) can load and serve them
# ------------------------------------------------------------------------------
print("\n[7/7] Saving trained models...")
for name, r in results.items():
    fname = f"models/m1_{name.lower().replace(' ', '_').replace('(','').replace(')','')}.pkl"
    joblib.dump(r["model"], fname)
    print(f"      Saved -> {fname}")

# Select best model by AUC
best_name = max(results, key=lambda n: results[n]["auc"])
joblib.dump(results[best_name]["model"], "models/m1_best_model.pkl")
print(f"\n      BEST MODEL: {best_name} (AUC={results[best_name]['auc']:.4f})")
print( "        Saved -> models/m1_best_model.pkl")

print("\n" + "=" * 60)
print("  MODULE 1 COMPLETE")
print("=" * 60)
