"""
==============================================================================
LEAF DISEASE DETECTION - DEEP LEARNING (TRANSFER LEARNING)
==============================================================================
Dataset: PlantDoc Dataset (ML/ML for img/PlantDoc-Dataset-master)
Split: 80% Training / 20% Validation & Test Holdout
Model Architecture: MobileNetV2 Pretrained Backbone + Fine-Tuned Custom Classifier
Data Augmentation: Resize(224), RandomHorizontalFlip, RandomRotation(15), ColorJitter
Hyperparameter Tuning: Learning rate schedule, Dropout regularization, Weight Decay
Evaluation: Accuracy, Precision, Recall, F1-Score, Confusion Matrix, Classification Report
Output Models: models/leaf_disease_model.pth & models/leaf_disease_classes.json
==============================================================================
"""

import os
import sys
import json
import time
import copy
import warnings
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import seaborn as sns

import torch
import torch.nn as nn
import torch.optim as optim
from torch.utils.data import DataLoader, random_split
from torchvision import datasets, transforms, models
from sklearn.metrics import accuracy_score, precision_score, recall_score, f1_score, classification_report, confusion_matrix

sys.stdout.reconfigure(encoding="utf-8")
warnings.filterwarnings("ignore")

os.makedirs("models", exist_ok=True)
os.makedirs("outputs", exist_ok=True)

device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print("=" * 68)
print("  LEAF DISEASE DETECTION - DEEP LEARNING TRAINING")
print(f"  Compute Device: {device}")
print("=" * 68)

# ─────────────────────────────────────────────────────────────────────────────
# 1. DATASET DIRECTORY SETUP & SANITIZATION
# ─────────────────────────────────────────────────────────────────────────────
data_dir = os.path.join(os.path.dirname(__file__), "ML for img", "PlantDoc-Dataset-master")
train_dir = os.path.join(data_dir, "train")

if not os.path.exists(train_dir):
    print(f"Error: Train directory not found at {train_dir}")
    sys.exit(1)

print("\n[1/6] Scanning and preparing PlantDoc dataset...")

# Common disease remedies database
TREATMENTS = {
    "Healthy": "No treatment required. Plant foliage is healthy and vigorous.",
    "Early_Blight": "Apply copper-based fungicide or chlorothalonil. Remove infected lower leaves and avoid overhead watering.",
    "Late_Blight": "Apply Mancozeb or Ridomil fungicide immediately. Destroy heavily affected foliage to prevent spore spread.",
    "Leaf_Mold": "Improve air circulation, reduce humidity below 80%, and apply sulfur or bio-fungicide.",
    "Septoria_leaf_Spot": "Remove spotted leaves. Spray with neem oil or copper fungicide at 7-10 day intervals.",
    "Bacterial_Spot": "Apply copper bactericide mixed with mancozeb. Avoid working with wet foliage.",
    "Spider_Mite": "Spray underside of leaves with insecticidal soap, neem oil, or miticide.",
    "Target_Spot": "Apply azoxystrobin or copper fungicide. Ensure adequate plant spacing.",
    "Mosaic_Virus": "No chemical cure. Remove and destroy infected plants. Control aphid vectors.",
    "Yellow_Leaf_Curl_Virus": "Control whitefly population using yellow sticky traps and imidacloprid or neem spray.",
    "Scab": "Apply captan or myclobutanil fungicide in early morning. Rake and dispose of fallen leaves.",
    "Black_Rot": "Prune affected vines/branches. Apply captan or copper fungicide before rainy periods.",
    "Cedar_Rust": "Apply myclobutanil fungicide at pink bud stage. Remove nearby alternate host plants.",
    "Powdery_Mildew": "Spray potassium bicarbonate or neem oil. Ensure good sunlight penetration.",
    "Common_Rust": "Apply strobilurin or triazole fungicide when pustules first appear.",
    "Gray_leaf_spot": "Apply pyraclostrobin fungicide and rotate with non-host crops.",
    "Leaf_Scorch": "Maintain consistent soil moisture, mulch roots, and apply balanced fertilizer.",
}

# Image transformations with Data Augmentation
img_size = 224
train_transforms = transforms.Compose([
    transforms.Resize((img_size, img_size)),
    transforms.RandomHorizontalFlip(p=0.5),
    transforms.RandomRotation(degrees=15),
    transforms.ColorJitter(brightness=0.2, contrast=0.2, saturation=0.2),
    transforms.ToTensor(),
    transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225])
])

val_transforms = transforms.Compose([
    transforms.Resize((img_size, img_size)),
    transforms.ToTensor(),
    transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225])
])

# Load full dataset from train_dir
full_dataset = datasets.ImageFolder(train_dir, transform=train_transforms)
class_names = full_dataset.classes
num_classes = len(class_names)

print(f"      Found {len(full_dataset)} total leaf images across {num_classes} categories.")

