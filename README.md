# NutriVisionX (ConsumeWise AI Clone) - Project Guide

This project is an AI-powered food nutrition risk prediction system based on the Open Food Facts dataset. It uses machine learning (Random Forest & XGBoost) to classify products into Low, Medium, and High risk categories and provides explainable AI outputs using SHAP.

## 📂 Project Structure

```text
consume_clone/
├── backend/                # FastAPI Backend
│   ├── main.py             # API Entry Point
│   ├── model.pkl           # Trained ML Model (Generated)
│   ├── shap_explain.py     # SHAP Visualization Logic
│   ├── ocr.py              # OCR & QR Processing
│   └── app.db              # SQLite Database for users/searches
├── flutter_app/            # Flutter Frontend Application
│   ├── lib/
│   │   ├── screens/        # UI Pages (Login, Home, Scan, Result, etc.)
│   │   ├── services/       # API & Data Services
│   │   └── models.dart     # Data Models
├── notebooks/              # AI Research & Training
│   ├── train_model.py      # ML Training Script (RF vs XGBoost)
│   ├── preprocess_real_data.py # Data Cleaning Logic
│   └── plots/              # Visualizations (ROC, Summary, etc.)
├── dataset/                # Data storage
│   └── processed_nutrition.csv
└── requirements.txt        # Python Dependencies
```

## 🚀 Execution Guide

### 1. Environment Setup
*   **Python 3.10+**: Ensure Python is installed.
*   **Flutter SDK**: Ensure Flutter is configured.
*   **Virtual Environment**:
    ```bash
    python -m venv .venv
    .venv\Scripts\activate
    pip install -r requirements.txt
    ```

### 2. Model Training
Run the training script to evaluate Random Forest and XGBoost models. It will automatically select the best performer and save it to the backend.
```bash
python notebooks/train_model.py
```
*   **Outputs**: `app/model.pkl` and charts in `notebooks/plots/`.

### 3. Backend Implementation
Start the FastAPI server:
```bash
python backend/main.py
```
*   The API will be available at `http://127.0.0.1:8000`.
*   You can test endpoints using the Swagger UI at `http://127.0.0.1:8000/docs`.

### 4. Frontend Setup
Navigate to the flutter directory and run:
```bash
cd flutter_app
flutter pub get
flutter run -d chrome  # or your emulator
```

## 🧪 Testing with Postman/CURL

### Manual Risk Prediction
**Endpoint**: `POST /predict`
**Body**:
```json
{
  "user_id": 1,
  "sugar_100g": 35.0,
  "fat_100g": 20.0,
  "salt_100g": 2.1,
  "energy_100g": 550.0
}
```

### Barcode Scan (Open Food Facts Integration)
**Endpoint**: `GET /scan/1/3017620422003` (Example: Nutella)

---
Developed as a complete working system based on NutriVisionX research.
