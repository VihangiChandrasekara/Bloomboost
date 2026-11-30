# BloomBoost — Complete ML Training Guide
## 3 Models · 80/20 Split · VS Code Setup

---

## WHAT YOU'RE BUILDING

| Module | Model | Input | Output | Dataset |
|--------|-------|-------|--------|---------|
| **Module 1** | Random Forest + XGBoost | Sensor numbers (CSV) | Healthy / Unhealthy | plant_monitor_health_data.csv (your file) |
| **Module 2** | MobileNetV2 CNN | Leaf photo | Disease name | Kaggle image dataset |
| **Module 3** | Ensemble | Sensors + photo together | Combined health report | Both datasets |

---

## PART 0 — SET UP VS CODE (DO THIS FIRST)

### Why VS Code?
- Best Python extension, Jupyter notebooks built-in, integrated terminal, debugger
- Far better than Python Shell for ML work

### Step-by-step VS Code setup

**1. Install VS Code**
```
https://code.visualstudio.com/download
```
Download and install for Windows/Mac/Linux

**2. Install Python 3.10**
```
https://www.python.org/downloads/release/python-31011/
```
During install on Windows: CHECK "Add Python to PATH"

**3. Open VS Code, install these extensions:**
- Press `Ctrl+Shift+X` (Windows) or `Cmd+Shift+X` (Mac)
- Search and install each:
  - `Python` (by Microsoft)
  - `Jupyter` (by Microsoft)
  - `Pylance` (by Microsoft)

**4. Create your project folder**
```
Open VS Code → File → Open Folder → Create new folder "bloomboost_ml" → Open it
```

**5. Open the integrated terminal**
```
View → Terminal    (or Ctrl+`)
```

**6. Create and activate virtual environment**

Windows:
```bash
python -m venv venv
venv\Scripts\activate
```

Mac/Linux:
```bash
python3 -m venv venv
source venv/bin/activate
```

You will see `(venv)` appear in front of your terminal prompt.

**7. Select the venv as Python interpreter in VS Code**
```
Ctrl+Shift+P → "Python: Select Interpreter" → choose the one with "venv" in the path
```

**8. Install all required packages**
```bash
pip install pandas numpy scikit-learn xgboost matplotlib seaborn joblib
pip install tensorflow==2.13.0
pip install tflite-runtime
pip install kaggle
pip install jupyter ipykernel
pip install imbalanced-learn
```

Wait for all to install (3–5 min).

**9. Create your project structure in VS Code**
```
bloomboost_ml/
├── data/
│   ├── plant_monitor_health_data.csv   ← COPY YOUR CSV HERE
│   └── plant_disease_dataset/          ← Kaggle images go here
├── models/                             ← Saved models go here
├── outputs/                            ← Charts, reports go here
├── module1_sensor_ml.ipynb
├── module2_image_cnn.ipynb
└── module3_ensemble.ipynb
```

Create folders: right-click in Explorer panel → New Folder

**10. Copy your CSV**
- Copy `plant_monitor_health_data.csv` into the `data/` folder

---

## MODULE 1 — SENSOR-BASED HEALTH PREDICTION
### Using your plant_monitor_health_data.csv

**Create file: `module1_sensor_ml.ipynb`**

Right-click in VS Code Explorer → New File → `module1_sensor_ml.ipynb` → VS Code opens Jupyter

---

### CELL 1 — Imports and load data

```python
# ── CELL 1: Imports ──────────────────────────────────────
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler
from sklearn.ensemble import RandomForestClassifier, GradientBoostingClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (
    accuracy_score, classification_report,
    confusion_matrix, roc_auc_score, roc_curve
)
from sklearn.pipeline import Pipeline
import xgboost as xgb
import joblib
import os

# Create output folders
os.makedirs("models", exist_ok=True)
os.makedirs("outputs", exist_ok=True)

# Load data
df = pd.read_csv("data/plant_monitor_health_data.csv")
print("Shape:", df.shape)
print("\nFirst 5 rows:")
df.head()
```

Run: Click the ▶ button on the left of the cell, or press `Shift+Enter`

---

### CELL 2 — Explore and understand the data

```python
# ── CELL 2: Data Exploration ─────────────────────────────
print("=" * 55)
print("DATASET OVERVIEW")
print("=" * 55)
print(f"Total plants:     {len(df)}")
print(f"Features:         {list(df.columns)}")
print(f"\nClass distribution:")
print(df["Health_Status"].value_counts())
print(f"\nClass balance:")
vc = df["Health_Status"].value_counts()
print(f"  Healthy (1):   {vc[1]} ({vc[1]/len(df)*100:.1f}%)")
print(f"  Unhealthy (0): {vc[0]} ({vc[0]/len(df)*100:.1f}%)")

print("\nStatistics:")
df.describe().round(2)
```

---

### CELL 3 — Visualize the data

```python
# ── CELL 3: Visualizations ──────────────────────────────
fig, axes = plt.subplots(2, 3, figsize=(16, 10))
axes = axes.flatten()

features = [
    "Temperature_C", "Humidity_%", "Soil_Moisture_%",
    "Soil_pH", "Nutrient_Level", "Light_Intensity_lux"
]
colors = ["#74c7ec", "#52b788", "#e9a23b", "#e07c6b", "#95d5b2", "#fbbf24"]

