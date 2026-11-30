# ==============================================================================
# SETUP SCRIPT - RUN ONCE BEFORE RUNNING THE TRAINING SCRIPTS
# ==============================================================================
# This script installs all required machine learning libraries, checks the 
# dataset file, creates folders for models and outputs, and prepares your environment.
# Run this by typing in your terminal: py setup_and_verify.py
# ==============================================================================

# Import sys module to check Python version and system properties
import sys

# Import os module to handle file paths, directories, and folder creation
import os

# Import subprocess module to execute shell/terminal commands (like running pip install)
import subprocess

# Force output stream to reconfigure to UTF-8 to prevent any Windows command prompt coding errors
sys.stdout.reconfigure(encoding="utf-8")

# Print a visual border line for a clean terminal output
print("=" * 60)
# Print the header of the script
print("  BLOOMBOOST ML - SETUP & VERIFICATION")
# Print another visual border line
print("=" * 60)

# ------------------------------------------------------------------------------
# STEP 1: PYTHON VERSION VERIFICATION
# ------------------------------------------------------------------------------
# Print status message showing current Python version details
print(f"\n[1/4] Checking Python version: {sys.version}")

# Verify that Python version is 3.8 or newer (required for modern ML libraries)
if sys.version_info < (3, 8):
    # Print error message if Python is too old
    print("  [X] ERROR: Python 3.8 or higher is required!")
    # Exit script execution immediately with failure code 1
    sys.exit(1)
else:
    # Print success message if version meets requirement
    print("  [OK] Python version is compatible")

# ------------------------------------------------------------------------------
# STEP 2: INSTALL REQUIRED MACHINE LEARNING PACKAGES
# ------------------------------------------------------------------------------
# Print status message indicating package installation has started
print("\n[2/4] Verifying and installing required packages...")

# List of all external libraries required to run modules 1, 2, and 3
packages = [
    "pandas",           # Used for data loading and manipulation (CSV reading)
    "numpy",            # Used for multi-dimensional numerical array calculations
    "scikit-learn",     # Core ML library containing standard models, scalers, and metric splits
    "imbalanced-learn", # Contains SMOTE used to balance the healthy/unhealthy dataset
    "matplotlib",       # Core graphing library used to plot evaluation curves
    "seaborn",          # Graphing wrapper used to style plots and heatmaps
    "joblib"            # Used to save trained models and scalers to files (.pkl)
]

# Loop through each library in the list one by one
for pkg in packages:
    # Print progress indicator of which package is being installed
    print(f"      Installing {pkg}...", end=" ", flush=True)
    # Run pip install command programmatically in the current Python environment
    result = subprocess.run(
        [sys.executable, "-m", "pip", "install", pkg, "--quiet"],
        capture_output=True
    )
    # Check if the installation command completed successfully (return code 0 means success)
    if result.returncode == 0:
        # Print confirmation mark
        print("[OK]")
    else:
        # Print error warning indicating manual installation may be needed
        print(f"[X] (try running manually: py -m pip install {pkg})")

# ------------------------------------------------------------------------------
# STEP 3: VERIFY PLANT HEALTH CSV DATASET
# ------------------------------------------------------------------------------
# Print status message for dataset checking phase
print("\n[3/4] Checking dataset file presence and columns...")

# Variable containing the exact expected filename of your dataset CSV
csv_file = "plant_moniter_health_data.csv"

# Check if the CSV dataset exists in the folder we are running in
if not os.path.exists(csv_file):
    # Print error message if the file is missing
    print(f"  [X] ERROR: '{csv_file}' not found in the current folder!")
    # Explain how to fix this error
    print("    Please make sure you copy the CSV file into this directory before running.")
    # Exit script execution immediately with failure code 1
    sys.exit(1)

# Try reading the CSV and analyzing columns
try:
    # Import pandas internally to test file reading capability
    import pandas as pd
    # Load dataset into a dataframe
    df = pd.read_csv(csv_file)
    
    # Define list of columns that must exist in your dataset
    expected_cols = [
        "Plant_ID", "Temperature_C", "Humidity_%",
        "Soil_Moisture_%", "Soil_pH", "Nutrient_Level",
        "Light_Intensity_lux", "Health_Score", "Health_Status"
    ]
    
    # Check if any expected columns are missing in the actual dataset
    missing = [c for c in expected_cols if c not in df.columns]
    
    # If list of missing columns is not empty, report failure
    if missing:
        # Print error listing missing columns
        print(f"  [X] ERROR: Missing columns: {missing}")
        # Exit script with failure code 1
        sys.exit(1)

    # Print dataset shape validation info
    print(f"  [OK] Dataset found: {len(df)} rows x {len(df.columns)} columns")
    # Print list of successfully detected columns
    print(f"  [OK] Columns detected: {list(df.columns)}")
    
    # Count occurrences of health status classes (1 = Healthy, 0 = Unhealthy)
    vc = df["Health_Status"].value_counts()
    # Print distribution stats
    print(f"  [OK] Healthy plants (1): {vc.get(1,0)} | Unhealthy plants (0): {vc.get(0,0)}")
    # Print check for missing or null values in columns
    print(f"  [OK] No missing values found: {df.isnull().sum().sum() == 0}")
    
# Handle unexpected format errors during file reading
except Exception as e:
    # Print exception details to help with troubleshooting
    print(f"  [X] Error reading CSV dataset: {e}")
    # Exit with failure code 1
    sys.exit(1)

# ------------------------------------------------------------------------------
# STEP 4: OUTPUT DIRECTORY STRUCTURE CREATION
# ------------------------------------------------------------------------------
# Print status message for workspace setup
print("\n[4/4] Creating output folders...")

# Create "models" folder to save trained .pkl files (exist_ok=True avoids errors if folder exists)
os.makedirs("models", exist_ok=True)
# Create "outputs" folder to save plotted validation charts
os.makedirs("outputs", exist_ok=True)

# Print confirmation messages
print("  [OK] 'models/' directory created/verified")
print("  [OK] 'outputs/' directory created/verified")

# Print complete confirmation frame
print("\n" + "=" * 60)
print("  SETUP & VERIFICATION COMPLETE [OK]")
print("  You are now ready to train your models! Run:")
print("    py module1_sensor_health.py")
print("    py module2_advanced_sensor.py")
print("    py module3_ensemble_health.py")
print("=" * 60)
