"""
========================================================
MODULE 2 - ADVANCED SENSOR HEALTH PREDICTION
  Logistic Regression  |  SVM  |  Neural Network (MLP)
  80% Training  |  20% Testing  |  SMOTE Balanced
  HYPERPARAMETER TUNING: GridSearchCV on SVM (best model)
  Dataset: plant_moniter_health_data.csv
  Features: Temperature_C, Humidity_%, Soil_Moisture_%, Soil_pH, Solar_Radiation_Wm2
========================================================
WHY THESE CHANGES:
- Removed Nutrient_Level: not feasibly measurable via IoT sensors
- Replaced Light_Intensity_lux with Solar_Radiation_Wm2: Open-Meteo API returns
  daily sunshine hours (sunshine_duration field) — GPS-based, no physical sensor needed
- GridSearchCV on SVM: SVM performance is very sensitive to C and gamma.
  A systematic grid search prevents guessing and finds the real optimum.
Run: py module2_advanced_sensor.py
"""

import sys, os, warnings
sys.stdout.reconfigure(encoding="utf-8")
warnings.filterwarnings("ignore")

import pandas as pd
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import seaborn as sns
import joblib

from sklearn.model_selection import train_test_split, cross_val_score, GridSearchCV, StratifiedKFold
from sklearn.preprocessing import StandardScaler
from sklearn.linear_model import LogisticRegression
from sklearn.svm import SVC
from sklearn.neural_network import MLPClassifier
from sklearn.metrics import (
    accuracy_score, classification_report, confusion_matrix,
    roc_auc_score, roc_curve
)

os.makedirs("models",  exist_ok=True)
os.makedirs("outputs", exist_ok=True)

print("=" * 65)
print("  MODULE 2 - ADVANCED SENSOR-BASED PLANT HEALTH PREDICTION")
print("  Models: Logistic Regression | SVM | Neural Network (MLP)")
print("  NEW FEATURES: Removed Nutrient_Level, Added Solar_Radiation_Wm2")
print("=" * 65)

# ------------------------------------------------------------------------------
# STEP 1: LOAD DATASET
# WHY: Read the regenerated 5-feature CSV and confirm columns
# ------------------------------------------------------------------------------
print("\n[1/7] Loading dataset...")
df = pd.read_csv("plant_moniter_health_data.csv")
print(f"      {len(df)} plants loaded")
print(f"      Columns: {list(df.columns)}")

# NEW 5-FEATURE SET
# WHY: Solar_Radiation_Wm2 replaces Light_Intensity_lux because:
#   - Open-Meteo API provides this value automatically from GPS coordinates
#   - A lux sensor requires physical hardware installation and calibration
#   - Solar radiation in W/m² is a better predictor of photosynthesis potential
FEATURES = [
    "Temperature_C",
    "Humidity_%",
    "Soil_Moisture_%",
    "Soil_pH",
    "Solar_Radiation_Wm2"
]
X = df[FEATURES].values
y = df["Health_Status"].values

# ------------------------------------------------------------------------------
# STEP 2: SPLIT & NORMALISE
# WHY: SVM and MLP are especially sensitive to feature scale differences
# ------------------------------------------------------------------------------
print("\n[2/7] Splitting 80% train / 20% test...")
X_train, X_test, y_train, y_test = train_test_split(
    X, y, test_size=0.20, random_state=42, stratify=y
)
print(f"      TRAIN: {len(X_train)} samples  |  TEST: {len(X_test)} samples")

scaler = StandardScaler()
X_train_sc = scaler.fit_transform(X_train)   # Fit ONLY on train to prevent data leakage
X_test_sc  = scaler.transform(X_test)

joblib.dump(scaler, "models/m2_scaler.pkl")
print("      Scaler saved -> models/m2_scaler.pkl")

# SMOTE balances the extreme 94/6 class split in training data only
print("      Applying SMOTE to training set...")
from imblearn.over_sampling import SMOTE
smote = SMOTE(random_state=42)
X_train_res, y_train_res = smote.fit_resample(X_train_sc, y_train)
print(f"      Resampled training set shape: {X_train_res.shape} (originally {X_train_sc.shape})")

# ------------------------------------------------------------------------------
# STEP 3: TRAIN 3 MODELS
# ------------------------------------------------------------------------------
print("\n[3/7] Training 3 models...")
results = {}

# Model 2A: Logistic Regression
# WHY: Linear baseline — fast to train, interpretable coefficients, good reference point
print("      -> Model 2A: Logistic Regression...")
lr = LogisticRegression(
    C=1.0, max_iter=1000, class_weight="balanced", random_state=42, solver="lbfgs"
)
lr.fit(X_train_res, y_train_res)
lr_pred = lr.predict(X_test_sc)
lr_prob = lr.predict_proba(X_test_sc)
cv_scores = cross_val_score(lr, X_train_res, y_train_res, cv=5, scoring="accuracy")
results["Logistic Regression"] = {
    "model": lr, "pred": lr_pred, "prob": lr_prob,
    "acc": accuracy_score(y_test, lr_pred),
    "auc": roc_auc_score(y_test, lr_prob, multi_class='ovr'),
    "cv_mean": cv_scores.mean(), "cv_std": cv_scores.std()
}
r = results["Logistic Regression"]
print(f"         Test Accuracy : {r['acc']*100:.2f}%")
print(f"         AUC-ROC       : {r['auc']:.4f}")
print(f"         5-Fold CV     : {r['cv_mean']*100:.2f}% +/- {r['cv_std']*100:.2f}%")

