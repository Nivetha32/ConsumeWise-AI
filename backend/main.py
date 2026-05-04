import os
import time
import requests
import joblib
import numpy as np
import pandas as pd
from fastapi import FastAPI, HTTPException, Body, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import uvicorn
from fastapi.concurrency import run_in_threadpool

# Import SQLite helpers
from db import init_db, save_user, get_users, get_user_by_id, save_search, get_searches, save_scan, get_scans, authenticate_user
# Import OCR & SHAP
from shap_explain import generate_shap_explanation
from ocr import smart_ocr, extract_nutrients_from_text

# Initialize Database
init_db()

app = FastAPI(title="NutriVisionX - Live Production Backend")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

# Load Model
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
MODEL_PATH = os.path.join(BASE_DIR, "model.pkl")
ml_model = joblib.load(MODEL_PATH) if os.path.exists(MODEL_PATH) else None

class NutritionInput(BaseModel):
    user_id: int
    sugar_100g: float
    fat_100g: float
    salt_100g: float
    energy_100g: float

# --- AUTH ENDPOINTS ---
@app.post("/register")
async def register(user: dict = Body(...)):
    uid = save_user(user)
    if uid == -1:
        raise HTTPException(status_code=400, detail="User already exists")
    return {"id": uid, "status": "success"}

@app.post("/login")
async def login(credentials: dict = Body(...)):
    user = authenticate_user(credentials.get("username"), credentials.get("password"))
    if user: return {"id": user["id"], "username": user["username"], "status": "success"}
    raise HTTPException(status_code=401, detail="Invalid credentials")

# --- SERVER-SIDE SEARCH CACHE (5-minute TTL) ---
_search_cache: dict = {}  # { query_lower: (timestamp, results) }
CACHE_TTL = 300  # seconds

# USDA Nutrient IDs → field names used by Flutter
_USDA_NUTRIENT_MAP = {
    1008: "energy-kcal_100g",
    1004: "fat_100g",
    1258: "saturated-fat_100g",
    1005: "carbohydrates_100g",
    2000: "sugars_100g",
    1079: "fiber_100g",
    1003: "proteins_100g",
    1093: "sodium_100g",
    1087: "calcium_100g",
    1089: "iron_100g",
}

def _usda_to_off_products(usda_foods: list) -> list:
    """Convert USDA FoodData Central items → Open Food Facts product shape."""
    products = []
    for f in usda_foods:
        nutriments = {}
        for n in f.get("foodNutrients", []):
            nid = n.get("nutrientId") or n.get("nutrientNumber")
            val = n.get("value")
            if nid and val is not None:
                key = _USDA_NUTRIENT_MAP.get(int(nid))
                if key:
                    nutriments[key] = val
        # sodium in USDA is mg/100g — OFF expects g/100g
        if "sodium_100g" in nutriments:
            nutriments["sodium_100g"] = round(nutriments["sodium_100g"] / 1000, 4)
            nutriments["salt_100g"] = round(nutriments["sodium_100g"] * 2.5, 4)

        products.append({
            "code": str(f.get("fdcId", "")),
            "_id": str(f.get("fdcId", "")),
            "product_name": f.get("description", "Unknown Product"),
            "brands": f.get("brandOwner") or f.get("brandName") or "Unknown Brand",
            "nutriments": nutriments,
            "image_url": None,
            "categories": f.get("foodCategory") or f.get("foodCategoryLabel") or "",
            "generic_name": f.get("additionalDescriptions", ""),
        })
    return products


