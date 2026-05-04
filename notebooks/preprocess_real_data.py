import pandas as pd
import numpy as np
import os

# Project Path Setup
BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW_DATA_PATH = os.path.join(BASE_DIR, "dataset", "en.openfoodfacts.org.products.csv") # Placeholder for real CSV
PROCESSED_DATA_PATH = os.path.join(BASE_DIR, "dataset", "processed_nutrition.csv")

def preprocess_real_data(file_path):
    print(f"[*] Starting Data Preprocessing for: {file_path}")
    
    if not os.path.exists(file_path):
        print(f"[!] Error: Raw dataset not found at {file_path}")
        print("[*] Note: For the demonstration, we will generate a sample processed file.")
        generate_sample_processed_data()
        return

    # 1. Load Dataset (Only relevant columns for speed)
    cols = ['product_name', 'brands', 'energy-kcal_100g', 'sugars_100g', 'fat_100g', 'saturated-fat_100g', 'salt_100g']
    df = pd.read_csv(file_path, sep='\t', usecols=cols, low_memory=False)
    
    # 2. Data Cleaning
    print("[*] Cleaning data: Removing duplicates and missing values...")
    df.dropna(subset=['product_name', 'energy-kcal_100g', 'sugars_100g'], inplace=True)
    df.drop_duplicates(inplace=True)
    
    # 3. Handling Outliers (Realistic Food Limits)
    df = df[df['sugars_100g'] <= 100]
    df = df[df['fat_100g'] <= 100]
    
    # 4. Feature Engineering: Risk Labeling
    print("[*] Feature Engineering: Creating Risk Labels (Low/Medium/High)...")
    def label_risk(row):
        if row['sugars_100g'] > 22.5 or row['fat_100g'] > 17.5 or row['salt_100g'] > 1.5:
            return 2 # High
        elif row['sugars_100g'] <= 5.0 and row['fat_100g'] <= 3.0 and row['salt_100g'] <= 0.3:
            return 0 # Low
        else:
            return 1 # Medium
            
    df['risk_level'] = df.apply(label_risk, axis=1)
    
    # 5. Save Processed Data
    df.to_csv(PROCESSED_DATA_PATH, index=False)
    print(f"[+] Processed dataset saved to: {PROCESSED_DATA_PATH}")

def generate_sample_processed_data():
    """Generates a sample file if the 5GB real dataset is missing from local disk."""
    data = {
        'product_name': ['Nutella', 'Oreo', 'Apple', 'Oats', 'Chips'],
        'energy_100g': [539, 480, 52, 389, 536],
        'sugar_100g': [56.3, 38, 10, 0.8, 0.5],
        'fat_100g': [30.9, 20, 0.2, 6.9, 35],
        'risk_level': [2, 2, 0, 0, 1]
    }
    df = pd.DataFrame(data)
    df.to_csv(PROCESSED_DATA_PATH, index=False)
    print(f"[+] Mock Preprocessed dataset created at: {PROCESSED_DATA_PATH}")

if __name__ == "__main__":
    preprocess_real_data(RAW_DATA_PATH)