# Model 2B: SVM (RBF kernel)
# WHY: Finds the maximum-margin hyperplane in high-dimensional space.
#      RBF kernel handles nonlinear separability — common in environmental sensor data
print("      -> Model 2B: Support Vector Machine (SVM)...")
svm = SVC(
    C=10, kernel="rbf", gamma="scale",
    class_weight="balanced", probability=True, random_state=42
)
svm.fit(X_train_res, y_train_res)
svm_pred = svm.predict(X_test_sc)
svm_prob = svm.predict_proba(X_test_sc)
cv_scores_svm = cross_val_score(svm, X_train_res, y_train_res, cv=5, scoring="accuracy")
results["SVM (RBF)"] = {
    "model": svm, "pred": svm_pred, "prob": svm_prob,
    "acc": accuracy_score(y_test, svm_pred),
    "auc": roc_auc_score(y_test, svm_prob, multi_class='ovr'),
    "cv_mean": cv_scores_svm.mean(), "cv_std": cv_scores_svm.std()
}
r = results["SVM (RBF)"]
print(f"         Test Accuracy : {r['acc']*100:.2f}%")
print(f"         AUC-ROC       : {r['auc']:.4f}")
print(f"         5-Fold CV     : {r['cv_mean']*100:.2f}% +/- {r['cv_std']*100:.2f}%")

# Model 2C: Neural Network (MLP)
# WHY: Can model complex nonlinear interactions between features.
#      early_stopping prevents training too long on already-converged weights.
print("      -> Model 2C: Neural Network (MLP)  [may take ~30s]...")
mlp = MLPClassifier(
    hidden_layer_sizes=(128, 64, 32),
    activation="relu",
    solver="adam",
    alpha=0.001,
    batch_size=32,
    learning_rate_init=0.001,
    max_iter=500,
    early_stopping=True,
    validation_fraction=0.1,
    n_iter_no_change=20,
    random_state=42
)
mlp.fit(X_train_res, y_train_res)
mlp_pred = mlp.predict(X_test_sc)
mlp_prob = mlp.predict_proba(X_test_sc)
results["Neural Network"] = {
    "model": mlp, "pred": mlp_pred, "prob": mlp_prob,
    "acc": accuracy_score(y_test, mlp_pred),
    "auc": roc_auc_score(y_test, mlp_prob, multi_class='ovr'),
    "cv_mean": 0, "cv_std": 0
}
r = results["Neural Network"]
print(f"         Test Accuracy : {r['acc']*100:.2f}%")
print(f"         AUC-ROC       : {r['auc']:.4f}")
print(f"         Stopped at epoch: {mlp.n_iter_}")

# ------------------------------------------------------------------------------
# STEP 4: HYPERPARAMETER TUNING — GridSearchCV on SVM
# WHY: SVM accuracy is highly dependent on C (margin penalty) and gamma (kernel width).
#      Wrong values lead to either underfitting or severe overfitting.
#      GridSearchCV tests all combinations on 5 cross-validation folds,
#      reporting the configuration with highest mean AUC — no guesswork.
# ------------------------------------------------------------------------------
print("\n[4/7] Hyperparameter tuning (GridSearchCV on SVM)...")
print("      Searching C in [0.1, 1, 10, 100] x gamma in [scale, auto, 0.01, 0.1]")
print("      Optimising AUC-ROC using 5-fold stratified CV...")

svm_param_grid = {
    "C":     [0.1, 1, 10, 100],
    "gamma": ["scale", "auto", 0.01, 0.1],
}
cv_svm = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
svm_grid = GridSearchCV(
    SVC(kernel="rbf", class_weight="balanced", probability=True, random_state=42),
    svm_param_grid,
    cv=cv_svm,
    scoring="roc_auc_ovr",
    n_jobs=-1,
    verbose=1,
    refit=True
)
svm_grid.fit(X_train_res, y_train_res)

print(f"\n      Best SVM params : {svm_grid.best_params_}")
print(f"      Best CV AUC-ROC : {svm_grid.best_score_:.4f}")

tuned_svm      = svm_grid.best_estimator_
tuned_svm_pred = tuned_svm.predict(X_test_sc)
tuned_svm_prob = tuned_svm.predict_proba(X_test_sc)
tuned_svm_acc  = accuracy_score(y_test, tuned_svm_pred)
tuned_svm_auc  = roc_auc_score(y_test, tuned_svm_prob, multi_class='ovr')
results["SVM (Tuned)"] = {
    "model": tuned_svm, "pred": tuned_svm_pred, "prob": tuned_svm_prob,
    "acc": tuned_svm_acc, "auc": tuned_svm_auc, "cv_mean": 0, "cv_std": 0
}
print(f"\n      Tuned SVM Test Accuracy : {tuned_svm_acc*100:.2f}%")
print(f"      Tuned SVM Test AUC-ROC  : {tuned_svm_auc:.4f}")

