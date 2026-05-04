import shap
import matplotlib.pyplot as plt
import io
import base64
import numpy as np

# Use non-interactive backend
import matplotlib
matplotlib.use('Agg')

def generate_shap_explanation(model, input_features_df, feature_names):
    """
    Generate SHAP values for the given model and input features.
    Returns:
       - dict of feature importance
       - base64 encoded image of the SHAP summary plot
    """
    try:
        explainer = shap.TreeExplainer(model)
        shap_values = explainer.shap_values(input_features_df)
        
        # Depending on scikit-learn vs xgboost and multi-class vs binary, shap_values structure varies.
        # For RandomForest multi-class, it's a list arrays.
        if isinstance(shap_values, list):
            # Bar plot of the multi-class sum
            plot_shap = shap_values
            # Compute general importance by averaging absolutes over all classes and samples
            imp = np.zeros(len(feature_names))
            for sv in shap_values:
                imp += np.abs(sv).mean(axis=0)
        else:
            plot_shap = shap_values
            if len(shap_values.shape) > 2:
                imp = np.abs(shap_values).mean(axis=(0, 2)) # sample & class 
            else:
                imp = np.abs(shap_values).mean(axis=0)

        importance_dict = {name: float(val) for name, val in zip(feature_names, imp)}

        # Plot 
        plt.figure(figsize=(6, 4))
        shap.summary_plot(plot_shap, input_features_df, feature_names=feature_names, plot_type="bar", show=False)
        plt.title("SHAP Feature Importance")
        plt.tight_layout()
        
        buf = io.BytesIO()
        plt.savefig(buf, format='png', dpi=100)
        plt.close()
        buf.seek(0)
        img_b64 = base64.b64encode(buf.read()).decode('utf-8')
        
        return importance_dict, img_b64
        
    except Exception as e:
        print(f"SHAP error: {e}")
        # fallback
        return {}, ""