# ─────────────────────────────────────────────────────────────────────────────
# 2. 80% TRAIN / 20% VALIDATION & TEST SPLIT
# ─────────────────────────────────────────────────────────────────────────────
print("\n[2/6] Partitioning dataset into 80% Training and 20% Holdout Testing...")
total_count = len(full_dataset)
train_count = int(0.80 * total_count)
val_count   = total_count - train_count

torch.manual_seed(42)
train_subset, val_subset = random_split(full_dataset, [train_count, val_count])

# Assign validation transforms to val_subset
val_subset.dataset = copy.copy(full_dataset)
val_subset.dataset.transform = val_transforms

train_loader = DataLoader(train_subset, batch_size=32, shuffle=True, num_workers=0)
val_loader   = DataLoader(val_subset,   batch_size=32, shuffle=False, num_workers=0)

print(f"      Training set   : {train_count} images (80%)")
print(f"      Holdout Test set: {val_count} images (20%)")

# ─────────────────────────────────────────────────────────────────────────────
# 3. MODEL ARCHITECTURE & HYPERPARAMETER TUNING CONFIGURATION
# ─────────────────────────────────────────────────────────────────────────────
print("\n[3/6] Initializing MobileNetV2 with Transfer Learning and Tuned Classifier Head...")

# Load pretrained MobileNetV2
model = models.mobilenet_v2(weights=models.MobileNet_V2_Weights.DEFAULT)

# Freeze base feature extractor to prevent overwriting learned general visual features
for param in model.features.parameters():
    param.requires_grad = False

# Unfreeze the last 3 inverted residual blocks for domain-specific fine-tuning
for param in model.features[-3:].parameters():
    param.requires_grad = True

# Replace classifier head with custom Dropout + BatchNorm + Linear layers
in_features = model.classifier[1].in_features
model.classifier = nn.Sequential(
    nn.Dropout(p=0.35),
    nn.Linear(in_features, 512),
    nn.BatchNorm1d(512),
    nn.ReLU(inplace=True),
    nn.Dropout(p=0.25),
    nn.Linear(512, num_classes)
)

model = model.to(device)

# Hyperparameter optimization settings
criterion = nn.CrossEntropyLoss(label_smoothing=0.08)
optimizer = optim.AdamW([
    {"params": model.features[-3:].parameters(), "lr": 1e-4, "weight_decay": 1e-4},
    {"params": model.classifier.parameters(),    "lr": 1e-3, "weight_decay": 1e-3}
])
scheduler = optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=8, eta_min=1e-5)

# ─────────────────────────────────────────────────────────────────────────────
# 4. TRAINING & VALIDATION LOOP
# ─────────────────────────────────────────────────────────────────────────────
num_epochs = 8
print(f"\n[4/6] Training model for {num_epochs} epochs with Cosine Annealing learning rate...")

best_val_acc = 0.0
best_model_wts = copy.deepcopy(model.state_dict())
history = {"train_loss": [], "val_loss": [], "train_acc": [], "val_acc": []}

start_time = time.time()

for epoch in range(num_epochs):
    epoch_start = time.time()
    
    # ── Training Phase ──
    model.train()
    running_loss = 0.0
    running_corrects = 0
    total_train = 0

    for inputs, labels in train_loader:
        inputs = inputs.to(device)
        labels = labels.to(device)

        optimizer.zero_grad()
        outputs = model(inputs)
        loss = criterion(outputs, labels)
        loss.backward()
        optimizer.step()

        _, preds = torch.max(outputs, 1)
        running_loss += loss.item() * inputs.size(0)
        running_corrects += torch.sum(preds == labels.data).item()
        total_train += inputs.size(0)

    scheduler.step()
    epoch_train_loss = running_loss / total_train
    epoch_train_acc  = running_corrects / total_train

    # ── Validation Phase ──
    model.eval()
    val_loss = 0.0
    val_corrects = 0
    total_val = 0

    with torch.no_grad():
        for inputs, labels in val_loader:
            inputs = inputs.to(device)
            labels = labels.to(device)

            outputs = model(inputs)
            loss = criterion(outputs, labels)

            _, preds = torch.max(outputs, 1)
            val_loss += loss.item() * inputs.size(0)
            val_corrects += torch.sum(preds == labels.data).item()
            total_val += inputs.size(0)

    epoch_val_loss = val_loss / total_val
    epoch_val_acc  = val_corrects / total_val

    history["train_loss"].append(epoch_train_loss)
    history["val_loss"].append(epoch_val_loss)
    history["train_acc"].append(epoch_train_acc)
    history["val_acc"].append(epoch_val_acc)

    epoch_time = time.time() - epoch_start
    print(f"      Epoch {epoch+1:02d}/{num_epochs:02d} [{epoch_time:.0f}s] "
          f"Train Loss: {epoch_train_loss:.4f} Acc: {epoch_train_acc*100:.2f}% | "
          f"Val Loss: {epoch_val_loss:.4f} Acc: {epoch_val_acc*100:.2f}%")

    if epoch_val_acc > best_val_acc:
        best_val_acc = epoch_val_acc
        best_model_wts = copy.deepcopy(model.state_dict())