# ------------------------------------------------------------------------------
# STEP 5: EVALUATION ON TEST SET
# ------------------------------------------------------------------------------
print("\n[5/7] Evaluation on 20% test set:")
print()
print("=" * 65)
print(f"  {'MODEL':<25}  {'ACCURACY':>10}  {'AUC-ROC':>10}  {'5-FOLD CV':>12}")
print("=" * 65)
for name, r in results.items():
    cv_str = f"{r['cv_mean']*100:.2f}% +/- {r['cv_std']*100:.2f}%" if r["cv_mean"] > 0 else "N/A"
    print(f"  {name:<25}  {r['acc']*100:>8.2f}%  {r['auc']:>10.4f}  {cv_str:>12}")
print("=" * 65)

for name, r in results.items():
    print(f"\n{'-'*65}")
    print(f"  {name.upper()} - Classification Report (20% test set)")
    print(f"{'-'*65}")
    print(classification_report(y_test, r["pred"],
                                target_names=["Poor (0)", "At Risk (1)", "Healthy (2)"]))

# ------------------------------------------------------------------------------
# STEP 6: SAVE CHARTS
# ------------------------------------------------------------------------------
print("[6/7] Saving charts...")

# Confusion matrices
fig, axes = plt.subplots(1, len(results), figsize=(5*len(results), 5))
if len(results) == 1: axes = [axes]
for idx, (name, r) in enumerate(results.items()):
    cm = confusion_matrix(y_test, r["pred"])
    sns.heatmap(cm, annot=True, fmt="d", cmap="Blues", ax=axes[idx],
                linewidths=1,
                xticklabels=["Poor", "At Risk", "Healthy"],
                yticklabels=["Poor", "At Risk", "Healthy"])
    axes[idx].set_title(f"{name}\nAcc={r['acc']*100:.1f}%  AUC={r['auc']:.3f}",
                        fontsize=9, fontweight="bold")
    axes[idx].set_xlabel("Predicted")
    axes[idx].set_ylabel("Actual")
plt.suptitle("Module 2 - Confusion Matrices (20% Test Set)", fontsize=13, fontweight="bold")
plt.tight_layout()
plt.savefig("outputs/m2_confusion_matrices.png", dpi=150, bbox_inches="tight")
print("      Saved -> outputs/m2_confusion_matrices.png")
plt.close()

# MLP training curve
if hasattr(mlp, "loss_curve_"):
    fig, ax = plt.subplots(figsize=(8, 5))
    ax.plot(mlp.loss_curve_, color="#3b82f6", lw=2, label="Train Loss")
    ax.set_xlabel("Epoch")
    ax.set_ylabel("Loss")
    ax.set_title("Neural Network Training Curve", fontweight="bold")
    ax.legend()
    ax.grid(True, alpha=0.3)
    plt.tight_layout()
    plt.savefig("outputs/m2_mlp_training_curve.png", dpi=150)
    print("      Saved -> outputs/m2_mlp_training_curve.png")
    plt.close()

# Accuracy comparison bar
fig, ax = plt.subplots(figsize=(10, 5))
names = list(results.keys())
accs  = [results[n]["acc"]*100 for n in names]
cols  = ["#e07c6b", "#8b5cf6", "#3b82f6", "#f97316"][:len(names)]
bars  = ax.bar(names, accs, color=cols, alpha=0.85, edgecolor="white", width=0.5)
for bar, acc in zip(bars, accs):
    ax.text(bar.get_x()+bar.get_width()/2, bar.get_height()+0.3,
            f"{acc:.2f}%", ha="center", fontweight="bold", fontsize=10)
ax.set_ylim(50, 105)
ax.set_ylabel("Accuracy (%)")
ax.set_title("Module 2 - Model Accuracy Comparison", fontweight="bold")
ax.grid(axis="y", alpha=0.3)
plt.tight_layout()
plt.savefig("outputs/m2_accuracy_comparison.png", dpi=150)
print("      Saved -> outputs/m2_accuracy_comparison.png")
plt.close()

# ------------------------------------------------------------------------------
# STEP 7: SAVE MODELS
# ------------------------------------------------------------------------------
print("\n[7/7] Saving models...")
for name, r in results.items():
    fname = f"models/m2_{name.lower().replace(' ','_').replace('(','').replace(')','')}.pkl"
    joblib.dump(r["model"], fname)
    print(f"      Saved -> {fname}")

best_name = max(results, key=lambda n: results[n]["auc"])
joblib.dump(results[best_name]["model"], "models/m2_best_model.pkl")
print(f"\n      BEST MODEL: {best_name} (AUC={results[best_name]['auc']:.4f})")
print( "        Saved -> models/m2_best_model.pkl")

print("\n" + "=" * 65)
print("  MODULE 2 COMPLETE")
print("=" * 65)