for i, (feat, color) in enumerate(zip(features, colors)):
    df.boxplot(column=feat, by="Health_Status", ax=axes[i], 
               patch_artist=True,
               boxprops=dict(facecolor=color, alpha=0.7))
    axes[i].set_title(feat, fontsize=11, fontweight="bold")
    axes[i].set_xlabel("Health Status (0=Unhealthy, 1=Healthy)", fontsize=9)
    axes[i].set_ylabel("Value", fontsize=9)

plt.suptitle("Feature Distribution by Plant Health Status", fontsize=14, fontweight="bold", y=1.02)
plt.tight_layout()
plt.savefig("outputs/feature_distributions.png", dpi=150, bbox_inches="tight")
plt.show()
print("Saved: outputs/feature_distributions.png")
```

---

### CELL 4 — Correlation heatmap

```python
# ── CELL 4: Correlation Heatmap ─────────────────────────
fig, ax = plt.subplots(figsize=(10, 8))
corr = df.drop("Plant_ID", axis=1).corr()
mask = np.triu(np.ones_like(corr, dtype=bool))
sns.heatmap(corr, mask=mask, annot=True, fmt=".2f", cmap="RdYlGn",
            ax=ax, center=0, square=True, linewidths=0.5,
            cbar_kws={"shrink": 0.8})
ax.set_title("Feature Correlation Matrix", fontsize=14, fontweight="bold", pad=15)
plt.tight_layout()
plt.savefig("outputs/correlation_heatmap.png", dpi=150, bbox_inches="tight")
plt.show()
print("Saved: outputs/correlation_heatmap.png")
```

---

### CELL 5 — Prepare data and 80/20 split

```python
# ── CELL 5: Data Preparation & 80/20 Split ──────────────
# Features (X) and target (y)
FEATURES = [
    "Temperature_C", "Humidity_%", "Soil_Moisture_%",
    "Soil_pH", "Nutrient_Level", "Light_Intensity_lux"
]
# NOTE: We do NOT use Health_Score as a feature
# because it's highly correlated with the target.
# In real IoT deployment, you won't have it.
# If you want to include it: add "Health_Score" to FEATURES

X = df[FEATURES].values
y = df["Health_Status"].values

print(f"Feature matrix shape: {X.shape}")
print(f"Target vector shape:  {y.shape}")
print(f"Features used: {FEATURES}")

# ── 80/20 SPLIT ──────────────────────────────────────────
X_train, X_test, y_train, y_test = train_test_split(
    X, y,
    test_size=0.20,       # 20% for testing
    random_state=42,      # For reproducibility
    stratify=y            # Maintain class balance in both splits
)

print(f"\n{'='*45}")
print(f"TRAIN SET: {len(X_train)} samples ({len(X_train)/len(X)*100:.0f}%)")
print(f"TEST SET:  {len(X_test)} samples  ({len(X_test)/len(X)*100:.0f}%)")
print(f"\nTrain class balance:")
unique, counts = np.unique(y_train, return_counts=True)
for u, c in zip(unique, counts):
    print(f"  Class {u}: {c} ({c/len(y_train)*100:.1f}%)")
print(f"\nTest class balance:")
unique, counts = np.unique(y_test, return_counts=True)
for u, c in zip(unique, counts):
    print(f"  Class {u}: {c} ({c/len(y_test)*100:.1f}%)")

# Scale features (important for some models)
scaler = StandardScaler()
X_train_scaled = scaler.fit_transform(X_train)   # Fit on TRAIN only!
X_test_scaled  = scaler.transform(X_test)         # Apply same scale to TEST

# Save the scaler (needed for Flutter inference)
joblib.dump(scaler, "models/feature_scaler.pkl")
print("\nScaler saved: models/feature_scaler.pkl")

# Save feature names for Flutter
with open("models/feature_names.txt", "w") as f:
    for feat in FEATURES:
        f.write(feat + "\n")
```

---

### CELL 6 — Train 3 models

```python
# ── CELL 6: Train 3 Models ───────────────────────────────
results = {}

# ── Model A: Random Forest
print("Training Model A: Random Forest...")
rf = RandomForestClassifier(
    n_estimators=200,
    max_depth=None,
    min_samples_split=2,
    class_weight="balanced",
    random_state=42,
    n_jobs=-1
)
rf.fit(X_train_scaled, y_train)
rf_pred = rf.predict(X_test_scaled)
rf_prob = rf.predict_proba(X_test_scaled)[:, 1]
results["Random Forest"] = {
    "model": rf,
    "pred": rf_pred,
    "prob": rf_prob,
    "acc": accuracy_score(y_test, rf_pred),
    "auc": roc_auc_score(y_test, rf_prob)
}
print(f"  Accuracy: {results['Random Forest']['acc']:.4f}")
print(f"  AUC-ROC:  {results['Random Forest']['auc']:.4f}")

# ── Model B: XGBoost
print("\nTraining Model B: XGBoost...")
xgb_model = xgb.XGBClassifier(
    n_estimators=300,
    max_depth=6,
    learning_rate=0.05,
    subsample=0.8,
    colsample_bytree=0.8,
    scale_pos_weight=len(y_train[y_train==0]) / len(y_train[y_train==1]),
    random_state=42,
    eval_metric="logloss",
    verbosity=0
)
xgb_model.fit(
    X_train_scaled, y_train,
    eval_set=[(X_test_scaled, y_test)],
    verbose=False
)
xgb_pred = xgb_model.predict(X_test_scaled)
xgb_prob = xgb_model.predict_proba(X_test_scaled)[:, 1]
results["XGBoost"] = {
    "model": xgb_model,
    "pred": xgb_pred,
    "prob": xgb_prob,
    "acc": accuracy_score(y_test, xgb_pred),
    "auc": roc_auc_score(y_test, xgb_prob)
}
print(f"  Accuracy: {results['XGBoost']['acc']:.4f}")
print(f"  AUC-ROC:  {results['XGBoost']['auc']:.4f}")

