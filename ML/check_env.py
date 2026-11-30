import os
import sys

packages = ['torch', 'torchvision', 'tensorflow', 'keras', 'sklearn', 'cv2', 'PIL', 'scipy', 'requests', 'timm']
for pkg in packages:
    try:
        m = __import__(pkg)
        ver = getattr(m, '__version__', 'installed')
        print(f"{pkg}: {ver}")
    except ImportError:
        print(f"{pkg}: NOT installed")

plantdoc_path = os.path.join(os.path.dirname(__file__), 'ML for img', 'PlantDoc-Dataset-master')
if os.path.exists(plantdoc_path):
    print("\nPlantDoc dataset found at:", plantdoc_path)
    train_dir = os.path.join(plantdoc_path, 'train')
    test_dir = os.path.join(plantdoc_path, 'test')
    if os.path.exists(train_dir):
        classes = [d for d in os.listdir(train_dir) if os.path.isdir(os.path.join(train_dir, d))]
        print(f"Total train classes: {len(classes)}")
        total_train_imgs = sum([len(os.listdir(os.path.join(train_dir, c))) for c in classes])
        print(f"Total train images: {total_train_imgs}")
    if os.path.exists(test_dir):
        test_classes = [d for d in os.listdir(test_dir) if os.path.isdir(os.path.join(test_dir, d))]
        print(f"Total test classes: {len(test_classes)}")
        total_test_imgs = sum([len(os.listdir(os.path.join(test_dir, c))) for c in test_classes])
        print(f"Total test images: {total_test_imgs}")
