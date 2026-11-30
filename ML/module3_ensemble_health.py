"""
========================================================
MODULE 3 - ENSEMBLE + MULTI-METRIC HEALTH SCORING
  Decision Tree  |  K-Nearest Neighbors  |  Voting Ensemble
  80% Training   |  20% Testing  |  SMOTE Balanced
  HYPERPARAMETER TUNING: GridSearchCV on Decision Tree
  Dataset: plant_moniter_health_data.csv
  Features: Temperature_C, Humidity_%, Soil_Moisture_%, Soil_pH, Solar_Radiation_Wm2
========================================================
WHY THESE CHANGES:
- Removed Nutrient_Level: IoT sensors cannot feasibly measure this in the field
- Replaced Light_Intensity_lux with Solar_Radiation_Wm2: comes free from
  Open-Meteo API alongside temperature & humidity — no additional hardware needed
- GridSearchCV on Decision Tree: depth and split parameters heavily affect
  overfitting. CV-based search finds the pruning level that generalises best.
Run: py module3_ensemble_health.py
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

from sklearn.model_selection import (
    train_test_split, StratifiedKFold, cross_validate, GridSearchCV
)
from sklearn.preprocessing import StandardScaler
from sklearn.tree import DecisionTreeClassifier, export_text
from sklearn.neighbors import KNeighborsClassifier
from sklearn.ensemble import (
    VotingClassifier, RandomForestClassifier,
    GradientBoostingClassifier, HistGradientBoostingClassifier
)
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (
    accuracy_score, classification_report, confusion_matrix,
    roc_auc_score, roc_curve, f1_score, precision_score, recall_score
)

os.makedirs("models",  exist_ok=True)
os.makedirs("outputs", exist_ok=True)

print("=" * 65)
print("  MODULE 3 - ENSEMBLE + COMPREHENSIVE HEALTH SCORING")
print("  Models: Decision Tree | KNN | Voting Ensemble (5 voters)")
print("  NEW FEATURES: Removed Nutrient_Level, Added Solar_Radiation_Wm2")
print("=" * 65)

# ------------------------------------------------------------------------------
# STEP 1: LOAD DATASET
# ------------------------------------------------------------------------------
print("\n[1/8] Loading dataset...")
df = pd.read_csv("plant_moniter_health_data.csv")
print(f"      {len(df)} plants  |  {df['Health_Status'].value_counts().to_dict()}")
print(f"      Columns: {list(df.columns)}")

# 5-feature set
# WHY Solar_Radiation_Wm2: direct measure of solar energy available for photosynthesis,
#     provided by Open-Meteo API from GPS coordinates — no extra hardware needed.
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
# STEP 2: NORMALISE & PARTITION
# ------------------------------------------------------------------------------
print("\n[2/8] Splitting 80% train / 20% test...")
X_train, X_test, y_train, y_test = train_test_split(
    X, y, test_size=0.20, random_state=42, stratify=y
)
print(f"      TRAIN: {len(X_train)}  |  TEST: {len(X_test)}")

scaler = StandardScaler()
X_train_sc = scaler.fit_transform(X_train)
X_test_sc  = scaler.transform(X_test)

joblib.dump(scaler, "models/m3_scaler.pkl")
print("      Scaler saved -> models/m3_scaler.pkl")

print("      Applying SMOTE to training set...")
from imblearn.over_sampling import SMOTE
smote = SMOTE(random_state=42)
X_train_res, y_train_res = smote.fit_resample(X_train_sc, y_train)
print(f"      Resampled training set shape: {X_train_res.shape} (originally {X_train_sc.shape})")

# ------------------------------------------------------------------------------
# STEP 3: TRAIN BASE CLASSIFIERS
# ------------------------------------------------------------------------------
print("\n[3/8] Training base models...")
results = {}

# Model 3A: Decision Tree
# WHY: Interpretable — its rules can be read as natural language conditions.
#      Useful for understanding WHICH features drive the plant health decision.
print("      -> Model 3A: Decision Tree...")
dt = DecisionTreeClassifier(
    max_depth=10, min_samples_split=5, min_samples_leaf=3,
    class_weight="balanced", criterion="gini", random_state=42
)
dt.fit(X_train_res, y_train_res)
dt_pred = dt.predict(X_test_sc)
dt_prob = dt.predict_proba(X_test_sc)
results["Decision Tree"] = {
    "model": dt, "pred": dt_pred, "prob": dt_prob,
    "acc": accuracy_score(y_test, dt_pred),
    "auc": roc_auc_score(y_test, dt_prob, multi_class="ovr"),
    "f1":  f1_score(y_test, dt_pred, average="weighted"),
    "prec": precision_score(y_test, dt_pred, average="weighted", zero_division=0),
    "rec":  recall_score(y_test, dt_pred, average="weighted")
}
r = results["Decision Tree"]
print(f"         Accuracy  : {r['acc']*100:.2f}%")
print(f"         AUC-ROC   : {r['auc']:.4f}")
print(f"         F1-Score  : {r['f1']:.4f}")

print("         Top 3 levels of Decision Tree rules:")
tree_rules = export_text(dt, feature_names=FEATURES, max_depth=3)
for line in tree_rules.split("\n")[:20]:
    print("           " + line)

# Model 3B: KNN
# WHY: No model training — predicts by finding the k nearest training examples.
#      Acts as a similarity-based health check: "similar sensor readings = similar outcome"
print("      -> Model 3B: K-Nearest Neighbors (KNN, k=7)...")
knn = KNeighborsClassifier(
    n_neighbors=7, metric="euclidean", weights="distance", n_jobs=-1
)
knn.fit(X_train_res, y_train_res)
knn_pred = knn.predict(X_test_sc)
knn_prob = knn.predict_proba(X_test_sc)
results["KNN (k=7)"] = {
    "model": knn, "pred": knn_pred, "prob": knn_prob,
    "acc": accuracy_score(y_test, knn_pred),
    "auc": roc_auc_score(y_test, knn_prob, multi_class="ovr"),
    "f1":  f1_score(y_test, knn_pred, average="weighted"),
    "prec": precision_score(y_test, knn_pred, average="weighted", zero_division=0),
    "rec":  recall_score(y_test, knn_pred, average="weighted")
}
r = results["KNN (k=7)"]
print(f"         Accuracy  : {r['acc']*100:.2f}%")
print(f"         AUC-ROC   : {r['auc']:.4f}")
print(f"         F1-Score  : {r['f1']:.4f}")

# Model 3C: Voting Ensemble (5 voters)
# WHY: Soft voting averages the predicted probabilities of 5 diverse models.
#      Diversity (different algorithms) reduces variance and improves generalization
#      beyond any single model.
print("      -> Model 3C: Voting Ensemble (5 voters)  [may take ~60s]...")
voter_rf  = RandomForestClassifier(n_estimators=100, class_weight="balanced",
                                    random_state=42, n_jobs=-1)
voter_hgb = HistGradientBoostingClassifier(max_iter=100, max_depth=5,
                                            learning_rate=0.05, random_state=42)
voter_gb  = GradientBoostingClassifier(n_estimators=100, max_depth=4, random_state=42)
voter_lr  = LogisticRegression(C=1.0, max_iter=1000, class_weight="balanced",
                                 random_state=42)
voter_dt  = DecisionTreeClassifier(max_depth=8, class_weight="balanced", random_state=42)

ensemble = VotingClassifier(
    estimators=[
        ("rf",  voter_rf),
        ("hgb", voter_hgb),
        ("gb",  voter_gb),
        ("lr",  voter_lr),
        ("dt",  voter_dt)
    ],
    voting="soft"   # Soft = average probabilities, harder = majority vote
)
ensemble.fit(X_train_res, y_train_res)
ens_pred = ensemble.predict(X_test_sc)
ens_prob = ensemble.predict_proba(X_test_sc)
results["Voting Ensemble"] = {
    "model": ensemble, "pred": ens_pred, "prob": ens_prob,
    "acc": accuracy_score(y_test, ens_pred),
    "auc": roc_auc_score(y_test, ens_prob, multi_class="ovr"),
    "f1":  f1_score(y_test, ens_pred, average="weighted"),
    "prec": precision_score(y_test, ens_pred, average="weighted", zero_division=0),
    "rec":  recall_score(y_test, ens_pred, average="weighted")
}
r = results["Voting Ensemble"]
print(f"         Accuracy  : {r['acc']*100:.2f}%")
print(f"         AUC-ROC   : {r['auc']:.4f}")
print(f"         F1-Score  : {r['f1']:.4f}")

# ------------------------------------------------------------------------------
# STEP 4: CROSS-VALIDATION
# WHY: CV gives a more reliable estimate of generalisation than a single 20% split
# ------------------------------------------------------------------------------
print("\n[4/8] 10-fold cross-validation on Voting Ensemble...")
skf = StratifiedKFold(n_splits=10, shuffle=True, random_state=42)
simple_ensemble = VotingClassifier(
    estimators=[
        ("rf", RandomForestClassifier(n_estimators=50, random_state=42, n_jobs=-1)),
        ("lr", LogisticRegression(max_iter=500, random_state=42)),
        ("dt", DecisionTreeClassifier(max_depth=8, random_state=42))
    ],
    voting="soft"
)
cv_results = cross_validate(
    simple_ensemble, X_train_res, y_train_res,
    cv=skf, scoring=["accuracy", "f1_weighted", "roc_auc_ovr"], n_jobs=-1
)
print(f"      CV Accuracy : {cv_results['test_accuracy'].mean()*100:.2f}% "
      f"+/- {cv_results['test_accuracy'].std()*100:.2f}%")
print(f"      CV F1-Score : {cv_results['test_f1_weighted'].mean():.4f} "
      f"+/- {cv_results['test_f1_weighted'].std():.4f}")
print(f"      CV AUC-ROC  : {cv_results['test_roc_auc_ovr'].mean():.4f} "
      f"+/- {cv_results['test_roc_auc_ovr'].std():.4f}")

# ------------------------------------------------------------------------------
# STEP 5: HYPERPARAMETER TUNING — GridSearchCV on Decision Tree
# WHY: Decision Tree depth is the most impactful hyperparameter.
#      Too shallow = underfitting (misses patterns).
#      Too deep = overfitting (memorises training noise).
#      GridSearchCV with CV finds the depth that generalises best to unseen data.
# ------------------------------------------------------------------------------
print("\n[5/8] Hyperparameter tuning (GridSearchCV on Decision Tree)...")
print("      Searching max_depth [3,5,8,10,15,None] x min_samples_split [2,5,10,20]")
print("      Optimising AUC-ROC using 5-fold stratified CV...")

dt_param_grid = {
    "max_depth":         [3, 5, 8, 10, 15, None],
    "min_samples_split": [2, 5, 10, 20],
    "criterion":         ["gini", "entropy"],
}
cv_dt = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
dt_grid = GridSearchCV(
    DecisionTreeClassifier(class_weight="balanced", random_state=42),
    dt_param_grid,
    cv=cv_dt,
    scoring="roc_auc_ovr",
    n_jobs=-1,
    verbose=1,
    refit=True
)
dt_grid.fit(X_train_res, y_train_res)

print(f"\n      Best DT params  : {dt_grid.best_params_}")
print(f"      Best CV AUC-ROC : {dt_grid.best_score_:.4f}")

tuned_dt      = dt_grid.best_estimator_
tuned_dt_pred = tuned_dt.predict(X_test_sc)
tuned_dt_prob = tuned_dt.predict_proba(X_test_sc)
results["DT (Tuned)"] = {
    "model": tuned_dt, "pred": tuned_dt_pred, "prob": tuned_dt_prob,
    "acc": accuracy_score(y_test, tuned_dt_pred),
    "auc": roc_auc_score(y_test, tuned_dt_prob, multi_class="ovr"),
    "f1":  f1_score(y_test, tuned_dt_pred, average="weighted"),
    "prec": precision_score(y_test, tuned_dt_pred, average="weighted", zero_division=0),
    "rec":  recall_score(y_test, tuned_dt_pred, average="weighted")
}
r = results["DT (Tuned)"]
print(f"\n      Tuned DT Test Accuracy : {r['acc']*100:.2f}%")
print(f"      Tuned DT Test AUC-ROC  : {r['auc']:.4f}")

# ------------------------------------------------------------------------------
# STEP 6: FULL EVALUATION BREAKDOWN
# ------------------------------------------------------------------------------
print("\n[6/8] Full evaluation on 20% test set:")
print()
print("=" * 72)
print(f"  {'MODEL':<22}  {'ACC':>8}  {'AUC':>8}  {'F1':>8}  {'PREC':>8}  {'RECALL':>8}")
print("=" * 72)
for name, r in results.items():
    print(f"  {name:<22}  {r['acc']*100:>7.2f}%  {r['auc']:>8.4f}"
          f"  {r['f1']:>8.4f}  {r['prec']:>8.4f}  {r['rec']:>8.4f}")
print("=" * 72)

for name, r in results.items():
    print(f"\n{'-'*72}")
    print(f"  {name.upper()} - Classification Report")
    print(f"{'-'*72}")
    print(classification_report(y_test, r["pred"],
                                target_names=["Poor (0)", "At Risk (1)", "Healthy (2)"]))

# ------------------------------------------------------------------------------
# STEP 7: SAVE CHARTS
# ------------------------------------------------------------------------------
print("[7/8] Saving charts...")

# Confusion matrices
fig, axes = plt.subplots(1, len(results), figsize=(5*len(results), 5))
if len(results) == 1: axes = [axes]
palettes = ["Purples", "Oranges", "Greens", "Blues"]
for idx, (name, r) in enumerate(results.items()):
    cm = confusion_matrix(y_test, r["pred"])
    sns.heatmap(cm, annot=True, fmt="d", cmap=palettes[idx % len(palettes)],
                ax=axes[idx], linewidths=1,
                xticklabels=["Poor", "At Risk", "Healthy"],
                yticklabels=["Poor", "At Risk", "Healthy"])
    axes[idx].set_title(
        f"{name}\nAcc={r['acc']*100:.1f}%  AUC={r['auc']:.3f}  F1={r['f1']:.3f}",
        fontsize=8, fontweight="bold")
    axes[idx].set_xlabel("Predicted")
    axes[idx].set_ylabel("Actual")
plt.suptitle("Module 3 - Confusion Matrices (20% Test Set)", fontsize=13, fontweight="bold")
plt.tight_layout()
plt.savefig("outputs/m3_confusion_matrices.png", dpi=150, bbox_inches="tight")
print("      Saved -> outputs/m3_confusion_matrices.png")
plt.close()

# Multi-metric bar comparison
metrics  = ["Accuracy", "AUC", "F1", "Precision", "Recall"]
bar_data = {name: [r["acc"], r["auc"], r["f1"], r["prec"], r["rec"]] for name, r in results.items()}
x      = np.arange(len(metrics))
width  = 0.20
colors_bar = ["#a855f7", "#f97316", "#10b981", "#3b82f6"]
fig, ax = plt.subplots(figsize=(14, 6))
for i, (name, vals) in enumerate(bar_data.items()):
    offset = (i - len(bar_data)/2 + 0.5) * width
    bars = ax.bar(x + offset, vals, width, label=name,
                  color=colors_bar[i % len(colors_bar)], alpha=0.85, edgecolor="white")
    for bar, v in zip(bars, vals):
        ax.text(bar.get_x()+bar.get_width()/2, bar.get_height()+0.005,
                f"{v:.2f}", ha="center", fontsize=7)
ax.set_xticks(x)
ax.set_xticklabels(metrics, fontsize=11)
ax.set_ylim(0.5, 1.15)
ax.set_ylabel("Score")
ax.set_title("Module 3 - Multi-Metric Model Comparison (with Tuned DT)", fontweight="bold")
ax.legend()
ax.grid(axis="y", alpha=0.3)
plt.tight_layout()
plt.savefig("outputs/m3_multi_metric_comparison.png", dpi=150)
print("      Saved -> outputs/m3_multi_metric_comparison.png")
plt.close()

# KNN k-value analysis
print("      Computing KNN k-value analysis...")
k_values = range(1, 21)
k_accs   = []
for k in k_values:
    tmp = KNeighborsClassifier(n_neighbors=k, weights="distance", n_jobs=-1)
    tmp.fit(X_train_res, y_train_res)
    k_accs.append(accuracy_score(y_test, tmp.predict(X_test_sc)))
fig, ax = plt.subplots(figsize=(9, 5))
ax.plot(k_values, [a*100 for a in k_accs], "o-", color="#f97316", lw=2, ms=6)
ax.axvline(7, color="#a855f7", ls="--", label="k=7 (chosen)")
ax.set_xlabel("Number of Neighbors (k)")
ax.set_ylabel("Test Accuracy (%)")
ax.set_title("KNN: Effect of k on Accuracy", fontweight="bold")
ax.legend()
ax.grid(True, alpha=0.3)
plt.tight_layout()
plt.savefig("outputs/m3_knn_k_analysis.png", dpi=150)
print("      Saved -> outputs/m3_knn_k_analysis.png")
plt.close()

# ------------------------------------------------------------------------------
# STEP 8: SAVE MODELS
# ------------------------------------------------------------------------------
print("\n[8/8] Saving models...")
for name, r in results.items():
    fname = f"models/m3_{name.lower().replace(' ','_').replace('=','').replace('(','').replace(')','')}.pkl"
    joblib.dump(r["model"], fname)
    print(f"      Saved -> {fname}")

best_name = max(results, key=lambda n: results[n]["auc"])
joblib.dump(results[best_name]["model"], "models/m3_best_model.pkl")
print(f"\n      BEST MODEL: {best_name} (AUC={results[best_name]['auc']:.4f})")
print( "        Saved -> models/m3_best_model.pkl")

# ------------------------------------------------------------------------------
# COMPREHENSIVE 0-100 HEALTH INDEX FUNCTION
# ------------------------------------------------------------------------------
print("\n" + "=" * 65)
print("  COMPREHENSIVE HEALTH SCORING DEMO")
print("=" * 65)

ensemble_model = joblib.load("models/m3_best_model.pkl")
scaler3        = joblib.load("models/m3_scaler.pkl")

def predict_health(temp, humidity, soil_moist, soil_ph, sunshine_s):
    """Predict plant health using 5 sensor features."""
    sample = [[temp, humidity, soil_moist, soil_ph, sunshine_s]]
    scaled = scaler3.transform(sample)
    pred   = ensemble_model.predict(scaled)[0]
    proba  = ensemble_model.predict_proba(scaled)[0]
    conf   = proba[pred] * 100
    health_score = proba[1] * 100

    if health_score >= 75:   status = "EXCELLENT"
    elif health_score >= 55: status = "GOOD"
    elif health_score >= 40: status = "FAIR"
    else:                    status = "POOR"

    return {
        "prediction":   "Healthy" if pred == 1 else "Unhealthy",
        "health_score": round(health_score, 1),
        "confidence":   round(conf, 1),
        "status":       status
    }

# Demo: note Sunshine is now in seconds (21600s = 6 hours)
test_plants = [
    {"name": "Plant A", "data": [25.0, 70.0, 55.0, 6.5, 21600]},   # 6h sun, ideal
    {"name": "Plant B", "data": [36.0, 90.0, 12.0, 4.8, 3600]},    # 1h sun, hot & dry
    {"name": "Plant C", "data": [28.0, 65.0, 40.0, 7.0, 18000]},   # 5h sun, good
    {"name": "Plant D", "data": [20.0, 55.0, 30.0, 6.0, 28800]},   # 8h sun, cool
]

print(f"\n  {'PLANT':<10}  {'STATUS':<12}  {'HEALTH SCORE':>13}  {'CONFIDENCE':>12}")
print("  " + "-"*52)
for plant in test_plants:
    result = predict_health(*plant["data"])
    print(f"  {plant['name']:<10}  {result['status']:<12}  "
          f"{result['health_score']:>10.1f}/100  {result['confidence']:>9.1f}%")

print("\n" + "=" * 65)
print("  MODULE 3 COMPLETE")
print("=" * 65)
print()
print("  All outputs saved in:")
print("    models/  -> trained model .pkl files")
print("    outputs/ -> charts (.png files)")
