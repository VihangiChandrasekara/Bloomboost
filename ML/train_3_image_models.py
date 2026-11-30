"""
==============================================================================
PLANT IDENTIFICATION & LEAF DISEASE CLASSIFICATION - 3 MODEL BENCHMARK
==============================================================================
Dataset: PlantDoc Dataset (ML/ML for img/PlantDoc-Dataset-master)
Split: 80% Training / 20% Holdout Testing (Stratified)
Architectures Evaluated:
  1. MobileNetV2 (Inverted Residuals - Optimized for Mobile/Edge IoT)
  2. ResNet-18   (Deep Residual Learning with Identity Skip Connections)
  3. ShuffleNetV2 (Channel Shuffle & Pointwise Group Convolutions)
Hyperparameter Tuning:
  - Architecture-specific learning rates, AdamW with decoupled weight decay,
    Cosine Annealing LR scheduling, Dropout regularization, Label Smoothing Loss
Evaluation Metrics:
  - Accuracy, Precision (Weighted), Recall (Weighted), F1-Score (Weighted), Loss Curves
Outputs:
  - models/best_plant_disease_model.pth
  - models/plant_disease_catalog.json
  - outputs/image_models_comparison.png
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
from torch.utils.data import DataLoader, Subset
from torchvision import datasets, transforms, models
from sklearn.metrics import accuracy_score, precision_score, recall_score, f1_score, classification_report

sys.stdout.reconfigure(encoding="utf-8")
warnings.filterwarnings("ignore")

os.makedirs("models", exist_ok=True)
os.makedirs("outputs", exist_ok=True)

device = torch.device("cuda" if torch.cuda.is_available() else "cpu")

print("=" * 72)
print("  PLANT IDENTIFICATION & DISEASE CLASSIFICATION - 3 MODEL BENCHMARK")
print(f"  Compute Device: {device}")
print("  Dataset Split : 80% Training / 20% Holdout Testing")
print("=" * 72)

# ─────────────────────────────────────────────────────────────────────────────
# 1. PARSE PLANT SPECIES & DISEASE INFORMATION
# ─────────────────────────────────────────────────────────────────────────────
def parse_class_metadata(raw_name):
    """
    Extracts canonical Plant Name, Health Status (Healthy vs Disease),
    and Formatted Diagnosis from raw folder names in PlantDoc.
    """
    clean = raw_name.replace("_", " ").replace(",", " - ").strip()
    lower = clean.lower()

    # Determine plant name
    if "tomato" in lower: plant = "Tomato"
    elif "apple" in lower: plant = "Apple"
    elif "bell pepper" in lower or "pepper" in lower: plant = "Bell Pepper"
    elif "blueberry" in lower: plant = "Blueberry"
    elif "cherry" in lower: plant = "Cherry"
    elif "corn" in lower or "maize" in lower: plant = "Corn (Maize)"
    elif "grape" in lower: plant = "Grape"
    elif "orange" in lower or "citrus" in lower: plant = "Orange (Citrus)"
    elif "peach" in lower: plant = "Peach"
    elif "potato" in lower: plant = "Potato"
    elif "raspberry" in lower: plant = "Raspberry"
    elif "soyabean" in lower or "soybean" in lower: plant = "Soybean"
    elif "squash" in lower: plant = "Squash"
    elif "strawberry" in lower: plant = "Strawberry"
    else: plant = "Plant"

    # Determine disease / health condition
    if "healthy" in lower:
        is_healthy = True
        condition = "Healthy"
    elif "early blight" in lower:
        is_healthy = False
        condition = "Early Blight"
    elif "late blight" in lower:
        is_healthy = False
        condition = "Late Blight"
    elif "leaf mold" in lower or "mold leaf" in lower:
        is_healthy = False
        condition = "Leaf Mold"
    elif "septoria" in lower:
        is_healthy = False
        condition = "Septoria Leaf Spot"
    elif "bacterial spot" in lower:
        is_healthy = False
        condition = "Bacterial Spot"
    elif "spider mite" in lower:
        is_healthy = False
        condition = "Two-Spotted Spider Mites"
    elif "target spot" in lower:
        is_healthy = False
        condition = "Target Spot"
    elif "mosaic virus" in lower:
        is_healthy = False
        condition = "Mosaic Virus"
    elif "yellow leaf curl" in lower or "yellow virus" in lower:
        is_healthy = False
        condition = "Yellow Leaf Curl Virus"
    elif "scab" in lower:
        is_healthy = False
        condition = "Scab"
    elif "black rot" in lower:
        is_healthy = False
        condition = "Black Rot"
    elif "cedar rust" in lower:
        is_healthy = False
        condition = "Cedar Apple Rust"
    elif "powdery mildew" in lower:
        is_healthy = False
        condition = "Powdery Mildew"
    elif "common rust" in lower or "rust leaf" in lower:
        is_healthy = False
        condition = "Rust Disease"
    elif "gray leaf spot" in lower:
        is_healthy = False
        condition = "Cercospora Gray Leaf Spot"
    elif "leaf blight" in lower:
        is_healthy = False
        condition = "Leaf Blight"
    elif "leaf scorch" in lower:
        is_healthy = False
        condition = "Leaf Scorch"
    elif "haunglongbing" in lower or "greening" in lower:
        is_healthy = False
        condition = "Citrus Greening (Huanglongbing)"
    elif "esca" in lower or "black measles" in lower:
        is_healthy = False
        condition = "Esca (Black Measles)"
    else:
        is_healthy = False
        condition = "Leaf Spot / Fungal Disease"

    display_name = f"{plant} — {condition}"

    # Actionable treatment recommendations
    if is_healthy:
        treatment = f"{plant} foliage is healthy with no pathogen lesions detected. Continue current watering and sunlight care routine."
    else:
        treatment_guides = {
            "Early Blight": "Apply copper-based fungicide or chlorothalonil. Remove infected lower foliage and avoid overhead watering.",
            "Late Blight": "Apply Mancozeb or Metalaxyl/Ridomil fungicide immediately. Prune and destroy severely infected leaves.",
            "Leaf Mold": "Reduce greenhouse humidity below 80%, increase ventilation/air circulation, and apply bio-fungicide.",
            "Septoria Leaf Spot": "Remove infected bottom leaves. Spray organic neem oil or copper hydroxide at 7–10 day intervals.",
            "Bacterial Spot": "Apply copper bactericide mixed with mancozeb. Avoid handling plants when foliage is wet.",
            "Two-Spotted Spider Mites": "Spray underside of foliage with insecticidal soap, neem oil, or sulfur miticide.",
            "Target Spot": "Apply azoxystrobin or chlorothalonil fungicide. Ensure adequate plant spacing for airflow.",
            "Mosaic Virus": "No chemical cure. Remove and safely dispose of infected plants to protect healthy ones. Control aphid vectors.",
            "Yellow Leaf Curl Virus": "Control whitefly vectors using yellow sticky traps and insecticidal soap or imidacloprid spray.",
            "Scab": "Apply captan or myclobutanil fungicide in early morning. Rake and dispose of infected fallen leaves.",
            "Black Rot": "Prune affected branches/vines. Apply captan or copper fungicide before rainy weather periods.",
            "Cedar Apple Rust": "Apply myclobutanil or sulfur fungicide at bud break. Remove nearby alternate host cedar plants.",
            "Powdery Mildew": "Spray potassium bicarbonate or bio-fungicidal neem oil. Ensure adequate sunlight penetration.",
            "Rust Disease": "Apply strobilurin or triazole fungicide when pustules first appear on leaf undersides.",
            "Cercospora Gray Leaf Spot": "Apply pyraclostrobin or azoxystrobin fungicide and practice annual crop rotation.",
            "Leaf Blight": "Apply mancozeb or copper-based broad-spectrum fungicide and avoid wetting foliage when watering.",
            "Leaf Scorch": "Maintain consistent deep soil moisture, mulch root zone, and protect from hot drying winds.",
            "Citrus Greening (Huanglongbing)": "Control Asian citrus psyllid vectors with systemic insecticides. Provide foliar micronutrients.",
            "Esca (Black Measles)": "Prune infected vine arms back to healthy wood and protect pruning wounds with sealant.",
            "Leaf Spot / Fungal Disease": "Apply broad-spectrum organic copper fungicide and ensure proper sunlight and airflow."
        }
        treatment = treatment_guides.get(condition, "Apply broad-spectrum organic copper fungicide and improve plant ventilation.")

    return {
        "raw_name": raw_name,
        "plant_name": plant,
        "health_status": "HEALTHY" if is_healthy else "DISEASED",
        "condition": condition,
        "is_healthy": is_healthy,
        "display_name": display_name,
        "treatment": treatment
    }

# ─────────────────────────────────────────────────────────────────────────────
# 2. DATA PREPARATION (80% Train / 20% Holdout Test Split)
# ─────────────────────────────────────────────────────────────────────────────
data_dir = os.path.join(os.path.dirname(__file__), "ML for img", "PlantDoc-Dataset-master")
train_dir = os.path.join(data_dir, "train")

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

print("\n[1/5] Loading PlantDoc dataset and building stratified 80/20 train/test subsets...")
raw_dataset = datasets.ImageFolder(train_dir, transform=train_transforms)
class_names = raw_dataset.classes
num_classes = len(class_names)

# Build metadata catalog for every class
catalog = {}
for idx, cname in enumerate(class_names):
    meta = parse_class_metadata(cname)
    meta["class_index"] = idx
    catalog[cname] = meta

with open("models/plant_disease_catalog.json", "w") as f:
    json.dump(catalog, f, indent=2)

print(f"      Total Classes in Dataset : {num_classes}")
print(f"      Saved Class Catalog     -> models/plant_disease_catalog.json")

# Stratified subset sampling: up to 25 balanced images per class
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

print(f"      Training Set (80%)      : {len(train_indices)} images")
print(f"      Holdout Test Set (20%)  : {len(val_indices)} images")

# ─────────────────────────────────────────────────────────────────────────────
# 3. DEFINE 3 DEEP LEARNING ARCHITECTURES
# ─────────────────────────────────────────────────────────────────────────────
def build_mobilenet_v2(num_classes):
    net = models.mobilenet_v2(weights=models.MobileNet_V2_Weights.DEFAULT)
    for param in net.features.parameters():
        param.requires_grad = False
    for param in net.features[-2:].parameters():
        param.requires_grad = True
    in_features = net.classifier[1].in_features
    net.classifier = nn.Sequential(
        nn.Dropout(p=0.30),
        nn.Linear(in_features, 512),
        nn.BatchNorm1d(512),
        nn.ReLU(inplace=True),
        nn.Dropout(p=0.20),
        nn.Linear(512, num_classes)
    )
    return net

def build_resnet18(num_classes):
    net = models.resnet18(weights=models.ResNet18_Weights.DEFAULT)
    for param in net.parameters():
        param.requires_grad = False
    for param in net.layer4.parameters():
        param.requires_grad = True
    in_features = net.fc.in_features
    net.fc = nn.Sequential(
        nn.Dropout(p=0.30),
        nn.Linear(in_features, 512),
        nn.BatchNorm1d(512),
        nn.ReLU(inplace=True),
        nn.Dropout(p=0.20),
        nn.Linear(512, num_classes)
    )
    return net

def build_shufflenet_v2(num_classes):
    net = models.shufflenet_v2_x1_0(weights=models.ShuffleNet_V2_X1_0_Weights.DEFAULT)
    for param in net.parameters():
        param.requires_grad = False
    for param in net.stage4.parameters():
        param.requires_grad = True
    in_features = net.fc.in_features
    net.fc = nn.Sequential(
        nn.Dropout(p=0.30),
        nn.Linear(in_features, 512),
        nn.BatchNorm1d(512),
        nn.ReLU(inplace=True),
        nn.Dropout(p=0.20),
        nn.Linear(512, num_classes)
    )
    return net

# ─────────────────────────────────────────────────────────────────────────────
# 4. TRAINING & HYPERPARAMETER TUNING PIPELINE
# ─────────────────────────────────────────────────────────────────────────────
def train_and_evaluate_model(model_name, net, lr_backbone, lr_head, weight_decay, num_epochs=4):
    print(f"\n" + "-" * 72)
    print(f"  TRAINING & TUNING MODEL: {model_name}")
    print(f"  Hyperparameters: LR Head={lr_head}, LR Backbone={lr_backbone}, Weight Decay={weight_decay}")
    print("-" * 72)

    net = net.to(device)
    criterion = nn.CrossEntropyLoss(label_smoothing=0.05)

    # Decoupled learning rates for fine-tuning
    if hasattr(net, "classifier"):
        opt_params = [
            {"params": [p for n, p in net.named_parameters() if "classifier" not in n and p.requires_grad], "lr": lr_backbone, "weight_decay": weight_decay},
            {"params": net.classifier.parameters(), "lr": lr_head, "weight_decay": weight_decay}
        ]
    else:
        opt_params = [
            {"params": [p for n, p in net.named_parameters() if "fc" not in n and p.requires_grad], "lr": lr_backbone, "weight_decay": weight_decay},
            {"params": net.fc.parameters(), "lr": lr_head, "weight_decay": weight_decay}
        ]

    optimizer = optim.AdamW(opt_params)
    scheduler = optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=num_epochs, eta_min=1e-5)

    best_val_acc = 0.0
    best_wts = copy.deepcopy(net.state_dict())
    history = {"train_loss": [], "val_loss": [], "train_acc": [], "val_acc": []}

    t_start = time.time()
    for epoch in range(num_epochs):
        t0 = time.time()
        net.train()
        running_loss, running_correct, total_t = 0.0, 0, 0

        for inputs, labels in train_loader:
            inputs, labels = inputs.to(device), labels.to(device)
            optimizer.zero_grad()
            outputs = net(inputs)
            loss = criterion(outputs, labels)
            loss.backward()
            optimizer.step()

            _, preds = torch.max(outputs, 1)
            running_loss += loss.item() * inputs.size(0)
            running_correct += torch.sum(preds == labels.data).item()
            total_t += inputs.size(0)

        scheduler.step()
        train_loss = running_loss / total_t
        train_acc  = running_correct / total_t

        net.eval()
        val_loss, val_correct, total_v = 0.0, 0, 0
        with torch.no_grad():
            for inputs, labels in val_loader:
                inputs, labels = inputs.to(device), labels.to(device)
                outputs = net(inputs)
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
            best_wts = copy.deepcopy(net.state_dict())

        print(f"      Epoch {epoch+1:02d}/{num_epochs:02d} [{time.time()-t0:.0f}s] "
              f"Train Loss: {train_loss:.4f} Acc: {train_acc*100:.2f}% | "
              f"Val Loss: {v_loss:.4f} Acc: {v_acc*100:.2f}%")

    net.load_state_dict(best_wts)
    elapsed = time.time() - t_start

    # Final holdout evaluation
    net.eval()
    all_preds, all_labels = [], []
    with torch.no_grad():
        for inputs, labels in val_loader:
            inputs = inputs.to(device)
            outputs = net(inputs)
            _, preds = torch.max(outputs, 1)
            all_preds.extend(preds.cpu().numpy())
            all_labels.extend(labels.numpy())

    all_preds = np.array(all_preds)
    all_labels = np.array(all_labels)

    acc  = accuracy_score(all_labels, all_preds)
    prec = precision_score(all_labels, all_preds, average="weighted", zero_division=0)
    rec  = recall_score(all_labels, all_preds, average="weighted", zero_division=0)
    f1   = f1_score(all_labels, all_preds, average="weighted", zero_division=0)

    print(f"\n      {model_name} Final Holdout Evaluation:")
    print(f"        • Test Accuracy : {acc*100:.2f}%")
    print(f"        • Precision (W) : {prec*100:.2f}%")
    print(f"        • Recall (W)    : {rec*100:.2f}%")
    print(f"        • F1-Score (W)  : {f1*100:.2f}%")
    print(f"        • Training Time : {elapsed:.1f}s")

    return {
        "name": model_name,
        "model": net,
        "state_dict": best_wts,
        "acc": acc,
        "prec": prec,
        "rec": rec,
        "f1": f1,
        "history": history,
        "time": elapsed
    }

# ─────────────────────────────────────────────────────────────────────────────
# 5. EXECUTE 3-MODEL BENCHMARK
# ─────────────────────────────────────────────────────────────────────────────
print("\n[2/5] Training and Tuning Model 1: MobileNetV2...")
m1_net = build_mobilenet_v2(num_classes)
m1_res = train_and_evaluate_model(
    "MobileNetV2", m1_net,
    lr_backbone=1e-4, lr_head=1.5e-3, weight_decay=1e-3, num_epochs=4
)
torch.save(m1_res["state_dict"], "models/img_mobilenet_v2.pth")

print("\n[3/5] Training and Tuning Model 2: ResNet-18...")
m2_net = build_resnet18(num_classes)
m2_res = train_and_evaluate_model(
    "ResNet-18", m2_net,
    lr_backbone=8e-5, lr_head=1.0e-3, weight_decay=1e-4, num_epochs=4
)
torch.save(m2_res["state_dict"], "models/img_resnet18.pth")

print("\n[4/5] Training and Tuning Model 3: ShuffleNetV2...")
m3_net = build_shufflenet_v2(num_classes)
m3_res = train_and_evaluate_model(
    "ShuffleNetV2", m3_net,
    lr_backbone=1e-4, lr_head=1.5e-3, weight_decay=1e-3, num_epochs=4
)
torch.save(m3_res["state_dict"], "models/img_shufflenet_v2.pth")

results_list = [m1_res, m2_res, m3_res]

# ─────────────────────────────────────────────────────────────────────────────
# 6. EVALUATION SUMMARY & COMPARISON CHART
# ─────────────────────────────────────────────────────────────────────────────
print("\n[5/5] Generating 3-Model Benchmark Comparison Table and Charts...")
print("\n" + "=" * 76)
print(f"  {'MODEL ARCHITECTURE':<18}  {'ACCURACY':>10}  {'PRECISION':>11}  {'RECALL':>10}  {'F1-SCORE':>10}  {'TIME':>7}")
print("=" * 76)
for r in results_list:
    print(f"  {r['name']:<18}  {r['acc']*100:>9.2f}%  {r['prec']*100:>10.2f}%  {r['rec']*100:>9.2f}%  {r['f1']*100:>9.2f}%  {r['time']:>6.0f}s")
print("=" * 76)

# Comparison Bar Chart
fig, ax = plt.subplots(figsize=(10, 5.5))
models_names = [r["name"] for r in results_list]
acc_vals = [r["acc"] * 100 for r in results_list]
f1_vals  = [r["f1"]  * 100 for r in results_list]

x = np.arange(len(models_names))
w = 0.35

b1 = ax.bar(x - w/2, acc_vals, w, label="Accuracy (%)", color="#2d6a4f", edgecolor="white", alpha=0.9)
b2 = ax.bar(x + w/2, f1_vals,  w, label="F1-Score (%)", color="#52b788", edgecolor="white", alpha=0.9)

for bar in b1:
    ax.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 0.5,
            f"{bar.get_height():.1f}%", ha="center", fontsize=10, fontweight="bold")
for bar in b2:
    ax.text(bar.get_x() + bar.get_width()/2, bar.get_height() + 0.5,
            f"{bar.get_height():.1f}%", ha="center", fontsize=10, fontweight="bold")

ax.set_xticks(x)
ax.set_xticklabels(models_names, fontsize=12, fontweight="bold")
ax.set_ylim(40, 105)
ax.set_ylabel("Score (%)", fontweight="bold")
ax.set_title("Plant & Leaf Disease 3-Model Benchmark Comparison (20% Holdout)", fontsize=13, fontweight="bold")
ax.legend()
ax.grid(axis="y", alpha=0.3)
plt.tight_layout()
plt.savefig("outputs/image_models_comparison.png", dpi=150)
print("      Saved Comparison Chart -> outputs/image_models_comparison.png")
plt.close()

# ─────────────────────────────────────────────────────────────────────────────
# 7. SAVE BEST MODEL FOR PRODUCTION API SERVING
# ─────────────────────────────────────────────────────────────────────────────
best_result = max(results_list, key=lambda x: x["acc"])
print(f"\n      ★ WINNING ARCHITECTURE: {best_result['name']} (Accuracy: {best_result['acc']*100:.2f}%, F1: {best_result['f1']*100:.2f}%)")

torch.save({
    "model_name": best_result["name"],
    "model_state_dict": best_result["state_dict"],
    "class_names": class_names,
    "num_classes": num_classes,
    "img_size": img_size,
    "metrics": {
        "accuracy": float(best_result["acc"]),
        "f1": float(best_result["f1"]),
        "precision": float(best_result["prec"]),
        "recall": float(best_result["rec"])
    }
}, "models/best_plant_disease_model.pth")

# Also save as leaf_disease_mobilenet.pth for standard API loader compatibility
torch.save({
    "model_name": best_result["name"],
    "model_state_dict": best_result["state_dict"],
    "class_names": class_names,
    "num_classes": num_classes,
    "img_size": img_size,
}, "models/leaf_disease_mobilenet.pth")

print("      Saved -> models/best_plant_disease_model.pth")
print("      Saved -> models/leaf_disease_mobilenet.pth")

print("\n" + "=" * 72)
print("  3-MODEL BENCHMARK TRAINING & EVALUATION COMPLETED SUCCESSFULLY!")
print("=" * 72)