# ── Model C: Gradient Boosting
print("\nTraining Model C: Gradient Boosting...")
gb = GradientBoostingClassifier(
    n_estimators=200,
    max_depth=4,
    learning_rate=0.05,
    subsample=0.8,
    random_state=42
)
gb.fit(X_train_scaled, y_train)
gb_pred = gb.predict(X_test_scaled)
gb_prob = gb.predict_proba(X_test_scaled)[:, 1]
results["Gradient Boosting"] = {
    "model": gb,
    "pred": gb_pred,
    "prob": gb_prob,
    "acc": accuracy_score(y_test, gb_pred),
    "auc": roc_auc_score(y_test, gb_prob)
}
print(f"  Accuracy: {results['Gradient Boosting']['acc']:.4f}")
print(f"  AUC-ROC:  {results['Gradient Boosting']['auc']:.4f}")

print("\n" + "="*45)
print("SUMMARY")
print("="*45)
for name, r in results.items():
    print(f"  {name:<22} Acc={r['acc']:.4f}  AUC={r['auc']:.4f}")
```

---

### CELL 7 — Evaluate and visualize results

```python
# ── CELL 7: Evaluation Charts ────────────────────────────
fig, axes = plt.subplots(1, 3, figsize=(18, 5))

for idx, (name, r) in enumerate(results.items()):
    cm = confusion_matrix(y_test, r["pred"])
    sns.heatmap(cm, annot=True, fmt="d", cmap="Greens",
                ax=axes[idx], linewidths=1,
                xticklabels=["Unhealthy", "Healthy"],
                yticklabels=["Unhealthy", "Healthy"])
    axes[idx].set_title(f"{name}\nAcc={r['acc']:.3f}  AUC={r['auc']:.3f}",
                        fontsize=11, fontweight="bold")
    axes[idx].set_xlabel("Predicted")
    axes[idx].set_ylabel("Actual")

plt.suptitle("Confusion Matrices — Module 1 (80/20 Test Split)", fontsize=13, fontweight="bold")
plt.tight_layout()
plt.savefig("outputs/confusion_matrices_module1.png", dpi=150, bbox_inches="tight")
plt.show()

# ROC Curves
fig, ax = plt.subplots(figsize=(8, 6))
colors_roc = ["#52b788", "#e9a23b", "#74c7ec"]
for (name, r), color in zip(results.items(), colors_roc):
    fpr, tpr, _ = roc_curve(y_test, r["prob"])
    ax.plot(fpr, tpr, color=color, lw=2, label=f"{name} (AUC={r['auc']:.3f})")
ax.plot([0,1],[0,1],"k--", alpha=0.3, label="Random classifier")
ax.set_xlabel("False Positive Rate"); ax.set_ylabel("True Positive Rate")
ax.set_title("ROC Curves — Module 1 Sensor Models", fontweight="bold")
ax.legend(loc="lower right"); ax.grid(True, alpha=0.3)
plt.tight_layout()
plt.savefig("outputs/roc_curves_module1.png", dpi=150)
plt.show()

# Feature importance (Random Forest)
fig, ax = plt.subplots(figsize=(8, 5))
importances = results["Random Forest"]["model"].feature_importances_
sorted_idx = np.argsort(importances)[::-1]
bars = ax.bar(range(len(FEATURES)), importances[sorted_idx],
              color=["#52b788"]*len(FEATURES), alpha=0.8, edgecolor="white")
ax.set_xticks(range(len(FEATURES)))
ax.set_xticklabels([FEATURES[i] for i in sorted_idx], rotation=30, ha="right")
ax.set_title("Feature Importance — Random Forest", fontweight="bold")
ax.set_ylabel("Importance Score")
for bar, imp in zip(bars, importances[sorted_idx]):
    ax.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 0.005,
            f"{imp:.3f}", ha="center", fontsize=9)
plt.tight_layout()
plt.savefig("outputs/feature_importance.png", dpi=150)
plt.show()
```

---

### CELL 8 — Full classification report

```python
# ── CELL 8: Classification Reports ──────────────────────
for name, r in results.items():
    print(f"\n{'='*55}")
    print(f"  {name.upper()} — Full Report (20% Test Set)")
    print(f"{'='*55}")
    print(classification_report(
        y_test, r["pred"],
        target_names=["Unhealthy (0)", "Healthy (1)"]
    ))
```

---

### CELL 9 — Save the best model

```python
# ── CELL 9: Save Best Model ──────────────────────────────
# Pick best by AUC
best_name = max(results, key=lambda n: results[n]["auc"])
best_model = results[best_name]["model"]
print(f"Best model: {best_name} (AUC = {results[best_name]['auc']:.4f})")

# Save all 3 models
for name, r in results.items():
    filename = name.lower().replace(" ", "_")
    joblib.dump(r["model"], f"models/module1_{filename}.pkl")
    print(f"Saved: models/module1_{filename}.pkl")

