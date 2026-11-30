# ==============================================================================
# BLOOMBOOST ML - RUN ALL ML TRAINING PIPELINES
# ==============================================================================
import subprocess
import sys
import time

modules = [
    ("1. Multi-Class Environmental Health (Random Forest)", "train_environmental_health.py"),
    ("2. Module 1 Sensor Health Baseline (RF / HGB / GB)", "module1_sensor_health.py"),
    ("3. Module 2 Advanced Sensor Models (SVM / MLP)", "module2_advanced_sensor.py"),
    ("4. Module 3 Ensemble Health Scoring (Voting Ensemble / DT / KNN)", "module3_ensemble_health.py"),
]

print("=" * 68)
print("  BLOOMBOOST ML - EXECUTING ALL TRAINING PIPELINES")
print("=" * 68)

start_total = time.time()

for idx, (title, script) in enumerate(modules, 1):
    print(f"\n[{idx}/{len(modules)}] Executing {title} ({script})...")
    print("-" * 68)

    t0 = time.time()
    result = subprocess.run([sys.executable, script])
    elapsed = time.time() - t0

    if result.returncode == 0:
        print(f"\n  [OK] {script} completed successfully in {elapsed:.1f}s.")
    else:
        print(f"\n  [X] ERROR: {script} failed with return code {result.returncode}.")
        sys.exit(result.returncode)

total_elapsed = time.time() - start_total
print("\n" + "=" * 68)
print(f"  ALL MODELS TRAINED AND SAVED SUCCESSFULLY IN {total_elapsed:.1f} SECONDS!")
print("=" * 68)