# --- REAL-TIME SEARCH (USDA primary → OFF v2 fallback + cache) ---
@app.get("/search")
async def search_proxy(q: str):
    cache_key = q.strip().lower()

    # Return cached result if still fresh
    if cache_key in _search_cache:
        ts, data = _search_cache[cache_key]
        if time.time() - ts < CACHE_TTL:
            print(f"[CACHE HIT] '{q}'")
            return data

    off_headers = {
        "User-Agent": "NutriVisionX/1.0 (FinalYearProject; contact@nutrivisionx.app)",
        "Accept": "application/json",
    }

    def do_search():
        usda_products = []
        off_products = []

        # ── SOURCE 1: USDA FoodData Central ──
        try:
            usda_url = "https://api.nal.usda.gov/fdc/v1/foods/search"
            usda_params = {
                "query": q,
                "api_key": "DEMO_KEY",
                "pageSize": 10,
                "dataType": "Branded,SR Legacy,Foundation",
            }
            # Short timeout so if DNS is blocked (Errno 11001), it fails fast
            resp = requests.get(usda_url, params=usda_params, timeout=5)
            if resp.status_code == 200:
                foods = resp.json().get("foods", [])
                if foods:
                    usda_products = _usda_to_off_products(foods)
        except Exception:
            pass # Ignore USDA DNS errors completely so it doesn't ruin OFF search

        # ── SOURCE 2: Open Food Facts (Bulletproof API) ──
        try:
            off_url = "https://world.openfoodfacts.org/cgi/search.pl"
            off_params = {
                "search_terms": q,
                "search_simple": "1",
                "action": "process",
                "json": "1",
                "page_size": 20
            }
            resp = requests.get(off_url, params=off_params, headers=off_headers, timeout=15)
            if resp.status_code == 200:
                off_data = resp.json()
                potential_products = off_data.get("products", [])
                if potential_products:
                    off_products = potential_products
        except Exception as e:
            print(f"[OFF] Exception: {e}")

        # Interleave results: OFF first (has images), then USDA
        combined = []
        max_len = max(len(usda_products), len(off_products))
        for i in range(max_len):
            if i < len(off_products):
                combined.append(off_products[i])
            if i < len(usda_products):
                combined.append(usda_products[i])

        return {"products": combined}

    try:
        result = await run_in_threadpool(do_search)
        if result.get("products"):
            _search_cache[cache_key] = (time.time(), result)
        return result
    except Exception as e:
        print(f"[search_proxy] Unhandled exception: {e}")
        return {"products": []}

@app.get("/scan-proxy/{barcode}")
async def scan_proxy(barcode: str):
    url = f"https://world.openfoodfacts.org/api/v2/product/{barcode}"
    headers = {
        "User-Agent": "NutriVisionX/1.0 (FinalYearProject; contact@nutrivisionx.app)",
        "Accept": "application/json",
    }
    try:
        def do_fetch():
            try:
                resp = requests.get(url, headers=headers, timeout=25)
                if resp.status_code == 200:
                    return resp.json()
                print(f"OFF Barcode API failed with status {resp.status_code}")
            except Exception as e:
                print(f"OFF Barcode Exception: {e}")
            return {"product": None}
        return await run_in_threadpool(do_fetch)
    except Exception as e:
        return {"product": None}

@app.post("/predict")
async def predict_risk(data: NutritionInput):
    if not ml_model: raise HTTPException(status_code=500, detail="ML Model missing.")
    input_df = pd.DataFrame([{
        "sugar_100g": data.sugar_100g, "fat_100g": data.fat_100g, "salt_100g": data.salt_100g, "energy_100g": data.energy_100g
    }])
    base_pred = await run_in_threadpool(lambda: ml_model.predict(input_df)[0])
    feature_names = ["Sugar", "Fat", "Salt", "Energy (kcal)"]
    shap_importance, shap_image = await run_in_threadpool(lambda: generate_shap_explanation(ml_model, input_df, feature_names))
    risk_names = {0: "Low", 1: "Medium", 2: "High"}
    final_risk = risk_names[min(base_pred, 2)]
    return {
        "status": "success", "risk_level": final_risk, "recommendations": ["Eat healthier."], 
        "shap_importance": shap_importance, "shap_image_base64": shap_image
    }

# --- OCR ANALYSIS ---
@app.post("/ocr/analyze")
async def ocr_analyze(file: UploadFile = File(...)):
    contents = await file.read()
    raw_text = await run_in_threadpool(smart_ocr, contents)
    nutrients = extract_nutrients_from_text(raw_text)
    return {"status": "success", "nutrients": nutrients, "product_name": "Scanned Label"}

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)