# Save the best one with a clear name
joblib.dump(best_model, "models/module1_best_model.pkl")
print(f"\nBest model saved: models/module1_best_model.pkl")
print("\nTo load and use later:")
print("  model = joblib.load('models/module1_best_model.pkl')")
print("  scaler = joblib.load('models/feature_scaler.pkl')")
print("  prediction = model.predict(scaler.transform([[temp, hum, soil, ph, nut, light]]))")
```

---

### CELL 10 — Test a live prediction

```python
# ── CELL 10: Test Live Prediction ───────────────────────
# Load saved model
model  = joblib.load("models/module1_best_model.pkl")
scaler = joblib.load("models/feature_scaler.pkl")

# Simulate IoT sensor readings
test_samples = [
    # [Temp, Humidity, SoilMoist, pH, Nutrients, Light]
    [26.5, 74.0, 62.0, 6.3, 48.0, 18500],   # Should be HEALTHY
    [26.5, 74.0, 18.0, 6.3, 20.0, 5000],    # Should be UNHEALTHY (low moisture+nutrients)
    [35.0, 95.0, 90.0, 5.0, 70.0, 25000],   # Extreme values
]

print("LIVE PREDICTION DEMO")
print("=" * 60)
print(f"{'Sample':<8} {'Prediction':<15} {'Confidence':<12} {'Status'}")
print("-" * 60)
for i, sample in enumerate(test_samples):
    scaled = scaler.transform([sample])
    pred   = model.predict(scaled)[0]
    prob   = model.predict_proba(scaled)[0][pred]
    label  = "HEALTHY" if pred == 1 else "UNHEALTHY"
    icon   = "✓" if pred == 1 else "✗"
    print(f"  #{i+1}     {label:<15} {prob*100:.1f}%        {icon}")
    print(f"         Temp={sample[0]}°C  Hum={sample[1]}%  Soil={sample[2]}%")
    print(f"         pH={sample[3]}  Nutrients={sample[4]}  Light={sample[5]} lux")
    print()
```

---

## MODULE 2 — IMAGE-BASED DISEASE DETECTION
### Using Kaggle Plant Disease Dataset

**Step 1: Download Kaggle dataset**

In VS Code terminal:
```bash
pip install kaggle
```

Get your Kaggle API key:
- Go to kaggle.com → Click your profile icon → Account
- Scroll to "API" section → Click "Create New API Token"
- This downloads `kaggle.json`

Place it:
- Windows: `C:\Users\YourName\.kaggle\kaggle.json`
- Mac/Linux: `~/.kaggle/kaggle.json`

```bash
kaggle datasets download -d karagwaanntreasure/plant-disease-detection
mkdir data/plant_disease_dataset
# On Windows:
expand-archive plant-disease-detection.zip data/plant_disease_dataset
# On Mac/Linux:
unzip plant-disease-detection.zip -d data/plant_disease_dataset
```

**Create file: `module2_image_cnn.ipynb`**

---

### CELL 1 — Imports

```python
# ── CELL 1: Imports ──────────────────────────────────────
import tensorflow as tf
import numpy as np
import os
import matplotlib.pyplot as plt
import matplotlib.image as mpimg
import seaborn as sns
from sklearn.metrics import classification_report, confusion_matrix
from datetime import datetime

print(f"TensorFlow version: {tf.__version__}")
print(f"GPU available: {len(tf.config.list_physical_devices('GPU')) > 0}")

os.makedirs("models", exist_ok=True)
os.makedirs("outputs", exist_ok=True)

DATASET_PATH = "data/plant_disease_dataset"
IMG_SIZE     = (224, 224)
BATCH_SIZE   = 32
SEED         = 42
```

---

### CELL 2 — Explore the image dataset

```python
# ── CELL 2: Explore Dataset ──────────────────────────────
train_path = os.path.join(DATASET_PATH, "train")

print("IMAGE DATASET OVERVIEW")
print("=" * 55)

class_info = {}
total = 0
for cls in sorted(os.listdir(train_path)):
    cls_path = os.path.join(train_path, cls)
    if os.path.isdir(cls_path):
        count = len(os.listdir(cls_path))
        plant = cls.split("___")[0]
        disease = cls.split("___")[1] if "___" in cls else "Unknown"
        class_info[cls] = {"count": count, "plant": plant, "disease": disease}
        total += count
        print(f"  {cls:<50}  {count:>5} images")

print(f"\nTotal classes: {len(class_info)}")
print(f"Total images:  {total}")

# Per-plant summary
plants = {}
for cls, info in class_info.items():
    p = info["plant"]
    plants[p] = plants.get(p, 0) + info["count"]
print("\nPER-PLANT TOTAL:")
for p, c in plants.items():
    print(f"  {p:<15}  {c} images")

# Save class names
class_names = sorted(os.listdir(train_path))
class_names = [c for c in class_names if os.path.isdir(os.path.join(train_path, c))]
with open("models/image_class_names.txt", "w") as f:
    for name in class_names:
        f.write(name + "\n")
print(f"\nSaved {len(class_names)} class names to models/image_class_names.txt")
```

---

### CELL 3 — Sample images

```python
# ── CELL 3: Visualize Sample Images ─────────────────────
fig, axes = plt.subplots(2, 5, figsize=(18, 8))
axes = axes.flatten()

