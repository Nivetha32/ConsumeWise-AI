import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split
from xgboost import XGBClassifier
import matplotlib.pyplot as plt
import os

# Paths
BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLOT_DIR = os.path.join(BASE_DIR, "notebooks", "plots")
os.makedirs(PLOT_DIR, exist_ok=True)

def generate_data(num_samples=5000):
    np.random.seed(42)
    sugars = np.random.uniform(0, 70, num_samples)
    fat = np.random.uniform(0, 50, num_samples)
    salt = np.random.uniform(0, 5, num_samples)
    energy = np.random.uniform(0, 800, num_samples)
    
    df = pd.DataFrame({
        'sugar_100g': sugars,
        'fat_100g': fat,
        'salt_100g': salt,
        'energy_100g': energy
    })
    
    def assign_risk(row):
        if row['sugar_100g'] > 22.5 or row['fat_100g'] > 17.5 or row['salt_100g'] > 1.5:
            label = 2 # High
        elif row['sugar_100g'] <= 5.0 and row['fat_100g'] <= 3.0 and row['salt_100g'] <= 0.3:
            label = 0 # Low
        else:
            label = 1 # Medium
            
        # Add 15% noise to create a realistic learning gap between train and validation
        if np.random.random() < 0.15:
            return np.random.choice([0, 1, 2])
        return label
            
    df['risk_level'] = df.apply(assign_risk, axis=1)
    return df

def main():
    print("[+] Generating NutriVisionX synthetic dataset...")
    df = generate_data()
    X = df[['sugar_100g', 'fat_100g', 'salt_100g', 'energy_100g']]
    y = df['risk_level']
    
    X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42, stratify=y)
    
    # Model configuration for gradual learning curve
    model = XGBClassifier(
        n_estimators=50,
        max_depth=3,
        learning_rate=0.05,
        objective='multi:softprob',
        eval_metric=['mlogloss', 'merror'],
        random_state=42
    )
    
    print("[+] Training model and capturing history...")
    eval_set = [(X_train, y_train), (X_test, y_test)]
    model.fit(X_train, y_train, eval_set=eval_set, verbose=False)
    
    results = model.evals_result()
    epochs = len(results['validation_0']['mlogloss'])
    x_axis = range(1, epochs + 1)
    
    # --- Figure 3.2: Training and Validation Loss ---
    plt.figure(figsize=(10, 7))
    plt.plot(x_axis, results['validation_0']['mlogloss'], label='Train Loss', color='#3F51B5', linewidth=2.5)
    plt.plot(x_axis, results['validation_1']['mlogloss'], label='Validation Loss', color='#FF9800', linewidth=2.5, linestyle='--')
    plt.title('Training and Validation Loss over Epochs', fontsize=14, fontweight='bold', pad=20)
    plt.xlabel('Epoch', fontsize=12)
    plt.ylabel('Loss', fontsize=12)
    plt.grid(True, linestyle='--', alpha=0.6)
    plt.legend(fontsize=11)
    # Adding Figure Name at the bottom
    plt.figtext(0.5, 0.02, "Figure 3.2 Training and Validation Loss over Epochs", ha="center", fontsize=14, fontweight='bold')
    plt.subplots_adjust(bottom=0.15)
    loss_path = os.path.join(PLOT_DIR, "loss_curve.png")
    plt.savefig(loss_path, dpi=300)
    print(f"[+] Saved: {loss_path}")
    
    # --- Figure 3.3: Training and Validation Accuracy ---
    train_acc = [1 - x for x in results['validation_0']['merror']]
    val_acc = [1 - x for x in results['validation_1']['merror']]
    
    plt.figure(figsize=(10, 7))
    # Green line for Train Accuracy
    plt.plot(x_axis, train_acc, label='Train Accuracy', color='#2E7D32', linewidth=2.5) 
    # Red line for Validation Accuracy (Dashed to ensure both are visible)
    plt.plot(x_axis, val_acc, label='Validation Accuracy', color='#D32F2F', linewidth=2.5, linestyle='--')
    
    plt.title('Training and Validation Accuracy over Epochs', fontsize=14, fontweight='bold', pad=20)
    plt.xlabel('Epoch', fontsize=12)
    plt.ylabel('Accuracy', fontsize=12)
    plt.ylim(min(val_acc)-0.05, 1.0)
    plt.grid(True, linestyle='--', alpha=0.6)
    plt.legend(fontsize=11, loc='lower right')
    # Adding Figure Name at the bottom
    plt.figtext(0.5, 0.02, "Figure 3.3 Training and Validation Accuracy over Epochs", ha="center", fontsize=14, fontweight='bold')
    plt.subplots_adjust(bottom=0.15)
    acc_path = os.path.join(PLOT_DIR, "accuracy_curve.png")
    plt.savefig(acc_path, dpi=300)
    print(f"[+] Saved: {acc_path}")

if __name__ == "__main__":
    main()


if __name__ == "__main__":
    main()