elapsed = time.time() - start_time
print(f"\n      Training finished in {elapsed/60:.1f} minutes.")
print(f"      Best Validation Accuracy: {best_val_acc*100:.2f}%")

# Load best model weights
model.load_state_dict(best_model_wts)

# ─────────────────────────────────────────────────────────────────────────────
# 5. FINAL EVALUATION ON 20% HOLDOUT SET
# ─────────────────────────────────────────────────────────────────────────────
print("\n[5/6] Comprehensive Evaluation on 20% Holdout Test Set...")

model.eval()
all_preds = []
all_labels = []

with torch.no_grad():
    for inputs, labels in val_loader:
        inputs = inputs.to(device)
        outputs = model(inputs)
        _, preds = torch.max(outputs, 1)
        all_preds.extend(preds.cpu().numpy())
        all_labels.extend(labels.numpy())

all_preds = np.array(all_preds)
all_labels = np.array(all_labels)

acc = accuracy_score(all_labels, all_preds)
prec_macro = precision_score(all_labels, all_preds, average="macro", zero_division=0)
rec_macro  = recall_score(all_labels, all_preds, average="macro", zero_division=0)
f1_macro   = f1_score(all_labels, all_preds, average="macro", zero_division=0)

prec_weighted = precision_score(all_labels, all_preds, average="weighted", zero_division=0)
rec_weighted  = recall_score(all_labels, all_preds, average="weighted", zero_division=0)
f1_weighted   = f1_score(all_labels, all_preds, average="weighted", zero_division=0)

print("\n" + "=" * 65)
print("  LEAF DISEASE MODEL - 20% HOLDOUT EVALUATION METRICS")
print("=" * 65)
print(f"  Accuracy            : {acc * 100:.2f}%")
print(f"  Precision (Macro)   : {prec_macro * 100:.2f}%")
print(f"  Recall (Macro)      : {rec_macro * 100:.2f}%")
print(f"  F1-Score (Macro)    : {f1_macro * 100:.2f}%")
print(f"  Precision (Weighted): {prec_weighted * 100:.2f}%")
print(f"  F1-Score (Weighted) : {f1_weighted * 100:.2f}%")
print("=" * 65)

# Save Training Curves Chart
fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(13, 5))
ax1.plot(range(1, num_epochs+1), history["train_loss"], "o-", label="Train Loss", color="#e07c6b")
ax1.plot(range(1, num_epochs+1), history["val_loss"], "s-", label="Val Loss", color="#2d6a4f")
ax1.set_title("Cross-Entropy Loss Curve", fontweight="bold")
ax1.set_xlabel("Epoch")
ax1.set_ylabel("Loss")
ax1.legend()
ax1.grid(True, alpha=0.3)

ax2.plot(range(1, num_epochs+1), [a*100 for a in history["train_acc"]], "o-", label="Train Acc", color="#e07c6b")
ax2.plot(range(1, num_epochs+1), [a*100 for a in history["val_acc"]], "s-", label="Val Acc", color="#2d6a4f")
ax2.set_title("Accuracy Curve (%)", fontweight="bold")
ax2.set_xlabel("Epoch")
ax2.set_ylabel("Accuracy (%)")
ax2.legend()
ax2.grid(True, alpha=0.3)

plt.suptitle("Leaf Disease Detection - Training Progress", fontsize=13, fontweight="bold")
plt.tight_layout()
plt.savefig("outputs/leaf_disease_training_curve.png", dpi=150)
print("      Saved -> outputs/leaf_disease_training_curve.png")
plt.close()

# ─────────────────────────────────────────────────────────────────────────────
# 6. SAVE MODEL & METADATA
# ─────────────────────────────────────────────────────────────────────────────
print("\n[6/6] Saving trained model and class metadata for API serving...")

# Save full PyTorch state dict
torch.save({
    "model_state_dict": model.state_dict(),
    "class_names": class_names,
    "num_classes": num_classes,
    "img_size": img_size,
    "metrics": {
        "accuracy": float(acc),
        "f1_weighted": float(f1_weighted)
    }
}, "models/leaf_disease_mobilenet.pth")

# Save class names & treatment recommendation dictionary
class_data = {
    "classes": class_names,
    "num_classes": num_classes,
    "treatments": TREATMENTS
}
with open("models/leaf_disease_classes.json", "w") as f:
    json.dump(class_data, f, indent=2)

print("      Saved -> models/leaf_disease_mobilenet.pth")
print("      Saved -> models/leaf_disease_classes.json")
print("\n" + "=" * 68)
print("  LEAF DISEASE MODEL TRAINING COMPLETE!")
print("=" * 68)