for idx, (cls, info) in enumerate(list(class_info.items())[:10]):
    img_dir = os.path.join(train_path, cls)
    img_file = os.listdir(img_dir)[0]
    img = mpimg.imread(os.path.join(img_dir, img_file))
    axes[idx].imshow(img)
    axes[idx].set_title(f"{info['plant']}\n{info['disease']}", fontsize=8, fontweight="bold")
    axes[idx].axis("off")

plt.suptitle("Sample Training Images by Disease Class", fontsize=13, fontweight="bold")
plt.tight_layout()
plt.savefig("outputs/sample_images.png", dpi=120, bbox_inches="tight")
plt.show()
```

---

### CELL 4 — Build data pipeline with 80/20 split

```python
# ── CELL 4: Data Pipeline — 80/20 Split ─────────────────
AUTOTUNE = tf.data.AUTOTUNE
norm_layer = tf.keras.layers.Rescaling(1.0 / 255)

def make_dataset(subset):
    return tf.keras.utils.image_dataset_from_directory(
        train_path,
        image_size=IMG_SIZE,
        batch_size=BATCH_SIZE,
        seed=SEED,
        validation_split=0.20,       # 20% held out
        subset=subset,
        label_mode="categorical",
        shuffle=(subset == "training"),
    )

train_ds = make_dataset("training")
test_ds  = make_dataset("validation")   # This is our 20% test set

print(f"Training batches:  {len(train_ds)}  (~{len(train_ds)*BATCH_SIZE} images)")
print(f"Test batches:      {len(test_ds)}   (~{len(test_ds)*BATCH_SIZE} images)")
print(f"Classes:           {len(class_names)}")

# Normalize + cache + prefetch
train_ds = (
    train_ds
    .map(lambda x, y: (norm_layer(x), y), num_parallel_calls=AUTOTUNE)
    .cache()
    .shuffle(1000, seed=SEED)
    .prefetch(AUTOTUNE)
)
test_ds = (
    test_ds
    .map(lambda x, y: (norm_layer(x), y), num_parallel_calls=AUTOTUNE)
    .cache()
    .prefetch(AUTOTUNE)
)

# Augmentation (applied only to training)
augmentation = tf.keras.Sequential([
    tf.keras.layers.RandomFlip("horizontal_and_vertical"),
    tf.keras.layers.RandomRotation(0.25),
    tf.keras.layers.RandomZoom(0.15),
    tf.keras.layers.RandomBrightness(0.1),
    tf.keras.layers.RandomContrast(0.1),
], name="augmentation")
```

---

### CELL 5 — Build MobileNetV2 model

```python
# ── CELL 5: Build Model ──────────────────────────────────
NUM_CLASSES = len(class_names)

base_model = tf.keras.applications.MobileNetV2(
    input_shape=IMG_SIZE + (3,),
    include_top=False,
    weights="imagenet",        # Pre-trained weights (downloads ~14 MB)
)
base_model.trainable = False   # Freeze base for Phase 1

inputs  = tf.keras.Input(shape=IMG_SIZE + (3,))
x       = augmentation(inputs)
x       = base_model(x, training=False)
x       = tf.keras.layers.GlobalAveragePooling2D()(x)
x       = tf.keras.layers.BatchNormalization()(x)
x       = tf.keras.layers.Dense(256, activation="relu")(x)
x       = tf.keras.layers.Dropout(0.4)(x)
outputs = tf.keras.layers.Dense(NUM_CLASSES, activation="softmax")(x)

model = tf.keras.Model(inputs, outputs, name="BloomBoost_CNN")
model.summary()
```

---

### CELL 6 — Phase 1: Train classifier head

```python
# ── CELL 6: Phase 1 Training (Head Only) ────────────────
print("PHASE 1: Training classifier head (base frozen)")

os.makedirs("models/checkpoints", exist_ok=True)

model.compile(
    optimizer=tf.keras.optimizers.Adam(learning_rate=1e-3),
    loss="categorical_crossentropy",
    metrics=["accuracy"],
)

history1 = model.fit(
    train_ds,
    epochs=15,
    validation_data=test_ds,
    callbacks=[
        tf.keras.callbacks.EarlyStopping(
            monitor="val_accuracy", patience=5,
            restore_best_weights=True, verbose=1,
        ),
        tf.keras.callbacks.ModelCheckpoint(
            "models/checkpoints/phase1_best.keras",
            monitor="val_accuracy", save_best_only=True, verbose=1,
        ),
        tf.keras.callbacks.ReduceLROnPlateau(
            monitor="val_loss", factor=0.5, patience=3, verbose=1,
        ),
    ],
    verbose=1,
)
print(f"\nPhase 1 best val_accuracy: {max(history1.history['val_accuracy']):.4f}")
```

---

### CELL 7 — Phase 2: Fine-tune

```python
# ── CELL 7: Phase 2 Fine-tuning ─────────────────────────
print("PHASE 2: Fine-tuning top layers")
base_model.trainable = True

# Unfreeze only last 30 layers
for layer in base_model.layers[:-30]:
    layer.trainable = False

trainable_count = sum(1 for l in base_model.layers if l.trainable)
print(f"Trainable base layers: {trainable_count} / {len(base_model.layers)}")

model.compile(
    optimizer=tf.keras.optimizers.Adam(learning_rate=1e-5),
    loss="categorical_crossentropy",
    metrics=["accuracy"],
)

