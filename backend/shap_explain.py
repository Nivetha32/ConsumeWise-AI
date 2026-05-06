import shap
import matplotlib.pyplot as plt
import io
import base64
import numpy as np
import os

# Use non-interactive backend
import matplotlib
matplotlib.use('Agg')

# GLOBAL CACHE FOR SPEED
_cached_explainer = None

def generate_shap_explanation(model, input_features_df, feature_names):
    """
    Ultra-fast SHAP generation using cached explainer and optimized plotting.
    """
    global _cached_explainer
    try:
        # 1. Initialize Explainer only ONCE (Huge speed boost)
        if _cached_explainer is None:
            print("[SHAP] Initializing TreeExplainer for the first time...")
            _cached_explainer = shap.TreeExplainer(model)
        
        shap_values = _cached_explainer.shap_values(input_features_df)
        
        # 2. Handle output structures
        if isinstance(shap_values, list):
            plot_shap = shap_values
            imp = np.zeros(len(feature_names))
            for sv in shap_values:
                imp += np.abs(sv).mean(axis=0)
        else:
            plot_shap = shap_values
            imp = np.abs(shap_values).mean(axis=0) if len(shap_values.shape) <= 2 else np.abs(shap_values).mean(axis=(0, 2))

        importance_dict = {name: float(val) for name, val in zip(feature_names, imp)}

        # 3. Fast Text Explanation
        sorted_impact = sorted(importance_dict.items(), key=lambda x: x[1], reverse=True)
        top_factor = sorted_impact[0][0] if sorted_impact else "Unknown"
        text_explanation = f"Main risk factor: {top_factor}."
        if len(sorted_impact) > 1:
             text_explanation += f" Significant impact from {sorted_impact[1][0]}."

        # 4. Optimized Fast Plotting (Low DPI for speed)
        plt.figure(figsize=(5, 3))
        shap.summary_plot(plot_shap, input_features_df, feature_names=feature_names, plot_type="bar", show=False)
        plt.title("AI Analysis Breakdown", fontsize=10)
        plt.tight_layout()
        
        buf = io.BytesIO()
        plt.savefig(buf, format='png', dpi=80) # Reduced DPI from 100 to 80 for speed
        plt.close()
        buf.seek(0)
        img_b64 = base64.b64encode(buf.read()).decode('utf-8')
        
        return importance_dict, img_b64, text_explanation
        
    except Exception as e:
        print(f"SHAP error: {e}")
        return {}, "", "Analysis currently processing..."
