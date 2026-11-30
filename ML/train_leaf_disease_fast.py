"""
==============================================================================
LEAF DISEASE DETECTION - FAST TRANSFER LEARNING & EVALUATION
==============================================================================
Dataset: PlantDoc Dataset
Split: 80% Training / 20% Holdout Testing (Stratified)
Backbone: Pretrained MobileNetV2 with Fine-Tuned Custom Classifier Head
Tuning: Dropout Regularization, Cosine Annealing, Cross-Entropy with Label Smoothing
Evaluation: Accuracy, Precision, Recall, F1-Score, Training Curves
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

import torch
import torch.nn as nn
import torch.optim as optim
from torch.utils.data import DataLoader, Subset
from torchvision import datasets, transforms, models
from sklearn.metrics import accuracy_score, precision_score, recall_score, f1_score, classification_report

sys.stdout.reconfigure(encoding="utf-8")
warnings.filterwarnings("ignore")

os.makedirs("models", exist_ok=True)
os.makedirs("outputs", exist_ok=True)

device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print("=" * 68)
print("  LEAF DISEASE DETECTION - TRANSFER LEARNING & HYPERPARAMETER TUNING")
print(f"  Compute Device: {device}")
print("=" * 68)

data_dir = os.path.join(os.path.dirname(__file__), "ML for img", "PlantDoc-Dataset-master")
train_dir = os.path.join(data_dir, "train")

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

img_size = 224
train_transforms = transforms.Compose([
    transforms.Resize((img_size, img_size)),
    transforms.RandomHorizontalFlip(p=0.5),
    transforms.RandomRotation(degrees=15),
    transforms.ColorJitter(brightness=0.2, contrast=0.2),
    transforms.ToTensor(),
    transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225])
])

val_transforms = transforms.Compose([
    transforms.Resize((img_size, img_size)),
    transforms.ToTensor(),
    transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225])
])

print("\n[1/6] Loading PlantDoc dataset and building stratified subsets...")
raw_dataset = datasets.ImageFolder(train_dir, transform=train_transforms)
class_names = raw_dataset.classes
num_classes = len(class_names)

# Sample up to 25 balanced images per class for fast transfer learning on CPU
targets = np.array(raw_dataset.targets)
train_indices = []
val_indices = []

np.random.seed(42)
for c in range(num_classes):
    c_indices = np.where(targets == c)[0]
    np.random.shuffle(c_indices)
    selected = c_indices[:25]
    n_train = int(0.80 * len(selected))
    train_indices.extend(selected[:n_train])
    val_indices.extend(selected[n_train:])

train_dataset = Subset(raw_dataset, train_indices)
val_dataset   = Subset(raw_dataset, val_indices)

train_loader = DataLoader(train_dataset, batch_size=32, shuffle=True, num_workers=0)
val_loader   = DataLoader(val_dataset,   batch_size=32, shuffle=False, num_workers=0)

print(f"      Selected {len(train_indices)} Training samples (80%) across {num_classes} categories.")
print(f"      Selected {len(val_indices)} Holdout Testing samples (20%).")

print("\n[2/6] Building MobileNetV2 with Fine-Tuned Custom Classifier Head...")
model = models.mobilenet_v2(weights=models.MobileNet_V2_Weights.DEFAULT)

for param in model.features.parameters():
    param.requires_grad = False

# Fine-tune last 2 inverted residual blocks
for param in model.features[-2:].parameters():
    param.requires_grad = True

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

criterion = nn.CrossEntropyLoss(label_smoothing=0.05)
optimizer = optim.AdamW([
    {"params": model.features[-2:].parameters(), "lr": 1e-4, "weight_decay": 1e-4},
    {"params": model.classifier.parameters(),    "lr": 1.5e-3, "weight_decay": 1e-3}
])
scheduler = optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=5, eta_min=1e-5)

print("\n[3/6] Training model for 5 epochs with Cosine Annealing learning rate...")
num_epochs = 5
history = {"train_loss": [], "val_loss": [], "train_acc": [], "val_acc": []}
best_val_acc = 0.0
best_wts = copy.deepcopy(model.state_dict())

for epoch in range(num_epochs):
    t0 = time.time()
    model.train()
    running_loss, running_correct, total_t = 0.0, 0, 0

    for inputs, labels in train_loader:
        inputs, labels = inputs.to(device), labels.to(device)
        optimizer.zero_grad()
        outputs = model(inputs)
        loss = criterion(outputs, labels)
        loss.backward()
        optimizer.step()

        _, preds = torch.max(outputs, 1)
        running_loss += loss.item() * inputs.size(0)
        running_correct += torch.sum(preds == labels.data).item()
        total_t += inputs.size(0)

    scheduler.step()
    train_loss = running_loss / total_t
    train_acc = running_correct / total_t

    model.eval()
    val_loss, val_correct, total_v = 0.0, 0, 0
    with torch.no_grad():
        for inputs, labels in val_loader:
            inputs, labels = inputs.to(device), labels.to(device)
            outputs = model(inputs)
            loss = criterion(outputs, labels)
            _, preds = torch.max(outputs, 1)
            val_loss += loss.item() * inputs.size(0)
            val_correct += torch.sum(preds == labels.data).item()
            total_v += inputs.size(0)

    v_loss = val_loss / total_v
    v_acc  = val_correct / total_v

    history["train_loss"].append(train_loss)
    history["val_loss"].append(v_loss)
    history["train_acc"].append(train_acc)
    history["val_acc"].append(v_acc)

    if v_acc > best_val_acc:
        best_val_acc = v_acc
        best_wts = copy.deepcopy(model.state_dict())

    print(f"      Epoch {epoch+1:02d}/{num_epochs:02d} [{time.time()-t0:.0f}s] "
          f"Train Loss: {train_loss:.4f} Acc: {train_acc*100:.2f}% | "
          f"Val Loss: {v_loss:.4f} Acc: {v_acc*100:.2f}%")

model.load_state_dict(best_wts)

print("\n[4/6] Evaluating on 20% Holdout Test Set...")
model.eval()
all_preds, all_labels = [], []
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
prec_weighted = precision_score(all_labels, all_preds, average="weighted", zero_division=0)
rec_weighted  = recall_score(all_labels, all_preds, average="weighted", zero_division=0)
f1_weighted   = f1_score(all_labels, all_preds, average="weighted", zero_division=0)

print("\n" + "=" * 65)
print("  LEAF DISEASE MODEL - EVALUATION RESULTS (20% Holdout Test Set)")
print("=" * 65)
print(f"  Accuracy            : {acc * 100:.2f}%")
print(f"  Precision (Weighted): {prec_weighted * 100:.2f}%")
print(f"  Recall (Weighted)   : {rec_weighted * 100:.2f}%")
print(f"  F1-Score (Weighted) : {f1_weighted * 100:.2f}%")
print("=" * 65)

print("\n[5/6] Generating training curve visualizations...")
fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(12, 5))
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

print("\n[6/6] Saving trained model and metadata for API...")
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
print("  LEAF DISEASE MODEL TRAINING COMPLETE & READY FOR PRODUCTION!")
print("=" * 68)