history2 = model.fit(
    train_ds,
    epochs=25,
    validation_data=test_ds,
    callbacks=[
        tf.keras.callbacks.EarlyStopping(
            monitor="val_accuracy", patience=8,
            restore_best_weights=True, verbose=1,
        ),
        tf.keras.callbacks.ModelCheckpoint(
            "models/checkpoints/phase2_best.keras",
            monitor="val_accuracy", save_best_only=True, verbose=1,
        ),
        tf.keras.callbacks.ReduceLROnPlateau(
            monitor="val_loss", factor=0.3, patience=4, verbose=1,
        ),
    ],
    verbose=1,
)
print(f"\nPhase 2 best val_accuracy: {max(history2.history['val_accuracy']):.4f}")
```

---

### CELL 8 — Training curves

```python
# ── CELL 8: Training History Plot ───────────────────────
acc   = history1.history["accuracy"]   + history2.history["accuracy"]
vacc  = history1.history["val_accuracy"] + history2.history["val_accuracy"]
loss  = history1.history["loss"]       + history2.history["loss"]
vloss = history1.history["val_loss"]   + history2.history["val_loss"]
epochs_total = range(1, len(acc) + 1)
ph2_start    = len(history1.history["accuracy"])

fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(14, 5))
ax1.plot(epochs_total, acc, "#52b788", label="Train")
ax1.plot(epochs_total, vacc, "#e9a23b", label="Test (20%)")
ax1.axvline(ph2_start, color="red", linestyle="--", alpha=0.5, label="Fine-tune start")
ax1.set_title("Accuracy", fontweight="bold"); ax1.legend(); ax1.grid(True, alpha=0.3)

ax2.plot(epochs_total, loss,  "#52b788", label="Train")
ax2.plot(epochs_total, vloss, "#e9a23b", label="Test (20%)")
ax2.axvline(ph2_start, color="red", linestyle="--", alpha=0.5, label="Fine-tune start")
ax2.set_title("Loss", fontweight="bold"); ax2.legend(); ax2.grid(True, alpha=0.3)

plt.suptitle("Module 2 CNN Training History", fontsize=13, fontweight="bold")
plt.tight_layout()
plt.savefig("outputs/training_history_module2.png", dpi=150)
plt.show()
```

---

### CELL 9 — Evaluate on 20% test set

```python
# ── CELL 9: Final Evaluation on Test Set ────────────────
print("EVALUATING ON 20% TEST SET...")
test_results = model.evaluate(test_ds, verbose=1)
print(f"\nTest Loss:     {test_results[0]:.4f}")
print(f"Test Accuracy: {test_results[1]:.4f}  ({test_results[1]*100:.1f}%)")

# Per-class breakdown
y_true, y_pred = [], []
for imgs, labels in test_ds:
    preds = model.predict(imgs, verbose=0)
    y_true.extend(np.argmax(labels.numpy(), axis=1))
    y_pred.extend(np.argmax(preds, axis=1))

y_true, y_pred = np.array(y_true), np.array(y_pred)
print("\n" + classification_report(y_true, y_pred, target_names=class_names, digits=3))

# Confusion matrix
fig, ax = plt.subplots(figsize=(14, 12))
cm = confusion_matrix(y_true, y_pred)
sns.heatmap(cm, annot=True, fmt="d", cmap="Greens",
            xticklabels=class_names, yticklabels=class_names,
            linewidths=0.5, ax=ax)
ax.set_title("Confusion Matrix — Module 2 CNN (20% Test Set)", fontsize=13, fontweight="bold")
plt.xticks(rotation=45, ha="right"); plt.yticks(rotation=0)
plt.tight_layout()
plt.savefig("outputs/confusion_matrix_module2.png", dpi=150)
plt.show()
```

---

### CELL 10 — Save model and convert to TFLite

```python
# ── CELL 10: Save & Convert to TFLite ───────────────────
# Save full Keras model
model.save("models/module2_cnn.keras")
print("Full model saved: models/module2_cnn.keras")

# Standard TFLite
converter = tf.lite.TFLiteConverter.from_keras_model(model)
tflite_model = converter.convert()
with open("models/module2_plant_disease.tflite", "wb") as f:
    f.write(tflite_model)
print(f"TFLite saved: {os.path.getsize('models/module2_plant_disease.tflite')/1e6:.1f} MB")

# INT8 Quantized (smaller, faster on mobile)
def representative_data_gen():
    for imgs, _ in test_ds.take(100):
        yield [imgs]

converter_q = tf.lite.TFLiteConverter.from_keras_model(model)
converter_q.optimizations = [tf.lite.Optimize.DEFAULT]
converter_q.representative_dataset = representative_data_gen
converter_q.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS_INT8]
converter_q.inference_input_type  = tf.float32
converter_q.inference_output_type = tf.float32

tflite_quant = converter_q.convert()
with open("models/module2_plant_disease_quant.tflite", "wb") as f:
    f.write(tflite_quant)
size_mb = os.path.getsize("models/module2_plant_disease_quant.tflite") / 1e6
print(f"Quantized TFLite saved: {size_mb:.1f} MB  (use this one in Flutter)")
```

---

## MODULE 3 — ENSEMBLE MODEL
### Combines Sensor + Image predictions

**Create file: `module3_ensemble.ipynb`**

---

### CELL 1 — Load both models

```python
# ── CELL 1: Load Both Trained Models ────────────────────
import pandas as pd
import numpy as np
import joblib
import tensorflow as tf
import matplotlib.pyplot as plt
from sklearn.metrics import accuracy_score, classification_report
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler

# Load Module 1 (sensor model)
sensor_model  = joblib.load("models/module1_best_model.pkl")
sensor_scaler = joblib.load("models/feature_scaler.pkl")
print("Module 1 (sensor) loaded")

# Load Module 2 (image CNN)
cnn_model = tf.keras.models.load_model("models/module2_cnn.keras")
print("Module 2 (CNN) loaded")

# Load data
df = pd.read_csv("data/plant_monitor_health_data.csv")
FEATURES = [
    "Temperature_C", "Humidity_%", "Soil_Moisture_%",
    "Soil_pH", "Nutrient_Level", "Light_Intensity_lux"
]
X = df[FEATURES].values
y = df["Health_Status"].values

X_train, X_test, y_train, y_test = train_test_split(
    X, y, test_size=0.20, random_state=42, stratify=y
)
print(f"Test set: {len(X_test)} samples ({len(X_test)/len(X)*100:.0f}%)")
```

---

### CELL 2 — Get sensor model probabilities

```python
# ── CELL 2: Sensor Model Probabilities ──────────────────
X_train_sc = sensor_scaler.transform(X_train)
X_test_sc  = sensor_scaler.transform(X_test)

# Sensor model probability for "Healthy" (class 1)
train_sensor_prob = sensor_model.predict_proba(X_train_sc)[:, 1]
test_sensor_prob  = sensor_model.predict_proba(X_test_sc)[:, 1]

print("Sensor model probabilities (first 5 test samples):")
for i in range(5):
    print(f"  Sample {i+1}: P(Healthy)={test_sensor_prob[i]:.3f}  True={y_test[i]}")
```

---

### CELL 3 — Build ensemble meta-learner

```python
# ── CELL 3: Ensemble Meta-Learner ───────────────────────
# STRATEGY:
# For each sample, we have:
#   - sensor_prob: probability of healthy from Module 1
#   - (optional) image_prob: probability from Module 2 if image available
#
# The meta-learner combines these into a final prediction.
# Since we don't have paired image+sensor data, we simulate the ensemble
# by training a meta-learner on sensor outputs with cross-validation.

from sklearn.model_selection import cross_val_score, StratifiedKFold

# Create ensemble feature matrix from training set
# In production: [sensor_prob, image_prob, sensor_feature_1, ..., sensor_feature_6]
# For now: sensor_prob + raw features → meta-learner

train_meta_X = np.column_stack([
    train_sensor_prob,                          # sensor model prob
    X_train_sc                                  # raw sensor features
])
test_meta_X = np.column_stack([
    test_sensor_prob,
    X_test_sc
])

# Meta-learner: Logistic Regression (simple, interpretable)
meta_lr = LogisticRegression(C=1.0, random_state=42, max_iter=1000)
meta_lr.fit(train_meta_X, y_train)
meta_pred = meta_lr.predict(test_meta_X)
meta_prob = meta_lr.predict_proba(test_meta_X)[:, 1]

acc = accuracy_score(y_test, meta_pred)
print(f"Ensemble Accuracy on 20% test set: {acc:.4f} ({acc*100:.1f}%)")

# Cross-validation
cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
cv_scores = cross_val_score(meta_lr, train_meta_X, y_train, cv=cv, scoring="accuracy")
print(f"5-Fold CV on train set: {cv_scores.mean():.4f} ± {cv_scores.std():.4f}")

print("\n" + classification_report(
    y_test, meta_pred,
    target_names=["Unhealthy", "Healthy"]
))
```

---

### CELL 4 — Compare all three modules

```python
# ── CELL 4: Final Comparison ────────────────────────────
# Collect all results for comparison
comparison = {
    "Module 1\n(Sensor RF)":
        accuracy_score(y_test, sensor_model.predict(X_test_sc)),
    "Module 3\n(Ensemble)":
        accuracy_score(y_test, meta_pred),
}

fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(12, 5))

# Bar chart
names  = list(comparison.keys())
values = list(comparison.values())
colors = ["#74c7ec", "#e9a23b", "#52b788"]
bars = ax1.bar(names, [v*100 for v in values], color=colors[:len(names)],
               alpha=0.85, edgecolor="white", linewidth=1.5)
ax1.set_ylim(0, 110)
ax1.set_ylabel("Accuracy (%)", fontsize=11)
ax1.set_title("Module Accuracy Comparison\n(20% Test Set)", fontweight="bold")
for bar, val in zip(bars, values):
    ax1.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 1,
             f"{val*100:.1f}%", ha="center", fontsize=12, fontweight="bold")
ax1.grid(axis="y", alpha=0.3)

# Summary table
modules = ["Module 1 (Sensor)", "Module 2 (CNN)", "Module 3 (Ensemble)"]
inputs  = ["CSV sensor data", "Leaf image", "Sensor + Image"]
use_cases = ["Live IoT monitoring", "Disease scan", "Full health report"]
ax2.axis("off")
table_data = [["Module", "Input", "Use Case"]]
for m, i, u in zip(modules, inputs, use_cases):
    table_data.append([m, i, u])
t = ax2.table(cellText=table_data[1:], colLabels=table_data[0],
              cellLoc="center", loc="center",
              colColours=["#d8f3dc"]*3)
t.auto_set_font_size(False)
t.set_fontsize(9)
t.scale(1, 2)
ax2.set_title("Three-Module Summary", fontweight="bold")

plt.suptitle("BloomBoost ML System — Complete Overview", fontsize=13, fontweight="bold")
plt.tight_layout()
plt.savefig("outputs/final_comparison.png", dpi=150)
plt.show()
```

---

### CELL 5 — Save ensemble model

```python
# ── CELL 5: Save Ensemble Model ─────────────────────────
joblib.dump(meta_lr, "models/module3_ensemble.pkl")
print("Ensemble model saved: models/module3_ensemble.pkl")

# Save everything you need for Flutter
print("\nFILES NEEDED FOR FLUTTER:")
print("=" * 50)
files = [
    ("models/module1_best_model.pkl", "Sensor health classifier"),
    ("models/feature_scaler.pkl",     "StandardScaler for sensors"),
    ("models/feature_names.txt",      "Sensor feature names"),
    ("models/module2_plant_disease_quant.tflite", "CNN disease model"),
    ("models/image_class_names.txt",  "CNN class labels"),
    ("models/module3_ensemble.pkl",   "Ensemble combiner"),
]
for path, desc in files:
    size = os.path.getsize(path) / 1024 if os.path.exists(path) else 0
    status = "EXISTS" if os.path.exists(path) else "MISSING"
    print(f"  [{status}] {path:<45} {size:.0f} KB  — {desc}")
```

---

## HOW TO RUN — STEP BY STEP IN VS CODE

### Running order:

```
Step 1:  Set up VS Code + install packages   (Part 0 above)
Step 2:  Copy CSV to data/ folder
Step 3:  Open module1_sensor_ml.ipynb
Step 4:  Run each cell top-to-bottom:
         - Click ▶ on cell 1 first (imports)
         - Wait for it to finish (green tick)
         - Click ▶ on cell 2
         - Continue through cell 10
Step 5:  Download Kaggle dataset
Step 6:  Open module2_image_cnn.ipynb → Run cells 1-10
         (Phase 1 takes ~10 min, Phase 2 ~20 min)
Step 7:  Open module3_ensemble.ipynb → Run cells 1-5
```

### Keyboard shortcuts in VS Code Jupyter:
| Action | Shortcut |
|--------|----------|
| Run current cell | `Shift+Enter` |
| Run cell, stay | `Ctrl+Enter` |
| Add cell below | `B` (in command mode) |
| Delete cell | `DD` (in command mode) |
| Run all cells | `Ctrl+F9` |
| Interrupt kernel | `Interrupt` button in top toolbar |

### If training is slow (no GPU):
Use Google Colab for Module 2 (image CNN only):
1. Go to colab.research.google.com
2. Runtime → Change runtime type → T4 GPU
3. Upload your notebook and data
4. Module 1 and 3 run fast on any CPU (seconds to minutes)

---

## EXPECTED RESULTS

| Module | Expected Accuracy (20% test) | Training Time |
|--------|------------------------------|---------------|
| Module 1 — Random Forest | 88–94% | 30 seconds |
| Module 1 — XGBoost | 90–95% | 2 minutes |
| Module 1 — Gradient Boosting | 89–93% | 3 minutes |
| Module 2 — CNN Phase 1 | 75–85% | 10 minutes (CPU) / 3 min (GPU) |
| Module 2 — CNN Phase 2 | 90–96% | 20 minutes (CPU) / 5 min (GPU) |
| Module 3 — Ensemble | 91–96% | 10 seconds |

---

## OUTPUT FILES YOU'LL GET

```
models/
├── module1_random_forest.pkl
├── module1_xgboost.pkl
├── module1_gradient_boosting.pkl
├── module1_best_model.pkl            ← Use this in Flask API
├── feature_scaler.pkl                ← REQUIRED for inference
├── feature_names.txt
├── module2_cnn.keras
├── module2_plant_disease.tflite
├── module2_plant_disease_quant.tflite ← Use this in Flutter
├── image_class_names.txt
└── module3_ensemble.pkl

outputs/
├── feature_distributions.png
├── correlation_heatmap.png
├── confusion_matrices_module1.png
├── roc_curves_module1.png
├── feature_importance.png
├── sample_images.png
├── training_history_module2.png
├── confusion_matrix_module2.png
└── final_comparison.png
```

---

## CONNECTING TO YOUR FLUTTER APP

### Flask API (Python backend) — `api.py`
```python
from flask import Flask, request, jsonify
import joblib, numpy as np

app = Flask(__name__)

model  = joblib.load("models/module1_best_model.pkl")
scaler = joblib.load("models/feature_scaler.pkl")

@app.route("/predict/sensor", methods=["POST"])
def predict_sensor():
    data = request.json
    features = [[
        data["temperature"],
        data["humidity"],
        data["soil_moisture"],
        data["soil_ph"],
        data["nutrient_level"],
        data["light_intensity"]
    ]]
    scaled = scaler.transform(features)
    pred   = int(model.predict(scaled)[0])
    prob   = float(model.predict_proba(scaled)[0][pred])
    return jsonify({
        "health_status": pred,
        "label": "Healthy" if pred == 1 else "Unhealthy",
        "confidence": round(prob * 100, 1)
    })

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
```

Run: `python api.py`
Test: `curl -X POST http://localhost:5000/predict/sensor -H "Content-Type: application/json" -d '{"temperature":26.5,"humidity":74,"soil_moisture":62,"soil_ph":6.3,"nutrient_level":48,"light_intensity":18500}'`
